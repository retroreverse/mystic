# Mystic BBS v1.05 — Lineage Donor Map

## Donor Source Corpus
- **mystic**: `<workspace>/donors/mystic-src/mysticbbs-code` — top directives: `{$I-}` (4), `{$I+}` (4), `{$R-}` (1)
- **inq26**: `<bbs-lineage>/src_work/INIQUITY__inq26src` — top directives: `{$F-,A+,O+,G+,R-,S+,I+,Q-,V-,B-,X+,T-,P-,D-,L-,N-,E+}` (60), `{$I-}` (19), `{$I+}` (15), `{$F-,A+,O+,G+,R-,S+,I+,Q-,V-,B-,X+,T-,P-,N-,E+}` (9), `{$D+,L+}` (2)
- **rgy2k**: `<bbs-lineage>/src_work/RENEGADE__rgy2ksrc` — top directives: `{$A+,B-,D-,E-,F+,I-,L-,N-,O+,R-,S+,V-}` (78), `{$A+,B-,D-,E-,F+,I-,L-,N-,O+,R-,S-,V-}` (4), `{$A-,B-,D-,E-,F+,G+,I-,L-,N-,O+,P+,Q-,R-,S-,T-,V-,X+}` (2), `{$A+,B-,D-,E-,F+,I-,L-,N-,O-,R-,S-,V-}` (1), `{$A+,B-,D-,E-,F+,I-,L-,N-,O+,R-,S-,V-,X-}` (1)

## Resident & Main Program Units (3/16 with donor hits)

| Unit | Size | Strs | Suggested | Top Donor Units (hits / score) |
|------|-----:|-----:|-----------|--------------------------------|
| `MYSTIC` | 5,856 | 53 | `BOOT` | `rgy2k:RENEGADE__rgy2ksrc/boot.pas` (18 / 162.82), `rgy2k:RENEGADE__rgy2ksrc/sysop2b.pas` (18 / 162.82), `mystic:mystic/mystic.pas` (3 / 32.31) |
| `RES00` | 25,712 | 39 | `BBS_COMM` | `mystic:mystic/bbs_common.pas` (6 / 100.09), `mystic:mystic/bbs_io.pas` (8 / 66.6), `mystic:mystic/bbs_core.pas` (2 / 28.52) |
| `RES01` | 15,328 | 1 | `—` | — |
| `RES02` | 960 | 0 | `—` | — |
| `RES03` | 80 | 0 | `—` | — |
| `RES04` | 13,088 | 1 | `—` | `mystic:mystic/bbs_msgbase_squish.pas` (1 / 6.83) |
| `RES05` | 2,208 | 0 | `—` | — |
| `RES06` | 400 | 0 | `—` | — |
| `RES07` | 128 | 0 | `—` | — |
| `RES08` | 5,792 | 0 | `—` | — |
| `RES09` | 1,008 | 0 | `—` | — |
| `RES10` | 4,624 | 2 | `—` | — |
| `RES11` | 1,328 | 0 | `—` | — |
| `RES12` | 1,568 | 0 | `—` | — |
| `RES13` | 1,872 | 0 | `—` | — |
| `RES14` | 496 | 0 | `—` | — |

## FBOV Overlay Units (22/28 with donor hits)

