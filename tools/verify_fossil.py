"""Check the stock FOSSIL match builds when TP7 omits method names from its MAP.

Recover each method address from the generated driver's address-of assignments.
Use Exhume's two-pass comparator at those addresses and verify the VMT from
a separate stock link that calls the actual constructor and destructor.
"""
import re
import struct
import sys
from pathlib import Path

sandbox = Path(__file__).resolve().parents[1]
exhume = Path('<workspace>')
sys.path[:0] = [str(exhume / 'tools'), str(exhume / 'profiles/turbo-pascal/tools')]
import config
import tpimage
import tpmap
import tpmatch
import tptc

settings = tptc.Settings.from_config(config.load(str(sandbox / 'exhume.toml')))
target = tpmatch.load_target_context(settings)
unit = target.unit_by_id['FOSSIL']
original, original_relocs = target.unit_bytes(unit)
symbols = sorted((s for s in target.symbols if s.unit == unit.id), key=lambda s: s.offset)
match_root = Path(settings.build) / 'tp/match/FOSSIL'

def load_pass(pass_name):
    work = match_root / pass_name
    driver = (work / 'MATCHDRV.PAS').read_text()
    image = tpimage.MZImage.parse((work / 'MATCHDRV.EXE').read_bytes())
    map_file = tpmap.MapFile.parse((work / 'MATCHDRV.MAP').read_text())
    driver_segment = map_file.segment_by_name('MATCHDRV', 'CODE')
    segment = map_file.segment_by_name('FOSSIL', 'CODE')
    start = driver_segment.start
    code = image.image[start:start + driver_segment.length]
    keep = next(p.off for p in map_file.publics if p.name.lower() == '__keep')
    tail = b'\xa3' + struct.pack('<H', keep) + b'\x89\x16' + struct.pack('<H', keep + 2)
    assignment = re.compile(b'\xb8(..)\xba(..)' + re.escape(tail), re.S)
    offsets = []
    for match in assignment.finditer(code):
        offset, = struct.unpack('<H', match[1])
        para, = struct.unpack('<H', match[2])
        if para == segment.para:
            assert start + match.start(2) in image.relocs
            offsets.append(offset)
    names = re.findall(r'__keep := @FOSSIL\.([^;]+);', driver, re.I)
    assert len(names) == len(offsets)
    method_addresses = dict(zip(names, offsets, strict=True))
    result = tptc.CompileResult(ok=True, exe_path=str(work / 'MATCHDRV.EXE'),
                                map_path=str(work / 'MATCHDRV.MAP'), ovr_path=None, log='')
    compiled, relocations, mapping, para, _, _ = tpmatch._extract_cand_unit(result, unit)
    return compiled, relocations, mapping, para, method_addresses

a, a_relocs, a_map, a_para, a_methods = load_pass('pass_a')
b, _, _, _, b_methods = load_pass('pass_b')
assert len(symbols) == len(a_methods) == len(b_methods) == 12
assert symbols[0].offset == 0
ends = [s.offset + s.size for s in symbols]
assert [s.offset for s in symbols[1:]] == ends[:-1]
assert list(a_methods.values()) == list(b_methods.values()) == [s.offset for s in symbols]
assert len(a) == len(b) == ends[-1] and not any(original[ends[-1]:])
for symbol in symbols:
    proof = tpmatch.compare_routine_two_pass(
        unit_id=unit.id, name=symbol.name, orig_code=original, orig_relocs=original_relocs,
        orig_base=symbol.offset, orig_size=symbol.size,
        cand_a_code=a, cand_a_relocs=a_relocs, cand_a_base=a_methods[symbol.name], cand_a_size=symbol.size,
        cand_b_code=b, cand_b_base=b_methods[symbol.name], cand_b_size=symbol.size,
        map_a=a_map, target_ctx=target, cand_unit_para=a_para,
    )
    assert proof.matched, (symbol.name, proof.diffs)
    print(f'  MATCH  {symbol.name:<28} ({symbol.offset:04X}, {symbol.size}B)')
    for offset in range(symbol.offset, symbol.offset + symbol.size - 4):
        if original[offset] == 0x9A and offset + 3 in original_relocs:
            # These three routines in the pinned System build retain their offsets.
            assert a[offset + 1:offset + 3] == original[offset + 1:offset + 3]
print(f'FOSSIL linked code: {len(symbols)}/{len(symbols)} methods, {len(a)}/{len(a)} bytes')

work = Path(settings.build) / 'fossil-vmt'
work.mkdir(exist_ok=True)
driver = work / 'FOSVMT.PAS'
driver.write_bytes(b'program FOSVMT;\r\nuses Fossil;\r\nvar Device: PFossil;\r\nbegin\r\n'
                   b'  New(Device, Create);\r\n  Dispose(Device, Done);\r\nend.\r\n')
result = tptc.Toolchain(settings).compile(str(work), str(driver), extra_files={"FOSSIL.PAS": str(sandbox / "src/FOSSIL.PAS")})
assert result.ok, result.log
candidate = tpimage.MZImage.parse(Path(result.exe_path).read_bytes())
mapping = tpmap.MapFile.parse(Path(result.map_path).read_text())
candidate_segment = mapping.segment_by_name('FOSSIL', 'CODE').para
header = struct.pack('<4H', 2, 0xfffe, 0, 0)
virtual_order = ('Done', 'InitPort', 'DeinitPort', 'CharReady', 'Carrier',
                 'ReadChar', 'SendChar', 'PurgeInput', 'PurgeOutput', 'SetDTR', 'SetFlowControl')
def table(para):
    return header + b''.join(struct.pack('<HH', a_methods['TFossil.' + name], para)
                             for name in virtual_order)

original_table = settings.dgroup_para * 16 + 0x984
candidate_table = candidate.image.index(table(candidate_segment))
assert target.mz.image[original_table:original_table + len(table(unit.segment))] == table(unit.segment)
for image, base in [(target.mz, original_table), (candidate, candidate_table)]:
    assert all(base + len(header) + slot * 4 + 2 in image.relocs for slot in range(len(symbols) - 1))
print('FOSSIL VMT: matching object size, 11 method slots, and all 11 segment relocations')
