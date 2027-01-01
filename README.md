# Mystic BBS v1.05 (DOS, 1999-05-02)

## What This Is

Complete, byte-exact 16-bit MS-DOS Turbo Pascal source reconstruction of **Mystic BBS v1.05** (DOS, 1999-05-02; `MYSTIC.EXE` + `MYSTIC.OVR`, 41/41 non-RTL units). The rebuilt binaries are 100% SHA-256 bit-identical to the original 1999 release.

## Repository Layout

- `src/` — Reconstructed Turbo Pascal 7.0 source files (`.PAS` / `.INC`) and `SPAWNTP.OBJ`.
- `BUILD.BAT` — Standalone MS-DOS / FreeDOS / DOSBox build script (outputs to `BUILD\`).
- `docs/` — Reconstruction documentation (`UNIT_MAP.md`, `LINEAGE_MAP.md`, `RENAME_PROVENANCE.md`).
- `re/` — Reverse-engineering metadata (`units.toml`, `symbols.toml`, `dseg.toml`).
- `exhume.toml` & `matched.txt` — Automated verification configuration and matched unit list.

## Toolchain
- **Compiler:** Borland Turbo Pascal 7.0 (Oct 5, 1992 build, `TPC.EXE` + `TURBO.TPL`)
- **Switches:** `/B /L /$G+ /$O+` (`/L` uses disk link buffer to avoid real-mode 640 KB OOM)

## Building Under DOS
Ensure Turbo Pascal 7.0 (`TPC.EXE` and `TURBO.TPL`) is on your `PATH` (or set `TPC=C:\TP7\TPC.EXE`), then run from this directory:

```dos
BUILD.BAT
```

Outputs are written to `BUILD\MYSTIC.EXE` and `BUILD\MYSTIC.OVR` (or pass a custom output directory: `BUILD.BAT OUT`).

## Verification (`cmp -s 0`)
Both rebuilt binaries are 100% SHA-256 bit-identical to the original 1999-05-02 release:

| Binary | Size | SHA-256 | Status |
|---|---:|---|---|
| `MYSTIC.EXE` | 102,032 B | `041436881240cf80d2fda17087c079387e35e9cb457549f77a1a31d5a911efbd` | **Byte-exact (`cmp -s 0`)** |
| `MYSTIC.OVR` | 204,612 B | `26d924d0ce76f7a3a7ae345213aedf67490859f1c8b9f41978542a3709436bad` | **Byte-exact (`cmp -s 0`)** |

## Documentation
- [docs/UNIT_MAP.md](docs/UNIT_MAP.md)
- [docs/LINEAGE_MAP.md](docs/LINEAGE_MAP.md)
- [docs/RENAME_PROVENANCE.md](docs/RENAME_PROVENANCE.md)

## Running the Rebuilt Binaries

The original DOS distribution archive (`mbbs_105.zip` (377,364 B)) is attached to this repository's **GitHub Releases** so you have all default menus, data files, ANSI screens, and documentation needed to run the BBS. Extract the original archive into a DOS / DOSBox directory and replace the `.EXE` / `.OVR` files with the freshly compiled binaries from `BUILD\`.

## Lineage & Source Provenance

- **BBS Lineage:** Independent Turbo Pascal BBS with Renegade/Iniquity-inspired conventions (`Mystic BBS`)
- **Surviving Original / Donor Source:** Partial surviving Mystic Pascal source (`mystic`) plus minor shared third-party/utility overlap (`Iniquity 2.6`, `Renegade Y2K`)
- **Original vs. Reconstructed Coverage:** 25 / 44 units (**56.8%**) match surviving Mystic / donor source; the remaining 19 / 44 units (**43.2%**) were reconstructed directly from the v1.05 DOS binary (see [`docs/LINEAGE_MAP.md`](docs/LINEAGE_MAP.md) for the full unit-by-unit breakdown).

## Preservation & Rights Disclaimer

I claim **no ownership, copyright, or rights of any kind** over this software or this reconstructed source code. All rights remain with the original author(s) and rights holder(s).

This full decompilation is shared solely for historical preservation, education, bug fixing, and keeping decades-old software running on modern systems where the original source code is no longer publicly available. With modern LLMs, anyone can already decompile legacy binaries like this on their own—by sharing the finished reconstruction, I hope to save others from repeating the exact same compute-heavy experiments, wasting time, money, and electricity, and driving up power and GPU prices for everyone else.

- **If you are the original rights holder and lost your source code:** You are completely free to take this reconstruction and make it your own.
- **If you are the original rights holder and do not want this code hosted here:** Please contact me and I will gladly remove the reconstructed source code right away. If removed, I will replace it with a deterministic decompiler and script pipeline so that anyone who already owns an original binary can regenerate the code locally without needing an LLM—avoiding the wasted power, money, time, and hardware/energy cost of repeating the work.
