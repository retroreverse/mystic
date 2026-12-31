{ BBS startup and session control. }
program Mystic;

{ Mystic BBS v1.05 main program: start-up checks, command line and the
  logon/menu loop. }
{$A+,F+,G+,S-,I+,B-,R-,O+}
{$M 40000,0,100000}

uses
  Fossil, Overlay, Crt, MAnsi, Spawno, Dos, Records, MCommon,
  MStrings, SysChat, Screens, BBSDoors, AViewZIP, AViewARJ, AViewLZH, AViewRAR, AView,
  BBSFile, MPLExec, BBSUser, MSGABS, MFileIO, MSGSQU, M_CRC, M_Date, MSGJAM,
  BBSMsg, BBSGen, EditFull, EditLine, CfgMenu, CfgFile, CfgMsg, CfgSec,
  CfgLang, CfgSys, CfgProt, CfgGroup, CfgArc, CfgEvent, CfgVote,
  BBSMenu, CfgUser, BBS_WFC;

{$O BBS_WFC}
{$O BBSUSER}
{$O BBSMENU}
{$O BBSGEN}
{$O BBSMSG}
{$O BBSFILE}
{$O BBSDOORS}
{$O MPLEXEC}
{$O EDITLINE}
{$O EDITFULL}
{$O SYSCHAT}
{$O AVIEW}
{$O AVIEWARJ}
{$O AVIEWLZH}
{$O AVIEWRAR}
{$O AVIEWZIP}
{$O CFGMENU}
{$O CFGARC}
{$O CFGEVENT}
{$O CFGFILE}
{$O CFGGROUP}
{$O CFGLANG}
{$O CFGSEC}
{$O CFGMSG}
{$O CFGPROT}
{$O CFGSYS}
{$O CFGUSER}
{$O CFGVOTE}

var
  ExitSave: Pointer;  { Previous exit handler }
  ParamIdx: Byte;  { Command line argument index }
  Param: String;  { Command line option }
  ParamPad: Word;  { Argument padding }

{$I-}
{ Release resources on exit. }
procedure ExitHandle;
begin
  ExitProc := ExitSave;
  if ErrorAddr <> nil then begin
    WritePrompt('|CR|12System Error #' + strI2S(ExitCode));
    SetEditorStatus('ERROR #: ' + strI2S(ExitCode));
    ExitCode := 1;
  end;
  Close(PromptFile);
  SetNodeAction('');
  if UserNumber <> -1 then begin
    CurrentUser.LastOn := CurDateDos;
    if (TimeOffset > 0) and (TimeSaved > TimeOffset) then
      CurrentUser.TimeLeft := TimeSaved - (TimeOffset - TimeLeft)
    else
      CurrentUser.TimeLeft := TimeLeft;
    Reset(UserFile);
    Seek(UserFile, UserNumber - 1);
    Write(UserFile, CurrentUser);
    Close(UserFile);
  end;
  if Unknown0004 or Unknown0005 then begin
    Reset(EventFile);
    while not Eof(EventFile) do begin
      Read(EventFile, Event);
      if Event.Name = NextEvent.Name then begin
        Event.LastRan := CurDateDos;
        Seek(EventFile, FilePos(EventFile) - 1);
        Write(EventFile, Event);
      end;
    end;
    Close(EventFile);
  end;
  if ExitLevel <> 0 then ExitCode := ExitLevel;
  if Unknown0005 then ExitCode := NextEvent.ErrLevel;
  SetEditorStatus('-');
  if not LocalMode then begin
    HangUp;
    if Unknown0004 or (Unknown0005 and NextEvent.Offhook) then ModemOffHook;
    Com^.DeinitPort;
    Dispose(Com, Done);
  end;
  DirClean(TempPath);
  TextAttr := 14;
  Window(1, 1, 80, 25);
  ClrScr;
  WriteLn('Exiting with Errorlevel ', ExitCode);
  Halt(ExitCode);
end;

