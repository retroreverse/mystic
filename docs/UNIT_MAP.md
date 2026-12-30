# Mystic BBS v1.05 for DOS

The original files are byte-for-byte identical to `MYSTIC.EXE` and
`MYSTIC.OVR` inside `MROOT.DAT` from the local `mbbs_105.zip` distribution.
The build is dated May 2, 1999 in that archive. [Mystic release history](https://wiki.mysticbbs.com/doku.php?id=releases)

The primary donor is `../donors/mystic-src/mysticbbs-code` at
`6c7bcf55ecc3f78358136c59238a9bde9c022b0d`. The archive adapters derive
from its `mystic/aview*.pas`, and the calendar and CRC work draws on
`mdl/m_datetime.pas` and `mdl/m_crc.pas`. The SPAWNO wrapper and object
are from `RENEGADE__rgy2ksrc`. See [the lineage map](LINEAGE_MAP.md)
for more donor candidates and literal anchors.

## Compiler and layout

- **Turbo Pascal 7.0, October 5, 1992.** Both compilers built the RTL probe.
  The first distinguishing CRT stretch at `131A:0083` is
  `B9 FF FF E8 3F 02 B8 37 00 91 F7 D0 33 D2` in both the target and
  October 5 build. The October 30 build emits
  `B8 E4 FF 99 E8 3C 02 F7 D0 F7 D2 B9 37 00`. The target also follows the
  October 5 variant in `Delay` at `CRT:02A8`. Changes in the surrounding
  CRT address operands agree with the respective initialized data and BSS
  locations.
- **RTL assignments.** The startup call selects `SYSTEM`. The probe confirms
  `CRT`, `DOS` (date/time, search, attribute and environment routines) and
  `OVERLAY` (file opening and FBOV handling). The two compilers generate
  identical DOS and OVERLAY probe segments for the same set of references.
  SYSTEM and DOS smart-link different routine sets into the probe and the
  original, so the stock contiguous SYSTEM probe reports differences in both
  builds. The Printer probe contains a 54-byte initialized unit with its own
  startup call. Mystic's startup calls SYSTEM and CRT, and no Printer
  segment was found. Using the October 30 package, unused WinDos and Objects
  produced zero-length segments and the Drivers probe had no matching
  resident block. The registry identifies the four linked Borland units.
- **DGROUP `0x1600`.** `SYSTEM:0000` starts with `BA 00 16 8E DA`
  (`MOV DX,1600h; MOV DS,DX`). The immediate at load-image offset
  `0x14101` has an MZ relocation. The initialized data and BSS follow the
  SYSTEM code region.
- **Build options.** The stock Exhume driver uses
  `/B /GS /GP /$G+ /$O+`. The original uses 286 generation and FBOV overlays.
  Match builds apply local `F`, `A`, `S` and `I` directives where the
  binary demonstrates their effect. The switches that make the probe and
  recovered units reproduce are verified. The historical compiler invocation
  and defaults for units with no recovered source remain unknown.
- The registry covers **45 linked code regions** and **274,608 bytes**,
  including resident paragraph padding. The executable load module is
  `0x16A10` bytes with 2,327 relocations and entry `0000:13E1`. FBOV
  contributes 28 overlays with 186,224 code bytes.

## Unit map

Registry names are DOS-friendly. The legacy identifier and paragraph identify
each region independently of its name. Names for unresolved source units are
working names based on the evidence shown. **Exhume** means the stock two-pass
matcher accepted the whole unit. **Linked** means the supplemental verifier
checked the entire linked payload and its address operands.

| Legacy ID | Registry ID | Paragraph | Bytes | Purpose and evidence |
| --- | --- | ---: | ---: | --- |
| MYSTIC | MYSTIC | 0000 | 5,856 | Program startup, argument handling, data validation, overlay and FOSSIL initialization. Later `mystic.pas`; modem response strings also occur in Renegade. |
| RES00 | MCOMMON | 0171 | 25,712 | Terminal I/O, prompts and sysop status, session timing and common BBS/file helpers. Later `bbs_common`, `bbs_io`, `bbs_core`. |
| RES01 | MSGJAM | 07F3 | 15,328 | Probable JAM message-base backend. Large message object, invokes calendar conversion and CRC32, paired with Squish at the message-base call sites. Later `bbs_msgbase_jam`. |
| RES02 | M_DATE | 0BB1 | 960 | Gregorian/Julian, Unix and DOS timestamp conversions. Calendar formulas in later MDL `m_datetime`. **Exhume**. |
| RES03 | M_CRC | 0BED | 80 | CRC32 byte update. Later MDL `m_crc` attributes the CRC32 implementation to Stephen Satchell and Chuck Forsberg. **Exhume**. |
| RES04 | MSGSQU | 0BF2 | 13,088 | Squish backend. Sets Squish frame ID `$AFAE4453` at `1D91`; later `bbs_msgbase_squish`. |
| RES05 | MFILEIO | 0F24 | 2,208 | DOS file wrappers including access-denied retries around Reset, BlockRead and BlockWrite. Later MDL `m_fileio`. |
| RES06 | MSGABS | 0FAE | 400 | Probable abstract message-base methods and virtual dispatch helpers. Later `bbs_msgbase_abs` is the donor reference. |
| RES07 | SCREENS | 0FF2 | 128 | Save and restore 80×25 color text page and CRT cursor/attribute. Save buffer is 4,003 bytes. **Exhume**. |
| RES08 | MSTRINGS | 0FFD | 5,792 | Short-string cleanup, conversion, formatting and date text helpers. Later MDL `m_strings` and `m_datetime`. |
| RES09 | DOS | 1167 | 1,008 | Borland DOS RTL, including `GetDate` at `0000`, `FindFirst` at `00E8` and `UnpackTime` at `0164`. |
| RES10 | SPAWNO | 11A6 | 4,624 | Ralf Brown SPAWNO 4.10 swapping process launcher. Renegade TPU wrapper and linked `SPAWNTP.OBJ` donor. **Linked**. |
| RES11 | MANSI | 12C7 | 1,328 | ANSI sequence parsing and CRT emulation. Later MDL `m_term_ansi` and `m_output_crt` provide comparable functionality. |
| RES12 | CRT | 131A | 1,568 | Borland CRT keyboard, text-mode display and timer. Initialization at `000D`. |
| RES13 | OVERLAY | 137C | 1,872 | Borland overlay manager, with executable/PATH search and FBOV loading. |
| RES14 | FOSSIL | 13F1 | 496 | DOS FOSSIL adapter. INT 14h and the `1954h` init signature identify it. Exact historical unit name and object provenance are open. |
| SYSTEM | SYSTEM | 1410 | 7,936 | Borland Pascal startup and runtime, including DGROUP setup. |
| OVL00 | BBS_WFC | 016E | 3,207 | Waiting-for-caller screen, modem initialization, answering and hang-up. |
| OVL01 | CFGUSER | 07B8 | 5,732 | User editor. Later `bbs_cfg_useredit`. |
| OVL02 | BBSMENU | 07BB | 7,234 | Menus, command dispatch and fallback menus. Later `bbs_menus`. |
| OVL03 | CFGVOTE | 07BE | 3,088 | Voting booth editor. Later `bbs_cfg_vote` retains the DOS UI prompts. |
| OVL04 | CFGEVENT | 07C1 | 2,706 | Scheduled event editor. Later `bbs_cfg_events` retains the edit flow. |
| OVL05 | CFGARC | 07C4 | 1,658 | Archive command configuration. Later `bbs_cfg_archive` has a rewritten form UI. |
| OVL06 | CFGGROUP | 07C7 | 2,719 | File and message group editors. Later `bbs_cfg_groups`. |
| OVL07 | CFGPROT | 07CA | 1,687 | External transfer protocol configuration. Later `bbs_cfg_protocol`. |
| OVL08 | CFGSYS | 07CD | 13,949 | System settings, paths, modem nodes and new-user configuration. Later `bbs_cfg_syscfg`. |
| OVL09 | CFGLANG | 07D0 | 2,942 | Language editor. Later `bbs_cfg_theme` performs related work. |
| OVL10 | CFGSEC | 07D3 | 2,544 | Security levels, quotas, ratios and access flags. Later `bbs_cfg_seclevel`. |
| OVL11 | CFGMSG | 07D6 | 5,403 | Message base configuration. Later `bbs_cfg_msgbase`. |
| OVL12 | CFGFILE | 07D9 | 3,437 | File base configuration. Later `bbs_cfg_filebase`. |
| OVL13 | CFGMENU | 07DC | 6,281 | Menu editor. Later `bbs_cfg_menuedit` preserves distinctive prompts. |
| OVL14 | EDITLINE | 07DF | 1,786 | Line-oriented message editor with temporary message storage. Later `bbs_edit_line`. |
| OVL15 | EDITFULL | 07E2 | 6,299 | Full-screen message editor with `fshelp` screen. Later `bbs_edit_full`. |
| OVL16 | BBSGEN | 07E5 | 14,946 | General commands, voting, BBS list, and user/channel chat. Later `bbs_general` and chat units. |
| OVL17 | BBSMSG | 07EE | 21,060 | Message and email UI, posting, scanning, QWK. Later `bbs_msgbase`; QWK filenames are shared with Iniquity and Renegade. |
| OVL18 | BBSUSER | 0FC7 | 7,455 | Login, account creation and settings. Later `bbs_user`. |
| OVL19 | MPLEXEC | 0FD0 | 26,054 | Mystic Programming Language executor. MPE version and error strings are present; later `mpl_execute`. |
| OVL20 | BBSFILE | 0FD3 | 36,846 | File listings, uploads and downloads, FILE_ID.DIZ and archive display. Later `bbs_filebase`. |
| OVL21 | AVIEW | 0FDE | 858 | Archive detection and dispatch to the four built-in readers. Later `aview.pas`. **Linked**. |
| OVL22 | AVIEWRAR | 0FE3 | 469 | RAR directory reader. Later `aviewrar.pas`. **Linked**. |
| OVL23 | AVIEWLZH | 0FE6 | 357 | LZH directory reader. Later `aviewlzh.pas`. **Linked**. |
| OVL24 | AVIEWARJ | 0FE9 | 490 | ARJ directory reader with a 4 KiB input buffer. Later `aviewarj.pas`. **Linked**. |
| OVL25 | AVIEWZIP | 0FEC | 579 | ZIP directory reader. Later `aviewzip.pas`. **Linked**. |
| OVL26 | BBSDOORS | 0FEF | 3,890 | Door launch and DORINFO1.DEF, CHAIN.TXT and DOOR.SYS files. Later `bbs_doors`. |
| OVL27 | SYSCHAT | 0FFA | 2,548 | Sysop chat and transcript logging. Later `bbs_sysopchat`. |

## Third-party dependencies

- `SPAWNTP.OBJ` is the Ralf Brown 4.10 object from the Renegade donor.
  Its compiled segment has 4,622 data and instruction bytes. Of the 314
  OMF fixup words, 114 are unchanged and 200 move by the same DGROUP delta.
  The other two registry bytes are paragraph padding. The Pascal wrapper
  and object are in `src/`. A modern port can replace the DOS swapping
  layer with native process creation.
- The DOS program calls a resident FOSSIL driver such as X00 or BNU via the
  adapter at `13F1`. The target establishes the interface; no exact
  additional FOSSIL TPU/OBJ has been identified.
- The later JAM and Squish donors use `mkcrap.pas` and refer to inherited
  code. Mystic 1.05 has resident message-base code and the Squish frame
  signature. An original separately compiled MKMsg object or TPU has yet
  to be identified. Record and API comparisons with MKMsg are a lineage lead.
- Mystic's 1.05 manual documents external transfer executables such as
  `CEXYZ.EXE`. The supplied `PROTOCOL.DAT` invokes it for X/Y/Zmodem.
  The four `AView` readers inspect archive directories. No linked Zmodem
  unit is established for this build.
- The stock Borland `TURBO.TPL` provides all four identified RTL units.
  Shared prompts, QWK filenames, and door formats in Renegade, Iniquity and
  Impulse establish comparable behavior. SPAWNO has the direct object match.
  No additional binary-only library is confirmed.

## Version 1.05 disk records

Offsets below are decimal and start at the length byte for a Pascal
short string. The matching install archive's `MDATA.DAT` provides default
records. Editor code confirms record strides. Later `records.pas` supplies
field names where the DOS code or data corroborates them.

| File or record | Bytes per record | Verified offsets and evidence |
| --- | ---: | --- |
| `ARCHIVE.DAT` / `RecArchive` | 208 | Description 0 (`String[20]`), extension 21 (`String[3]`), pack 25, unpack 86, view 147 (all `String[60]`). Four install records and `CFGARC:0178`. |
| `PROTOCOL.DAT` / `RecProtocol` | 150 | Key 0, description 1 (`String[25]`), batch flag 27, receive command 28, send command 89 (both `String[60]`). Six install records, including the batch and non-batch variants. |
| `EVENTS.DAT` / `EventRec` | 43 | Active 0, name 1 (`String[30]`), forced 32, errorlevel 33, execution time 34 (signed 16-bit), warning 36, offhook 37, node 38, last run 39 (32-bit DOS timestamp). `CFGEVENT:0228` and accesses relative to DS:`2978`. |
| `USERS.DAT` | 390 | `BBSUSER:0061` sets the typed-file stride; the record begins at DS:`3614`. Status byte 0 and handle at 1 (`String[30]`) are visible in lookup. Detailed field map pending. |
| `SECURITY.DAT` | 58 | 255 records in the install archive. `CFGSEC:0246` confirms the stride. |
| `FBASES.DAT` | 204 | Name 0, filename 41, access strings 59, 80, 101, 122, path 143. One install record; `CFGFILE:02A8` confirms the stride. |
| `MBASES.DAT` | 282 | Name 0, QWK name 41, filename 55, path 64, access strings 108, 129, 150, 171, origin 213. Two install records; `CFGMSG:042C` confirms the stride. |
| `LANGUAGE.DAT` | 341 | Filename 0, description 9, text path 40, menu path 81. One install record; `CFGLANG:0304` confirms the stride. |
| `MYSTIC.DAT` | 1,467 | The default file is 1,467 bytes. `BBSUSER:1764` supplies the same value to file Reset. Field layout pending. |
| Archive listing result | 60 | `ArcSearchRec` has name 0 (`String[50]`), size 51, DOS timestamp 55, attributes 59. All archive readers use these offsets. |

`src/RECORDS.PAS` contains the completed layouts for Archive, Protocol and
Event. A native TP7 probe confirmed their sizes and offsets under emu2.
The remaining offsets are recorded here pending complete layouts.

## Matching and next batches

The stock gate covers **3 units and 1,149 bytes**, including the opcode
mutation test. `matched.txt` only lists whole units accepted by that gate.
The linked verifier covers **6 additional units and 7,375 bytes**. It checks
the archive code, overlay entry offsets and fixup locations, resolves the
archive VMT references and named address changes, and checks the SPAWNO
OMF fixup delta. These six units remain marked WIP because the stock
matcher expects unit-level MAP symbols for every routine and reads
SPAWNO's assembly helpers as a pre-entry literal pool. The combined
verification covers **9 units and 8,524 bytes** before resident padding.

Run the checks from the project directory.

```sh
export EXHUME_CONFIG="$PWD/exhume.toml"
export PYTHONDONTWRITEBYTECODE=1
python3 ../dedos/tools/match.py M_DATE -v
python3 ../dedos/tools/match.py M_CRC -v
python3 ../dedos/tools/match.py SCREENS -v
python3 tools/verify_linked.py
python3 ../dedos/tools/gate.py check --all --fail-test
```

1. Recover the common editor helpers and globals at their verified DGROUP
   offsets. Start with `CFGEVENT` and `CFGVOTE`, whose later donors
   preserve UI flow. Follow with `CFGARC` and `CFGPROT`, using the
   recovered packed records and period editor strings.
2. Map the remaining user, security, file/message base and system fields.
   Cross-check offsets against the companion DOS executables in the same
   install archive.
3. Register the message-base VMTs and compare the later Mystic and MKMsg
   sources against the JAM, Squish and abstract methods. Assign the
   FOSSIL and ANSI adapter methods by call site.