| Unit | Size | Strs | Suggested | Top Donor Units (hits / score) |
|------|-----:|-----:|-----------|--------------------------------|
| `OVL00` | 3,207 | 14 | `—` | `rgy2k:RENEGADE__rgy2ksrc/boot.pas` (1 / 7.08), `rgy2k:RENEGADE__rgy2ksrc/maint.pas` (1 / 7.08), `mystic:mystic/bbs_cfg_archive.pas` (1 / 4.51) |
| `OVL01` | 5,732 | 47 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_useredit.pas` (8 / 54.92), `mystic:mystic/bbs_io.pas` (2 / 9.7), `inq26:INIQUITY__inq26src/src/go/CONFIG9.PAS` (1 / 6.37) |
| `OVL02` | 7,234 | 11 | `BBS_MENU` | `mystic:mystic/bbs_menus.pas` (7 / 86.97), `inq26:INIQUITY__inq26src/src/go/CONSTANT.PAS` (2 / 8.83), `inq26:INIQUITY__inq26src/src/go/CONFIG4.PAS` (1 / 4.28) |
| `OVL03` | 3,088 | 21 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_vote.pas` (18 / 220.59), `mystic:mystic/bbs_cfg_events.pas` (2 / 15.76), `mystic:mystic/bbs_cfg_menuedit.pas` (2 / 15.76) |
| `OVL04` | 2,706 | 21 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_events.pas` (18 / 235.31), `mystic:mystic/bbs_cfg_menuedit.pas` (2 / 15.76), `mystic:mystic/bbs_cfg_vote.pas` (2 / 15.76) |
| `OVL05` | 1,658 | 15 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_events.pas` (4 / 57.49), `mystic:mystic/bbs_cfg_menuedit.pas` (2 / 15.76), `mystic:mystic/bbs_cfg_vote.pas` (2 / 15.76) |
| `OVL06` | 2,719 | 17 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_events.pas` (5 / 71.14), `mystic:mystic/bbs_cfg_menuedit.pas` (2 / 15.76), `mystic:mystic/bbs_cfg_vote.pas` (2 / 15.76) |
| `OVL07` | 1,687 | 15 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_events.pas` (4 / 57.49), `mystic:mystic/bbs_cfg_menuedit.pas` (2 / 15.76), `mystic:mystic/bbs_cfg_vote.pas` (2 / 15.76) |
| `OVL08` | 13,949 | 149 | `—` | `mystic:mystic/bbs_cfg_events.pas` (1 / 17.45), `mystic:mystic/bbs_io.pas` (2 / 9.7), `rgy2k:RENEGADE__rgy2ksrc/sysop2k.pas` (1 / 7.59) |
| `OVL09` | 2,942 | 29 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_events.pas` (5 / 71.14), `mystic:mystic/bbs_cfg_menuedit.pas` (2 / 15.76), `mystic:mystic/bbs_cfg_vote.pas` (2 / 15.76) |
| `OVL10` | 2,544 | 22 | `—` | `inq26:INIQUITY__inq26src/src/go/CONFIG1.PAS` (1 / 5.66), `inq26:INIQUITY__inq26src/src/go/CONFIG4.PAS` (1 / 5.66) |
| `OVL11` | 5,403 | 46 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_events.pas` (3 / 29.42), `mystic:mystic/bbs_cfg_menuedit.pas` (3 / 24.11), `mystic:mystic/bbs_cfg_vote.pas` (2 / 15.76) |
| `OVL12` | 3,437 | 27 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_menuedit.pas` (3 / 27.87), `mystic:mystic/bbs_cfg_filebase.pas` (1 / 9.86), `mystic:mystic/bbs_cfg_events.pas` (1 / 7.39) |
| `OVL13` | 6,281 | 48 | `BBS_CFG_` | `mystic:mystic/bbs_cfg_menuedit.pas` (35 / 459.43), `rgy2k:RENEGADE__rgy2ksrc/sysop2l.pas` (2 / 23.83), `mystic:mystic/bbs_cfg_events.pas` (2 / 15.76) |
| `OVL14` | 1,786 | 2 | `—` | `mystic:mystic/bbs_edit_line.pas` (1 / 5.31) |
| `OVL15` | 6,299 | 6 | `—` | `mystic:mystic/bbs_edit_line.pas` (1 / 5.31), `mystic:mystic/bbs_edit_full.pas` (1 / 4.25), `rgy2k:RENEGADE__rgy2ksrc/mail1.pas` (1 / 4.25) |
| `OVL16` | 14,946 | 23 | `BBS_GENE` | `mystic:mystic/bbs_general.pas` (6 / 29.98), `mystic:mystic/bbs_filebase.pas` (1 / 4.25), `mystic:mystic/bbs_io.pas` (1 / 3.73) |
| `OVL17` | 21,060 | 22 | `BBS_MSGB` | `mystic:mystic/bbs_msgbase.pas` (9 / 144.24), `rgy2k:RENEGADE__rgy2ksrc/offline.pas` (3 / 21.7), `inq26:INIQUITY__inq26src/src/go/QWKMAIL.PAS` (2 / 16.28) |
| `OVL18` | 7,455 | 23 | `BBS_USER` | `mystic:mystic/bbs_user.pas` (7 / 88.33), `inq26:INIQUITY__inq26src/src/go/CONSTANT.PAS` (1 / 6.07), `mystic:mystic/mis_client_ftp.pas` (1 / 6.05) |
| `OVL19` | 26,054 | 8 | `—` | — |
| `OVL20` | 36,846 | 67 | `BBS_FILE` | `mystic:mystic/bbs_filebase.pas` (25 / 278.87), `rgy2k:RENEGADE__rgy2ksrc/offline.pas` (1 / 9.1), `rgy2k:RENEGADE__rgy2ksrc/execbat.pas` (1 / 6.83) |
| `OVL21` | 858 | 0 | `—` | — |
| `OVL22` | 469 | 0 | `—` | — |
| `OVL23` | 357 | 0 | `—` | — |
| `OVL24` | 490 | 0 | `—` | — |
| `OVL25` | 579 | 0 | `—` | — |
| `OVL26` | 3,890 | 7 | `BBS_DOOR` | `mystic:mystic/bbs_doors.pas` (7 / 48.54), `inq26:INIQUITY__inq26src/src/go/DOORS.PAS` (2 / 12.03), `rgy2k:RENEGADE__rgy2ksrc/doors.pas` (1 / 7.08) |
| `OVL27` | 2,548 | 4 | `—` | `mystic:mystic/bbs_sysopchat.pas` (2 / 34.14), `inq26:INIQUITY__inq26src/src/go/CONSTANT.PAS` (1 / 6.07) |

## Top Routine Anchors (for Direct Drop-In & Diff)

### `MYSTIC` (program, 5,856 B) → suggested `BOOT`
- `rgy2k:RENEGADE__rgy2ksrc/boot.pas:L77-456` **`findbadpaths`** (18 hits) — `CONNECT 115200`; `CONNECT 14400`
- `rgy2k:RENEGADE__rgy2ksrc/sysop2b.pas:L57-260` **`WhichBaud`** (18 hits) — `CONNECT 115200`; `CONNECT 14400`
- `mystic:mystic/mystic.pas:L142-153` **`CheckDIR`** (2 hits) — `does not exist.`; `ERROR:`

### `RES00` (resident, 25,712 B) → suggested `BBS_COMM`
- `mystic:mystic/bbs_common.pas:L241-296` **`DrawAccessFlags`** (4 hits) — `[Alias]                             `; `ALT (C)hat  (S)plit  (E)dit  (H)angu`
- `mystic:mystic/bbs_io.pas:L1242-1328` **`TBBSIO`** (2 hits) — `User ran out of time`; `Inactivity timeout`
- `mystic:mystic/bbs_core.pas:L274-302` **`TBBSCore`** (2 hits) — `User disconnected for system event`; `Event:`
- `mystic:mystic/bbs_io.pas:L372-691` **`TBBSIO`** (4 hits) — `Lightbar`; `Female`

### `OVL01` (overlay, 5,732 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_useredit.pas:L36-245` **`UpdatePage`** (8 hits) — `Calls Today`; `First Call`
- `mystic:mystic/bbs_io.pas:L372-691` **`TBBSIO`** (2 hits) — `Lightbar`; `Normal`

