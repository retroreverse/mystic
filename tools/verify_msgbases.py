#!/usr/bin/env python3
"""Verify complete linked MSGJAM and MSGSQU resident segments and VMTs."""

import os
from pathlib import Path
import re
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
EXHUME = Path('<workspace>')
sys.path[:0] = [str(EXHUME / 'tools'), str(EXHUME / 'profiles/turbo-pascal/tools')]

import config
import tpimage
import tpmap
import tpmatch
import tptc


# TP7's smart linker drops unused SYSTEM routines. These are the entry
# offsets of the retained RTL helpers in the original and both driver links.
SYSTEM_OFFSETS = {
    0x028A: 0x028A, 0x029F: 0x029F, 0x04ED: 0x04ED, 0x0548: 0x0548,
    0x058C: 0x058C, 0x0B0F: 0x07A1, 0x0B4A: 0x07DC, 0x0B53: 0x07E5,
    0x0BAF: 0x0841, 0x0BCB: 0x085D, 0x0C35: 0x08C7, 0x0C3C: 0x08CE,
    0x0C9D: 0x092F, 0x0CCD: 0x095F, 0x0DC9: 0x09D3, 0x0EAF: 0x0AB9,
    0x0EC7: 0x0AD1, 0x0FAA: 0x0BB4, 0x0FC3: 0x0BCD, 0x0FDC: 0x0BE6,
    0x0FF6: 0x0C00, 0x101A: 0x0C24, 0x105B: 0x0C65, 0x1087: 0x0C91,
    0x10CD: 0x0CD7, 0x1E14: 0x1048, 0x1E2B: 0x105F, 0x1E46: 0x107A,
    0x1EA0: 0x10D4, 0x1EC4: 0x10F8,
}
DOS_NAMES = {0x01A8: 'PackTime', 0x01E0: 'FExpand'}

# Absolute DGROUP operands, as offsets within each complete unit segment.
# These instructions address link-time data without MZ segment relocations.
DGROUP_OPERANDS = {
    'MSGJAM': {
        'FileMode': (0x070C, 0x3037, 0x309C, 0x30C3, 0x366B, 0x375F),
    },
    'MSGSQU': {
        'FileMode': (0x02CD, 0x03D7, 0x0435),
        'SqBSize': (0x0340, 0x0371, 0x07D8, 0x085D),
        'SqFSize': (0x0487, 0x0807, 0x0822, 0x15CB, 0x164C, 0x16D0,
                    0x17AB, 0x1DFA),
        'SqMSize': (0x16C7, 0x17A2, 0x1CC7),
        'ioCode': (0x07E9, 0x0869, 0x0D8C, 0x0E1E, 0x1628, 0x16A4,
                   0x1735, 0x2352, 0x23EE),
    },
}
SQUISH_CONSTANTS = {'SqBSize': 0x0714, 'SqFSize': 0x0716, 'SqMSize': 0x0718}
VMTS = {'MSGJAM': (0x0198, 93), 'MSGSQU': (0x071C, 122)}


def word(data, offset):
    return struct.unpack_from('<H', data, offset)[0]


def public_offset(mapping, segment, name):
    matches = [p.off for p in mapping.publics_in_segment(segment)
               if p.symbol.upper() == name.upper()]
    assert len(matches) == 1, (name, matches)
    return matches[0]


def verify_code(target, image, mapping, name):
    unit = target.unit_by_id[name]
    original, old_relocs = target.unit_bytes(unit)
    segment = mapping.segment_by_name(name, 'CODE')
    code = image.image[segment.start:segment.start + segment.length]
    # TP pads each original resident segment to a paragraph boundary.
    padding = -len(code) % 16
    assert len(code) + padding == len(original), name
    padded_code = image.image[segment.start:segment.start + len(original)]
    assert padded_code[len(code):] == bytes(padding), name
    new_relocs = {r - segment.start for r in image.relocs
                  if segment.start <= r < segment.start + len(original)}
    assert new_relocs == old_relocs, name

    expected = bytearray(original)
    for reloc in sorted(old_relocs):
        assert original[reloc - 3] == code[reloc - 3] == 0x9A, (name, reloc)
        old_offset, old_para = struct.unpack_from('<HH', original, reloc - 2)
        owner, symbol = target.resolve_far_target(old_para, old_offset)
        new_para = mapping.segment_by_name(owner, 'CODE').para
        if owner == 'SYSTEM':
            new_offset = SYSTEM_OFFSETS[old_offset]
        else:
            if owner == 'DOS':
                symbol = DOS_NAMES[old_offset]
            new_offset = public_offset(mapping, new_para, symbol)
        struct.pack_into('<HH', expected, reloc - 2, new_offset, new_para)

    data = mapping.data_segment()
    for symbol, operands in DGROUP_OPERANDS[name].items():
        original_data = target.resolve_dseg_offset(symbol)
        if symbol in SQUISH_CONSTANTS:
            original_data = SQUISH_CONSTANTS[symbol]
        candidate_data = public_offset(mapping, data.para, symbol)
        if symbol in SQUISH_CONSTANTS:
            assert word(target.mz.image, target.settings.dgroup_para * 16 + original_data) == (
                word(image.image, data.start + candidate_data))
        for operand in operands:
            assert word(original, operand) == original_data, (name, symbol, operand)
            struct.pack_into('<H', expected, operand, candidate_data)

    if expected != padded_code:
        mismatch = next(i for i, (a, b) in enumerate(zip(expected, padded_code)) if a != b)
        raise AssertionError(f'{name}:{mismatch:04X}: expected {expected[mismatch]:02X}, '
                             f'compiled {padded_code[mismatch]:02X}')
    return len(code), padding, len(new_relocs)


