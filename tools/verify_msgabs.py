"""Verify the linked MSGABS code and the observable inherited VMT slots."""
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
unit = target.unit_by_id['MSGABS']
symbols = sorted((s for s in target.symbols if s.unit == unit.id), key=lambda s: s.offset)
offsets = [s.offset for s in symbols]
code_end = symbols[-1].offset + symbols[-1].size
original, original_relocs = target.unit_bytes(unit)
assert offsets == [0] + [s.offset + s.size for s in symbols[:-1]]
assert not any(original[code_end:])

for pass_name in ('pass_a', 'pass_b'):
    work = Path(settings.build) / 'tp' / 'match' / unit.id / pass_name
    exe = work / 'MATCHDRV.EXE'
    map_path = work / 'MATCHDRV.MAP'
    image = tpimage.MZImage.parse(exe.read_bytes())
    result = tptc.CompileResult(True, str(exe), str(map_path), None, '')
    code, relocs, mapping, para, _, _ = tpmatch._extract_cand_unit(result, unit)
    driver = mapping.segment_by_name('MATCHDRV', 'CODE')
    keep = next(p.off for p in mapping.publics if p.name.lower() == '__keep')
    tail = struct.pack('<BHBBH', 0xA3, keep, 0x89, 0x16, keep + 2)
    assignment = re.compile(rb'\xb8(..)\xba' + re.escape(struct.pack('<H', para)) + re.escape(tail), re.S)
    driver_code = image.image[driver.start:driver.start + driver.length]
    hits = list(assignment.finditer(driver_code))
    names = re.findall(r'__keep := @MSGABS\.([^;]+);', (work / 'MATCHDRV.PAS').read_text(), re.I)
    assert names == [s.name for s in symbols]
    assert [struct.unpack('<H', hit[1])[0] for hit in hits] == offsets
    assert all(driver.start + hit.start() + 4 in image.relocs for hit in hits)
    assert len(code) == code_end and relocs == original_relocs

    # The smart linker moves the System string assignment helper in both passes.
    # Verify its machine code before translating the three far call operands.
    system = mapping.segment_by_name('SYSTEM', 'CODE')
    original_system = target.unit_by_id['SYSTEM'].segment
    adjusted = bytearray(code)
    for reloc in sorted(relocs):
        assert code[reloc - 3] == original[reloc - 3] == 0x9A
        old_offset, old_segment = struct.unpack_from('<HH', original, reloc - 2)
        new_offset, new_segment = struct.unpack_from('<HH', code, reloc - 2)
        assert (old_offset, old_segment) == (0x0FF6, original_system)
        assert new_segment == system.para
        old_start = old_segment * 16 + old_offset
        new_start = new_segment * 16 + new_offset
        helper_size = 0x24
        assert image.image[new_start:new_start + helper_size] == target.mz.image[old_start:old_start + helper_size]
        adjusted[reloc - 2:reloc + 2] = original[reloc - 2:reloc + 2]
    assert adjusted == original[:code_end]
    print(f'MSGABS {pass_name}: {len(symbols)}/{len(symbols)} methods, '
          f'{len(code)}/{code_end} code bytes, {len(relocs)} resolved RTL calls')

# The original has no stand-alone MSGABS VMT. Its retained code is visible
# through inherited slots in the JAM and Squish VMTs.
work = Path(settings.build) / 'msgabs-vmt'
work.mkdir(parents=True, exist_ok=True)
driver_path = work / 'ABSVMT.PAS'
driver_path.write_bytes(b'program ABSVMT;\r\nuses MSGABS;\r\nvar Base: PMsgBaseABS;\r\nbegin\r\n'
                        b'  New(Base, Init);\r\n  Dispose(Base, Done);\r\nend.\r\n')
result = tptc.Toolchain(settings).compile(
    str(work), str(driver_path),
    extra_files={name: str(sandbox / 'src' / name) for name in ('MSGABS.PAS', 'RECORDS.PAS')},
)
assert result.ok, result.log
image = tpimage.MZImage.parse(Path(result.exe_path).read_bytes())
mapping = tpmap.MapFile.parse(Path(result.map_path).read_text())
segment = mapping.segment_by_name(unit.id, 'CODE')
table_size = 8 + 93 * 4
header = struct.pack('<4H', 3, 0xFFFD, 0, 0)
candidate_tables = [
    start for start in range(0, len(image.image) - table_size + 1)
    if image.image.startswith(header, start)
    and all(start + off + 2 in image.relocs
            and struct.unpack_from('<H', image.image, start + off + 2)[0] == segment.para
            for off in range(8, table_size, 4))
]
assert len(candidate_tables) == 1
candidate_table, = candidate_tables

# The retained methods are first in the source and contiguous in both links.
inherited = 0
for offset, slots in ((0x0198, 93), (0x071C, 122)):
    start = settings.dgroup_para * 16 + offset
    for slot in range(slots):
        entry = 8 + slot * 4
        original_off, original_seg = struct.unpack_from('<HH', target.mz.image, start + entry)
        if original_seg != unit.segment:
            continue
        assert start + entry + 2 in target.mz.relocs
        candidate_off, = struct.unpack_from('<H', image.image, candidate_table + entry)
        assert candidate_off == original_off, (hex(offset), slot, candidate_off, original_off)
        assert candidate_off in offsets
        inherited += 1
assert inherited == 11
print(f'MSGABS VMT: 3-byte base object, 93 slots, {inherited} inherited entries and relocations verified')