### `OVL02` (overlay, 7,234 B) → suggested `BBS_MENU`
- `mystic:mystic/bbs_menus.pas:L597-851` **`Do_Internal_Menu`** (3 hits) — `Error Loading Menu:`; `|CRError Loading`
- `mystic:mystic/bbs_menus.pas:L335-443` **`TMenuSystem`** (2 hits) — `|CR|14Menu not found, loading fallba`; `FIRSTCMD`
- `mystic:mystic/bbs_menus.pas:L117-334` **`TMenuSystem`** (2 hits) — `|CR|09Sysop Password:`; `User logged off`

### `OVL03` (overlay, 3,088 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (18 hits) — `|CR|15## Answer                     `; `|CR|09(A)dd, (D)elete, (E)dit, (Q)ui`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (2 hits) — `Delete which?`; `Edit which?`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (2 hits) — `Delete which?`; `Edit which?`

### `OVL04` (overlay, 2,706 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (18 hits) — `|CR|09(I)nsert, (D)elete, (E)dit, (Q`; `|CR|09Command (Q/Quit):`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (2 hits) — `Delete which?`; `Edit which?`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (2 hits) — `Delete which?`; `Edit which?`

### `OVL05` (overlay, 1,658 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (4 hits) — `|CR|09(I)nsert, (D)elete, (E)dit, (Q`; `|CR|09Command (Q/Quit):`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (2 hits) — `Delete which?`; `Edit which?`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (2 hits) — `Delete which?`; `Edit which?`

### `OVL06` (overlay, 2,719 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (5 hits) — `|CR|09(I)nsert, (D)elete, (E)dit, (Q`; `|CR|09Command (Q/Quit):`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (2 hits) — `Delete which?`; `Edit which?`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (2 hits) — `Delete which?`; `Edit which?`

### `OVL07` (overlay, 1,687 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (4 hits) — `|CR|09(I)nsert, (D)elete, (E)dit, (Q`; `|CR|09Command (Q/Quit):`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (2 hits) — `Delete which?`; `Edit which?`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (2 hits) — `Delete which?`; `Edit which?`

### `OVL08` (overlay, 13,949 B) → suggested `OVL08`
- `mystic:mystic/bbs_io.pas:L372-691` **`TBBSIO`** (2 hits) — `Lightbar`; `Normal`

### `OVL09` (overlay, 2,942 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (5 hits) — `|CR|09(I)nsert, (D)elete, (E)dit, (Q`; `|CR|09Command (Q/Quit):`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (2 hits) — `Delete which?`; `Edit which?`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (2 hits) — `Delete which?`; `Edit which?`