def verify_vmt(target, image, mapping, name):
    original_offset, slots = VMTS[name]
    original_start = target.settings.dgroup_para * 16 + original_offset
    candidate_data = mapping.data_segment().start
    constructor_para = mapping.segment_by_name(name, 'CODE').para
    driver = mapping.segment_by_name('MBCHECK', 'CODE')
    code = image.image[driver.start:driver.start + driver.length]

    # New pushes the linked VMT offset and nil Self before the constructor call.
    pattern = rb'\xb8(..)\x50\x31\xc0\x50\x50\x9a' + re.escape(
        struct.pack('<HH', 0, constructor_para))
    hit, = re.finditer(pattern, code, re.S)
    assert driver.start + hit.end() - 2 in image.relocs, name
    candidate_start = candidate_data + word(hit[1], 0)

    size = 8 + 4 * slots
    expected = bytearray(target.mz.image[original_start:original_start + size])
    original_relocs = {r - original_start for r in target.mz.relocs
                       if original_start <= r < original_start + size}
    candidate_relocs = {r - candidate_start for r in image.relocs
                        if candidate_start <= r < candidate_start + size}
    assert original_relocs == candidate_relocs == set(range(10, size, 4)), name
    assert original_start + size + 2 not in target.mz.relocs, name
    assert candidate_start + size + 2 not in image.relocs, name

    original_paras = {target.unit_by_id[uid].segment: uid for uid in (name, 'MSGABS')}
    for reloc in original_relocs:
        owner = original_paras[word(expected, reloc)]
        struct.pack_into('<H', expected, reloc, mapping.segment_by_name(owner, 'CODE').para)
    assert expected == image.image[candidate_start:candidate_start + size], name
    return slots


def build(settings, target):
    """Retain the VMTs by constructing both objects in each stock link."""
    compiler = tptc.Toolchain(settings)
    work = Path(settings.build) / 'msgbases'
    temp = work / 'tmp'
    temp.mkdir(parents=True, exist_ok=True)
    os.environ['TMPDIR'] = str(temp)
    files = {p.name: str(p) for p in Path(settings.src).iterdir()
             if p.suffix in ('.PAS', '.OBJ', '.INC')}
    for name in ('pass_a', 'pass_b'):
        path = work / name
        path.mkdir(exist_ok=True)
        sources = files.copy()
        pad_size = settings.data_pad if name == 'pass_b' else 0
        if name == 'pass_b':
            for unit in ('MCOMMON', 'MSGSQU', 'MSGJAM'):
                p = path / (unit + '.PAS')
                source = Path(files[p.name]).read_text(encoding='latin-1')
                source = tpmatch.inject_padding(
                    source, unit, data_pad=pad_size, add_code_pad=unit != 'MCOMMON',
                    const_pad=pad_size if unit == 'MCOMMON' else 0,
                )
                p.write_bytes(source.replace('\n', '\r\n').encode('latin-1'))
                sources[p.name] = str(p)
        main = path / 'MBCHECK.PAS'
        source = tpmatch.generate_match_driver(
            target.unit_by_id['MSGJAM'], [],
            globals_unit=settings.globals_unit, extra_data_pad=pad_size,
            ref_globals_cpad=bool(pad_size),
        ).replace('program MATCHDRV;', 'program MBCHECK;')
        source = source.replace('  MCOMMON, MSGJAM;', '  Dos, MSGABS, MSGJAM, MSGSQU, MCOMMON;')
        source = source.replace('  __keep: Pointer;', """  __keep: Pointer;
  Jam: PMsgBaseJAM;
  Squish: PMsgBaseSquish;""")
        source = source.replace('end.\n', """  New(Jam, Init);
  Dispose(Jam, Done);
  New(Squish, Init);
  Dispose(Squish, Done);
end.
""")
        main.write_bytes(source.replace('\n', '\r\n').encode('ascii'))
        result = compiler.compile(str(path), str(main), extra_files=sources)
        if not result.ok:
            raise SystemExit(result.log.rstrip())
        yield name, Path(result.exe_path), Path(result.map_path)

def main():
    if not __debug__:
        raise SystemExit('Run without Python optimization to enable assertions.')
    settings = tptc.Settings.from_config(config.load(str(ROOT / 'exhume.toml')))
    target = tpmatch.load_target_context(settings)
    layouts = []
    for pass_name, exe, map_path in build(settings, target):
        image = tpimage.MZImage.parse(exe.read_bytes())
        mapping = tpmap.MapFile.parse(map_path.read_text(encoding='latin-1'))
        data = mapping.data_segment()
        layouts.append((data.para, public_offset(mapping, data.para, 'FileMode'),
                        public_offset(mapping, data.para, 'SqBSize'),
                        public_offset(mapping, data.para, 'ioCode')))
        for name in VMTS:
            code, padding, relocations = verify_code(target, image, mapping, name)
            slots = verify_vmt(target, image, mapping, name)
            print(f'PASS {name} {pass_name}: {code}/{code} code bytes, '
                  f'{padding} alignment bytes, {relocations}/{relocations} code relocations, '
                  f'{slots}/{slots} VMT slots and relocations')
    for layout_a, layout_b in zip(*layouts):
        assert layout_a != layout_b, (layout_a, layout_b)
    print('Linked verification: 2 resident units, 28407 code bytes per pass, '
          '215 VMT slots per pass')


if __name__ == '__main__':
    main()
