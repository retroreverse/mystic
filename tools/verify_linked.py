#!/usr/bin/env python3
"""Verify archive object methods and SPAWNO using stock Exhume builds."""

import argparse
from collections import Counter
from itertools import groupby
from pathlib import Path
import struct
import sys
import tempfile


ARCHIVES = ("AVIEW", "AVIEWRAR", "AVIEWLZH", "AVIEWARJ", "AVIEWZIP")
SYSTEM_OFFSETS = {
    0x029F: 0x029F, 0x04ED: 0x04ED, 0x04F4: 0x04F4, 0x0548: 0x0548,
    0x058C: 0x058C, 0x0B0F: 0x07A1, 0x0B4A: 0x07DC, 0x0BCB: 0x085D,
    0x0C35: 0x08C7, 0x0C9D: 0x092F, 0x0EC7: 0x09E7, 0x0FDC: 0x0AFC,
    0x0FF6: 0x0B16, 0x105B: 0x0B7B, 0x1087: 0x0BA7, 0x10F8: 0x0C18,
    0x1E14: 0x0DFF, 0x1E46: 0x0E31, 0x1EA0: 0x0E8B, 0x1EC4: 0x0EAF,
}


def word(code, off):
    return struct.unpack_from("<H", code, off)[0]


def build(tc, name, source, sources, root, overlays=False):
    with tempfile.TemporaryDirectory(prefix=name + "-", dir=root / "build") as tmp:
        path = Path(tmp, name + ".PAS")
        path.write_bytes(source.replace("\n", "\r\n").encode("ascii"))
        files = {f.name: str(f) for f in sources}
        result = tc.compile(tmp, str(path), extra_files=files, need_ovr=overlays)
        if not result.ok:
            raise SystemExit(result.log)
        exe = Path(result.exe_path).read_bytes()
        link_map = Path(result.map_path).read_text(encoding="latin-1")
        ovr = Path(result.ovr_path).read_bytes() if overlays else None
    return exe, link_map, ovr


def verify_archives(tc, root, target, target_overlays, units, tpimage, tpmap):
    source = """program AVCHECK;
uses Dos, Overlay, AView, AViewRAR, AViewLZH, AViewARJ, AViewZip;
{$O AView}
{$O AViewRAR}
{$O AViewLZH}
{$O AViewARJ}
{$O AViewZip}
var A: TArchive; S: ArcSearchRec; P: Pointer;
begin
  P := @Get_Arc_Type;
  A.Init;
  if A.Name(ParamStr(1)) then begin A.FindFirst(S); A.FindNext(S); end;
  A.Done;
end.
"""
    exe, link_map, ovr = build(tc, "AVCHECK", source,
                               (root / "src" / (name + ".PAS") for name in ARCHIVES),
                               root, overlays=True)
    candidate = tpimage.MZImage.parse(exe)
    link_map = tpmap.MapFile.parse(link_map)
    overlays, errors = tpimage.parse_fbov(exe, ovr)
    assert not errors, errors
    candidate_by_segment = {overlay.stub_segment: overlay for overlay in overlays}
    segment = {name: link_map.segment_by_name(name, "CODE").para
               for name in (*ARCHIVES, "DOS", "SYSTEM")}
    targets = {
        (units["SYSTEM"].segment, old): (segment["SYSTEM"], new)
        for old, new in SYSTEM_OFFSETS.items()
    }
    for name, old in (("FindFirst", 0x00E8), ("UnpackTime", 0x0164)):
        new = next(p.off for p in link_map.publics if p.symbol.upper() == name.upper()
                   and p.seg == segment["DOS"])
        targets[(units["DOS"].segment, old)] = (segment["DOS"], new)
    for name in ARCHIVES[1:]:
        targets[(units[name].segment, 0x20)] = (segment[name], 0x20)

    # New() passes a DGROUP VMT reference. Match the four VMT contents, including
    # the three method slots in each, with each MZ segment relocation resolved.
    vmt_map = dict(zip((0x0924, 0x0938, 0x094C, 0x0960), (0x000A, 0x001E, 0x0032, 0x0046)))
    archive_segments = {units[name].segment: segment[name] for name in ARCHIVES}
    dgroup = link_map.data_segment().start
    for old, new in vmt_map.items():
        target_start, candidate_start = 0x16000 + old, dgroup + new
        expected = bytearray(target.image[target_start:target_start + 20])
        for off in (10, 14, 18):
            assert target_start + off in target.relocs and candidate_start + off in candidate.relocs
            struct.pack_into("<H", expected, off, archive_segments[word(expected, off)])
        assert expected == candidate.image[candidate_start:candidate_start + 20], hex(old)

    total = 0
    for name in ARCHIVES:
        original = target_overlays[units[name].overlay_index]
        rebuilt = candidate_by_segment[segment[name]]
        assert original.entries == rebuilt.entries, name
        assert original.fixups == rebuilt.fixups, name
        expected = bytearray(original.code)
        for fixup in original.fixups:
            assert expected[fixup - 3] == 0x9A, (name, hex(fixup))
            target_address = word(expected, fixup), word(expected, fixup - 2)
            para, off = targets[target_address]
            struct.pack_into("<HH", expected, fixup - 2, off, para)
        if name == "AVIEW":
            for off in (0x216, 0x236, 0x256, 0x276):
                struct.pack_into("<H", expected, off, vmt_map[word(expected, off)])
            # DOS.FindFirst reports its status through the this-build DosError.
            assert word(expected, 0x1F7) == 0xD054
            dos_error = next(p.off for p in link_map.publics if p.symbol.upper() == "DOSERROR")
            struct.pack_into("<H", expected, 0x1F7, dos_error)
        if name == "AVIEWARJ":
            # The same 4 KiB read buffer is used in all three operands.
            buffer_offset = next(p.off for p in link_map.publics if p.symbol.upper() == "BUFF")
            for off in (0x41, 0x69, 0x7B):
                assert word(expected, off) == 0xBF54
                struct.pack_into("<H", expected, off, buffer_offset)
        assert len(expected) == len(rebuilt.code), name
        assert expected == rebuilt.code, name
        total += len(expected)
        print(f"  PASS  {name:<12} {len(expected):5} bytes, {len(original.entries)} entries, "
              f"{len(original.fixups)} FBOV fixups")
    return total