### `OVL11` (overlay, 5,403 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (3 hits) — `Insert before? (1-`; `Delete which?`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (3 hits) — `Delete which?`; `Move which?`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (2 hits) — `Delete which?`; `Edit which?`
- `rgy2k:RENEGADE__rgy2ksrc/multnode.pas:L382-430` **`showroom`** (2 hits) — `Private`; `Public`

### `OVL12` (overlay, 3,437 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (3 hits) — `[]ABCDEFGHIJKLMQ`; `Move which?`

### `OVL13` (overlay, 6,281 B) → suggested `BBS_CFG_`
- `mystic:mystic/bbs_cfg_menuedit.pas:L25-304` **`ModifyMenu`** (35 hits) — `|15## Hot-Key  Cmd Text             `; `|CR|09(E)dit, (I)nsert, (D)elete, (Q`
- `rgy2k:RENEGADE__rgy2ksrc/sysop2l.pas:L35-195` **`poarcconfig`** (2 hits) — `Insert before which (1-`; `Delete which?`
- `mystic:mystic/bbs_cfg_events.pas:L18-127` **`Event_Editor`** (2 hits) — `Delete which?`; `Edit which?`
- `mystic:mystic/bbs_cfg_vote.pas:L17-153` **`Vote_Editor`** (2 hits) — `Delete which?`; `Edit which?`

### `OVL16` (overlay, 14,946 B) → suggested `BBS_GENE`
- `mystic:mystic/bbs_general.pas:L295-403` **`View_BBS_List`** (4 hits) — `;SEARCH`; `DIALUP`

### `OVL17` (overlay, 21,060 B) → suggested `BBS_MSGB`
- `mystic:mystic/bbs_msgbase.pas:L2008-2341` **`Display_Header`** (4 hits) — `|CL|03From : |14|$R40|&1 |03Msg #   `; `|03Subj : |12|$R40|&3 |03See Also : `
- `mystic:mystic/bbs_msgbase.pas:L2666-2728` **`TMsgBase`** (2 hits) — `Scan for personal messages`; `Scan for new messages`
- `inq26:INIQUITY__inq26src/src/go/QWKMAIL.PAS:L180-483` **`qdUpdatePtrs`** (2 hits) — `MESSAGES.DAT`; `CONTROL.DAT`
- `rgy2k:RENEGADE__rgy2ksrc/offline.pas:L129-611` **`updatepointers`** (2 hits) — `MESSAGES.DAT`; `CONTROL.DAT`
- `mystic:mystic/bbs_msgbase.pas:L783-951` **`TMsgBase`** (2 hits) — `Sent Email to`; `Posted #`
- `mystic:mystic/bbs_msgbase.pas:L2342-2527` **`TMsgBase`** (2 hits) — `Sent Email to`; `Posted #`

### `OVL18` (overlay, 7,455 B) → suggested `BBS_USER`
- `mystic:mystic/bbs_user.pas:L1170-1297` **`TBBSUser`** (4 hits) — `Failed system password`; `ASCII login disabled`
- `mystic:mystic/bbs_user.pas:L851-988` **`TBBSUser`** (2 hits) — `Created Account:`; `NEW USER`

### `OVL20` (overlay, 36,846 B) → suggested `BBS_FILE`
- `mystic:mystic/bbs_filebase.pas:L3072-3381` **`Get_Next_File`** (12 hits) — `|CRFlags: F(a)iled, (F)ree, (O)fflin`; `|CR|09Move to which base (?/List):`
- `mystic:mystic/bbs_filebase.pas:L3387-3535` **`Do_Area`** (2 hits) — `|CR|12Upload files in all directorie`; `Mass upload`
- `mystic:mystic/bbs_filebase.pas:L2725-2812` **`TFileBase`** (3 hits) — `Downloaded:`; `Download of`
- `mystic:mystic/bbs_filebase.pas:L2445-2698` **`TFileBase`** (2 hits) — `Failed Upload:`; `Uploaded:`
- `mystic:mystic/bbs_filebase.pas:L2813-2908` **`TFileBase`** (2 hits) — `Download:`; `FAILED`

### `OVL26` (overlay, 3,890 B) → suggested `BBS_DOOR`
- `mystic:mystic/bbs_doors.pas:L56-100` **`Write_DORINFO`** (2 hits) — `DORINFO1.DEF`; `BAUD,N,8,1`
- `mystic:mystic/bbs_doors.pas:L144-210` **`Write_DOORSYS`** (2 hits) — `00/00/00`; `DOOR.SYS`
- `mystic:mystic/bbs_doors.pas:L101-143` **`Write_CHAINTXT`** (2 hits) — `CHAIN.TXT`; `SYSOP.`

### `OVL27` (overlay, 2,548 B) → suggested `OVL27`
- `mystic:mystic/bbs_sysopchat.pas:L255-292` **`OpenChat`** (2 hits) — `(ESC) to Quit, (Ctrl-R) to Redraw`; `Chat recorded`