{ Check the startup directory. }
procedure CheckDIR(Dir: String);
begin
  if not DirExists(Dir) then begin
    WriteLn('ERROR: ' + Dir + ' does not exist.');
    WriteLn;
    WriteLn('Create it and re-run Mystic BBS.');
    Halt(1);
  end;
end;
{$I+}

{ Initialize BBS services. }
procedure InitSystem;
var
  Count: Byte;  { Number of entries }
  Str: String;
begin
  {$I-}
  OvrInit('MYSTIC.OVR');
  if OvrResult <> 0 then begin
    WriteLn('Error Reading MYSTIC.OVR');
    Halt(1);
  end;
  OvrInitEMS;
  if OvrResult = 0 then EMSOverlay := True;
  if not ShareInstalled then begin
    WriteLn('SHARE.EXE must be installed');
    Halt(1);
  end;
  DetectOS;
  FileMode := 66;
  Assign(ConfigFile, 'MYSTIC.DAT');
  Reset(ConfigFile);
  {$I+}
  if IOResult <> 0 then begin
    WriteLn('Error Reading MYSTIC.DAT');
    Halt(1);
  end;
  Read(ConfigFile, Config);
  Close(ConfigFile);
  CheckDIR(Config.SystemPath);
  CheckDIR(Config.AttachPath);
  CheckDIR(Config.DataPath);
  CheckDIR(Config.MsgsPath);
  CheckDIR(Config.ProtocolPath);
  CheckDIR(Config.ArchivePath);
  CheckDIR(Config.QWKPath);
  CheckDIR(Config.ScriptPath);
  CheckDIR(Config.LogsPath);
  {$I-} MkDir(Config.SystemPath + 'TEMP' + strI2S(NodeNumber)); {$I+}
  if IOResult <> 0 then ;
  Assign(ModemFile, Config.DataPath + 'NODE' + strI2S(NodeNumber) + '.DAT');
  {$I-} Reset(ModemFile); {$I+}
  if IOResult <> 0 then begin
    Modem.ComPort := 2;
    Modem.BaudRate := 19200;
    Modem.Unknown6 := 1;
    Modem.Unknown7 := 0;
    Modem.InitStr := 'ATZ|';
    Modem.OffhookStr := 'ATM0H1|';
    Modem.HangupStr := '+++~~~~ATH0|~~~~';
    Modem.OkStr := 'OK';
    Modem.RingStr := 'RING';
    Modem.AnswerStr := 'ATA|';
    Modem.Unknown5 := 0;
    Modem.Connect[1].Baud := 1200;
    Modem.Connect[1].Result := 'CONNECT 1200';
    Modem.Connect[2].Baud := 2400;
    Modem.Connect[2].Result := 'CONNECT 2400';
    Modem.Connect[3].Baud := 4800;
    Modem.Connect[3].Result := 'CONNECT 4800';
    Modem.Connect[4].Baud := 7200;
    Modem.Connect[4].Result := 'CONNECT 7200';
    Modem.Connect[5].Baud := 9600;
    Modem.Connect[5].Result := 'CONNECT 9600';
    Modem.Connect[6].Baud := 12000;
    Modem.Connect[6].Result := 'CONNECT 12000';
    Modem.Connect[7].Baud := 14400;
    Modem.Connect[7].Result := 'CONNECT 14400';
    Modem.Connect[8].Baud := 16800;
    Modem.Connect[8].Result := 'CONNECT 16800';
    Modem.Connect[9].Baud := 19200;
    Modem.Connect[9].Result := 'CONNECT 19200';
    Modem.Connect[10].Baud := 21600;
    Modem.Connect[10].Result := 'CONNECT 21600';
    Modem.Connect[11].Baud := 24000;
    Modem.Connect[11].Result := 'CONNECT 24000';
    Modem.Connect[12].Baud := 26400;
    Modem.Connect[12].Result := 'CONNECT 26400';
    Modem.Connect[13].Baud := 28800;
    Modem.Connect[13].Result := 'CONNECT 28800';
    Modem.Connect[14].Baud := 31200;
    Modem.Connect[14].Result := 'CONNECT 31200';
    Modem.Connect[15].Baud := 33600;
    Modem.Connect[15].Result := 'CONNECT 33600';
    Modem.Connect[16].Baud := 38400;
    Modem.Connect[16].Result := 'CONNECT 38400';
    Modem.Connect[17].Baud := 57600;
    Modem.Connect[17].Result := 'CONNECT 57600';
    Modem.Connect[18].Baud := 115200;
    Modem.Connect[18].Result := 'CONNECT 115200';
    ReWrite(ModemFile);
    Write(ModemFile, Modem);
    Reset(ModemFile);
  end;
  Read(ModemFile, Modem);
  Close(ModemFile);
  Assign(RoomFile, Config.DataPath + 'CHATROOM.DAT');
  {$I-} Reset(RoomFile); {$I+}
  if IOResult <> 0 then begin
    ReWrite(RoomFile);
    Room.Name := 'None';
    for Count := 1 to 99 do
      Write(RoomFile, Room);
  end;
  Close(RoomFile);
  SetNodeAction('');
  Assign(LanguageFile, Config.DataPath + 'LANGUAGE.DAT');
  {$I-} Reset(LanguageFile); {$I+}
  if IOResult <> 0 then begin
    Language.Desc := 'Default';
    Language.FileName := 'DEFAULT';
    Language.TextPath := Config.SystemPath + 'TEXT\';
    Language.MenuPath := Config.SystemPath + 'MENUS\';
    Language.LightbarYN := True;
    Language.HighlightYes := '|09|17Ý|15Yes|09Þ|16  |14N|11o ';
    Language.HighlightNo := '|14 Y|11es  |09|17Ý|15No|09Þ|16';
    Language.InputColor := 31;
    Language.QuoteColor := 31;
    Language.EchoChar := '*';
    Language.InputChar := ' ';
    Language.TagChar := #251;
    Language.AllowASCII := True;
    Language.AllowANSI := True;
    Language.FileSearchHi := 112;
    Language.FileDescLo := 11;
    ReWrite(LanguageFile);
    Write(LanguageFile, Language);
  end;
  Close(LanguageFile);
  if not LoadLanguage(Config.DefLanguage) then begin
    WriteLn('ERROR: Default language file not found.');
    if not LocalMode then begin
      WriteLn('Run in local mode.');
      Halt(1);
    end;
    WriteLn;
    WriteLn('Available languages: ');
    Reset(LanguageFile);
    while not Eof(LanguageFile) do begin
      Read(LanguageFile, Language);
      WriteLn('   ' + Language.FileName);
    end;
    Close(LanguageFile);
    WriteLn;
    Write('New default: ');
    Str := ReadInput(8, 8, 2, '');
    if LoadLanguage(Str) then begin
      Config.DefLanguage := Str;
      Reset(ConfigFile);
      Write(ConfigFile, Config);
      Close(ConfigFile);
    end else begin
      WriteLn;
      WriteLn(Str + ' does not exist, create it with MAKELANG');
      Halt(1);
    end;
  end;
  Assign(UserFile, Config.DataPath + 'USERS.DAT');
  {$I-} Reset(UserFile); {$I+}
  if IOResult <> 0 then ReWrite(UserFile);
  Close(UserFile);
  Assign(FBaseFile, Config.DataPath + 'FBASES.DAT');
  {$I-} Reset(FBaseFile); {$I+}
  if IOResult <> 0 then ReWrite(FBaseFile);
  Close(FBaseFile);
  Assign(MBaseFile, Config.DataPath + 'MBASES.DAT');
  {$I-} Reset(MBaseFile); {$I+}
  if IOResult <> 0 then ReWrite(MBaseFile);
  Close(MBaseFile);
  Assign(MessageGroupFile, Config.DataPath + 'GROUPS_G.DAT');
  {$I-}
  Reset(MessageGroupFile);
  if IOResult <> 0 then ReWrite(MessageGroupFile);
  Close(MessageGroupFile);
  {$I+}
  Assign(FileGroupFile, Config.DataPath + 'GROUPS_F.DAT');
  {$I-} Reset(FileGroupFile); {$I+}
  if IOResult <> 0 then ReWrite(FileGroupFile);
  Close(FileGroupFile);
  Assign(ProtocolFile, Config.DataPath + 'PROTOCOL.DAT');
  {$I-} Reset(ProtocolFile); {$I+}
  if IOResult <> 0 then ReWrite(ProtocolFile);
  Close(ProtocolFile);
  Assign(SecurityFile, Config.DataPath + 'SECURITY.DAT');
  {$I-} Reset(SecurityFile); {$I+}
  if IOResult <> 0 then begin
    ReWrite(SecurityFile);
    for Count := 1 to 255 do
      Write(SecurityFile, Security);
  end;
  Close(SecurityFile);
  Assign(LastCallerFile, Config.DataPath + 'CALLERS.DAT');
  {$I-} Reset(LastCallerFile); {$I+}
  if IOResult <> 0 then ReWrite(LastCallerFile);
  Close(LastCallerFile);
  Assign(ArchiveFile, Config.DataPath + 'ARCHIVE.DAT');
  {$I-} Reset(ArchiveFile); {$I+}
  if IOResult <> 0 then ReWrite(ArchiveFile);
  Close(ArchiveFile);
  Assign(VoteFile, Config.DataPath + 'VOTES.DAT');
  {$I-} Reset(VoteFile); {$I+}
  if IOResult <> 0 then ReWrite(VoteFile);
  Close(VoteFile);
  ScheduleEvents;
  TempPath := Config.SystemPath + 'TEMP' + strI2S(NodeNumber) + '\';
  Randomize;