def verify_spawno(tc, root, target, units, tpimage, tpmap, omf):
    source = """program SPAWNCHK;
uses SPAWNO;
var R: Integer;
begin
  Init_SPAWNO('', 255, 0, 0);
  R := Spawn('COMMAND.COM', '', 0);
  WriteLn(R, Spawno_Error);
end.
"""
    obj = root / "src/SPAWNTP.OBJ"
    exe, link_map, _ = build(tc, "SPAWNCHK", source, (obj, root / "src/SPAWNO.PAS"), root)
    mz = tpimage.MZImage.parse(exe)
    link_map = tpmap.MapFile.parse(link_map)
    segment = link_map.segment_by_name("SPAWNO", "CODE")
    _, _, _, masks, _ = omf.module_masked(obj.read_bytes())
    mask = masks[1]
    original_start = units["SPAWNO"].segment * 16
    original = target.image[original_start:original_start + segment.length]
    rebuilt = mz.image[segment.start:segment.start + segment.length]
    assert len(original) == len(rebuilt) == len(mask) == 4622
    assert all(a == b or fixup for a, b, fixup in zip(original, rebuilt, mask))
    deltas = Counter()
    for fixup, group in groupby(range(len(mask)), mask.__getitem__):
        if fixup:
            offsets = list(group)
            assert len(offsets) % 2 == 0
            deltas.update((word(original, off) - word(rebuilt, off)) & 0xFFFF for off in offsets[::2])
    assert deltas == {0: 114, 0xD002: 200}, deltas
    assert target.image[original_start + segment.length:original_start + units["SPAWNO"].size] == b"\0\0"
    print(f"  PASS  SPAWNO       {len(original):5} bytes, 200 DGROUP adjustments at OMF fixups")
    return len(original)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parent = Path(__file__).resolve().parents[2]
    exhume_root = parent.parent if parent.name == "reconstructions" else parent / "dedos"
    parser.add_argument("--exhume", type=Path, default=exhume_root)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    sys.path[:0] = [str(args.exhume / "profiles/turbo-pascal/tools"), str(args.exhume / "tools")]
    import config
    import omf
    import tpimage
    import tpmap
    import tptc

    settings = tptc.Settings.from_config(config.load(str(root / "exhume.toml")))
    tc = tptc.Toolchain(settings)
    units = {unit.id: unit for unit in tpmap.load_units(settings.units_file)}
    exe = Path(settings.exe_path).read_bytes()
    target = tpimage.MZImage.parse(exe)
    overlays, errors = tpimage.parse_fbov(exe, Path(settings.ovr_path).read_bytes())
    assert not errors, errors
    total = verify_archives(tc, root, target, overlays, units, tpimage, tpmap)
    total += verify_spawno(tc, root, target, units, tpimage, tpmap, omf)
    print(f"linked verification: 6 units, {total} bytes")


if __name__ == "__main__":
    main()
