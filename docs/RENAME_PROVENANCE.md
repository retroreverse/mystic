# Mystic 1.05 — symbol naming reconciliation

Sandbox: `build/workers/RENAME_MYS`. Nothing committed. Row-by-row map: `RENAME_MAP.tsv`.

## Result

| | before | after |
|---|---:|---:|
| Generic routine rows in `re/symbols.toml` (`ovlNN_fn_XXXX`) | 83 | **0** |
| Generic routine names in `src/` | 83 | **0** |
| Generic globals | 0 | 0 |

Clean gate after the final edit:
`gate: 30 unit(s), 217/217 routines, 188640/188640 bytes (100.0%) in 186.50s — PASS`
`FAIL-TEST: mutated MYSTIC.ExitHandle+0 -> detected (DIFF)`

## Provenance: 83 of 83 from the Mystic donor (`donors/mystic-src/mysticbbs-code/mystic`)

| Unit (1.05) | Count | Donor file / class |
|---|---:|---|
| BBSUSER | 22 | `bbs_user.pas` TBBSUser (`SearchUser`, `FindUser`, `GetMatrixUser`, `Get*`, `CreateNewUser`, `User_Logon`, `User_Logon2`) |
| BBSGEN | 21 | `bbs_general.pas` (`Editor`, `Upgrade_User_Level`, `AutoSig_*`, `Voting_*`, `Add_Booth`, `*_TimeBank`, `*_BBS_List`, `ShowOneLiners`, `ShowUserList`, `ShowLastCallers`, `PageForSysopChat`, `ShowRandomQuote`), `bbs_user.pas` (`Edit_User_Settings`), `bbs_nodeinfo.pas` (`Show_Whos_Online`, `Send_Node_Message`, `CheckNodeMessages`), `bbs_nodechat.pas` (`Node_Chat`) |
| BBSFILE | 26 | `bbs_filebase.pas` TFileBase (25), plus `bbs_msgbase.pas` `MessageUpload` |
| BBSMSG | 9 | `bbs_msgbase.pas` TMsgBase |
| BBSMENU | 3 | `bbs_menus.pas` (`ExecuteCommand`, `LoadMenu`, `ExecuteMenu`) |
| CFGSYS | 1 | `bbs_cfg_main.pas` `Configuration_MainMenu`. The donor's `*S` menu command calls it, as the 1.05 BBSMENU `'S'` does |
| MPLEXEC | 1 | `mpl_execute.pas` `ExecuteMPL` |

Each pairing rests on matching parameter lists, and most also on the shared prompt numbers each routine uses (`GetPrompt(n)`):
for example 138 for `Show_Whos_Online`, 146 for `Send_Node_Message`, 123 for `CheckEMail` and 352 for `MessageUpload`. Donor
spelling is kept exactly, underscores included, consistent with existing 1.05 names such as `Configuration_ArchiveEditor`.
Per-row evidence is in `RENAME_MAP.tsv`.

## Notes

- None of the new names clashes with an existing code identifier. The only `Editor` hits are in strings and comments.
- Out of scope and untouched: the `Unknown*`/`Seg0040`/`Test8086` typed-constant and RTL labels in `re/dseg.toml`.
- No line exceeds 127 characters. Encoding and line endings are unchanged.