end;

begin
  TextAttr := 7;
  WriteLn;
  for ParamIdx := 1 to ParamCount do begin
    Param := strUpper(ParamStr(ParamIdx));
    if Pos('-B', Param) > 0 then
      BaudRate := strS2I(Copy(Param, 3, Length(Param)))
    else
    if Pos('-T', Param) > 0 then
      TimeOffset := strS2I(Copy(Param, 3, Length(Param)))
    else
    if Pos('-N', Param) > 0 then
      NodeNumber := strS2I(Copy(Param, 3, Length(Param)))
    else
    if Param = '-L' then
      LocalMode := True;
  end;
  InitSystem;
  if not LocalMode then begin
    Com := New(PFossil, Create);
    if not Com^.InitPort(Modem.ComPort, Modem.BaudRate) then begin
      WriteLn('Fossil driver not installed.');
      Dispose(Com, Done);
      Halt(1);
    end;
    Com^.SetFlowControl(Boolean(Modem.Unknown6), Boolean(Modem.Unknown7));
  end;
  ExitSave := ExitProc;
  ExitProc := @ExitHandle;
  SetEditorStatus('Node ' + strI2S(NodeNumber) + ' online');
  CurrentUser.ScreenLength := 23;
  CurrentUser.DateOrder := 1;
  CurrentUser.Security := 255;
  MessageGroup.Name := 'None';
  FileGroup.Name := MessageGroup.Name;
  if TimeOffset > 0 then SetTimeLeft(TimeOffset);
  if BaudRate = 0 then begin
    Unknown003A := True;
    WaitForCaller;
    Unknown003A := False;
  end;
  TextAttr := 7;
  ClrScr;
  UpdateStatusLine(0, '');
  User_Logon;
  if TimeOffset > 0 then TimeSaved := CurrentUser.TimeLeft;
  if TempUser.StartMenu <> '' then
    MenuName := TempUser.StartMenu
  else
    MenuName := Config.DefStartMenu;
  repeat
    ExecuteMenu(True, True, False);
  until False;
end.
