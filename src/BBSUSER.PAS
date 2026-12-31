{ Account creation and caller logon. }
unit BBSUSER;

{ Logon, new-user application and the user-record field editors (overlay 18). }
{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

type
  String30 = String[30];


function SearchUser(var Str: String30; RealName: Boolean): Boolean;
function FindUser(Str: String30; SetNum: Boolean): Boolean;
function GetMatrixUser: Boolean;
procedure GetGraphics;
procedure GetDateFormat(Edit: Boolean);
procedure GetAddress(Edit: Boolean);
procedure GetCityState(Edit: Boolean);
procedure GetZipCode(Edit: Boolean);
procedure GetHomePhone(Edit: Boolean);
procedure GetDataPhone(Edit: Boolean);
procedure GetBirthDate(Edit: Boolean);
procedure GetGender(Edit: Boolean);
procedure GetScreenLength(Edit: Boolean);
procedure GetPassword(Edit: Boolean);
procedure GetRealName(Edit: Boolean);
procedure GetAlias(Edit: Boolean);
procedure GetLanguage;
procedure GetEditor(Edit: Boolean);
procedure GetFileList(Edit: Boolean);
procedure User_Logon;
procedure User_Logon2;
procedure CreateNewUser;

implementation

uses MStrings, MCommon, Records, BBSGen, BBSMsg, BBSFile, BBSMenu, MPLExec;

{ Search the user file for a partial handle match and offer each hit. }
{$I-}
{ Look up a caller in the user file. }
function SearchUser(var Str: String30; RealName: Boolean): Boolean;
var
  Found, First: Boolean;  { Match located, Range boundary }
begin
  Str := strUpper(Str);
  if Str = 'SYSOP' then Str := strUpper(Config.SysopName);
  Found := False;
  First := True;
  Reset(UserFile);
  repeat
    Read(UserFile, TempUser);
    if not (ufDeleted in TempUser.Status) and (Pos(Str, strUpper(TempUser.Handle)) > 0) then begin
      if First then begin
        WriteLine('');
        First := False;
      end;
      PromptInfo[1] := TempUser.Handle;
      if ReadYesNo(GetPrompt(155), True) then begin
        if RealName then Str := TempUser.RealName else Str := TempUser.Handle;
        Found := True;
        Break;
      end;
    end;
  until Eof(UserFile);
  Close(UserFile);
  if not Found then WriteMCI(GetPrompt(156));
  SearchUser := Found;
end;

{ Find a user by real name or handle; optionally make it the current record. }
{ Look up a caller in the user file. }
function FindUser(Str: String30; SetNum: Boolean): Boolean;
begin
  FindUser := False;
  if Str = '' then Exit;
  Str := strUpper(Str);
  Reset(UserFile);
  while not Eof(UserFile) do begin
    Read(UserFile, TempUser);
    if ((strUpper(TempUser.RealName) = Str) or (strUpper(TempUser.Handle) = Str)) and
       not (ufDeleted in TempUser.Status) then begin
      if SetNum then UserNumber := FilePos(UserFile);
      FindUser := True;
      Break;
    end;
  end;
  Close(UserFile);
end;
{$I+}

{ Matrix login: ask for a handle and password when nobody is logged on. }
{ Identify the caller at the login matrix. }
function GetMatrixUser: Boolean;
var
  SaveNum: LongInt;  { Saved UserNumber }
begin
  GetMatrixUser := False;
  if UserNumber <> -1 then begin
    GetMatrixUser := True;
    Exit;
  end;
  WritePrompt(GetPrompt(273));
  CurrentUser.Handle := ReadInput(30, 30, 18, '');
  if not FindUser(CurrentUser.Handle, True) then Exit;
  SaveNum := UserNumber;
  UserNumber := -1;
  if not AskPassword(GetPrompt(274), 2, TempUser.Password) then Exit;
  CurrentUser := TempUser;
  GetMatrixUser := True;
end;

{ Probe the terminal for ANSI support. }
procedure DetectANSI;
var
  A, Wait: Byte;  { Response timeout counter }
begin
  WritePrompt(GetPrompt(258));
  if LocalMode then
    Graphics := 1
  else begin
    if Modem.Unknown5 <> 0 then Wait := 12 else Wait := 6;
    Com^.PurgeInput;
    Prompt(#27'[6n');
    for A := 1 to Wait do begin
      WaitMS(500);
      while Com^.CharReady do
        if Com^.ReadChar in [#27, '0'..'9', ';', 'R', '['] then begin
          Graphics := 1;
          Break;
        end;
    end;
    Com^.PurgeInput;
  end;
  WriteMCI(GetPrompt(259));
end;

{ Prompt for the graphics field. }
procedure GetGraphics;
begin
  WritePrompt(GetPrompt(154));
  Graphics := strS2I(ReadChoice('01', True));
end;

{ Prompt for the editor field. }
procedure GetEditor(Edit: Boolean);
begin
  if Edit then
    WritePrompt(GetPrompt(373))
  else
    WritePrompt(GetPrompt(303));
  CurrentUser.EditType := strS2I(ReadChoice('012', True));
end;

{ Check input against the prohibited names list. }
function CheckTrashcan(S: String): Boolean;
var
  TF: Text;  { Stream for Config.DataPath }
  Str: String[30];
begin
  CheckTrashcan := False;
  S := strUpper(S);
  Assign(TF, Config.DataPath + 'TRASHCAN.DAT');
  {$I-} Reset(TF); {$I+}
  if IOResult <> 0 then Exit;
  while not Eof(TF) do begin
    ReadLn(TF, Str);
    if strUpper(Str) = S then begin
      CheckTrashcan := True;
      WriteMCI(GetPrompt(309));
      Break;
    end;
  end;
  Close(TF);
end;

{ Prompt for the real name field. }
procedure GetRealName(Edit: Boolean);
var
  Str: String[30];
begin
  repeat
    WritePrompt(GetPrompt(6));
    Str := strStripB(ReadInput(30, 30, 18, ''), ' ');
    if Pos(' ', Str) = 0 then begin
      WriteMCI(GetPrompt(7));
      Str := '';
    end else
    if CheckTrashcan(Str) then
      Str := ''
    else
    if FindUser(Str, False) then begin
      if Edit and (Str = CurrentUser.RealName) then Break;
      WriteMCI(GetPrompt(8));
      Str := '';
    end;
  until Str <> '';
  CurrentUser.RealName := Str;
end;

{ Prompt for the alias field. }
procedure GetAlias(Edit: Boolean);
var
  Str: String[30];
begin
  repeat
    WritePrompt(GetPrompt(9));
    Str := strStripB(ReadInput(30, 30, 18, ''), ' ');
    if CheckTrashcan(Str) then
      Str := ''
    else
    if FindUser(Str, False) then begin
      if Edit and (Str = CurrentUser.Handle) then Break;
      WriteMCI(GetPrompt(8));
      Str := '';
    end;
  until Str <> '';
  CurrentUser.Handle := Str;
end;

{ Prompt for the address field. }
procedure GetAddress(Edit: Boolean);
var
  Str: String[30];
begin
  if Edit then Str := CurrentUser.Address else Str := '';
  repeat
    if Edit then
      WritePrompt(GetPrompt(364))
    else
      WritePrompt(GetPrompt(10));
    Str := ReadInput(30, 30, 18, Str);
  until Str <> '';
  CurrentUser.Address := Str;
end;

{ Prompt for the city state field. }
procedure GetCityState(Edit: Boolean);
var
  Str: String[25];
begin
  if Edit then Str := CurrentUser.City else Str := '';
  repeat
    if Edit then
      WritePrompt(GetPrompt(365))
    else
      WritePrompt(GetPrompt(11));
    Str := ReadInput(25, 25, 18, Str);
  until Str <> '';
  CurrentUser.City := Str;
end;

{ Prompt for the zip code field. }
procedure GetZipCode(Edit: Boolean);
var
  Str: String[9];
begin
  if Edit then Str := CurrentUser.ZipCode else Str := '';
  repeat
    if Edit then
      WritePrompt(GetPrompt(366))
    else
      WritePrompt(GetPrompt(12));
    Str := ReadInput(9, 9, 12, Str);
  until Str <> '';
  CurrentUser.ZipCode := Str;
end;

{ Prompt for the home phone field. }
procedure GetHomePhone(Edit: Boolean);
var
  Str: String[15];
begin
  if Edit then Str := CurrentUser.HomePhone else Str := '';
  repeat
    if Edit then
      WritePrompt(GetPrompt(367))
    else
      WritePrompt(GetPrompt(13));
    if Config.UseUSAPhone then
      Str := ReadInput(12, 12, 14, Str)
    else
      Str := ReadInput(15, 15, 12, Str);
  until (Length(Str) = 12) or (not Config.UseUSAPhone and (Str <> ''));
  CurrentUser.HomePhone := Str;
end;

{ Prompt for the data phone field. }
procedure GetDataPhone(Edit: Boolean);
var
  Str: String[15];
begin
  if Edit then Str := CurrentUser.DataPhone else Str := '';
  repeat
    if Edit then
      WritePrompt(GetPrompt(368))
    else
      WritePrompt(GetPrompt(14));
    if Config.UseUSAPhone then
      Str := ReadInput(12, 12, 14, Str)
    else
      Str := ReadInput(15, 15, 12, Str);
  until (Length(Str) = 12) or (not Config.UseUSAPhone and (Str <> ''));
  CurrentUser.DataPhone := Str;
end;

{ Prompt for the birth date field. }
procedure GetBirthDate(Edit: Boolean);
var
  Str: String[8];
begin
  if Edit then Str := DateJulian2Str(CurrentUser.Birthday, 0) else Str := '';
  repeat
    if Edit then
      WritePrompt(GetPrompt(369))
    else
      WritePrompt(GetPrompt(15));
    Str := ReadInput(8, 8, 15, '');
  until Length(Str) = 8;
  CurrentUser.Birthday := DateStr2Julian(Str);
end;

{ Prompt for the gender field. }
procedure GetGender(Edit: Boolean);
begin
  if Edit then
    WritePrompt(GetPrompt(370))
  else
    WritePrompt(GetPrompt(16));
  CurrentUser.Gender := ReadChoice('MF', True);
end;

{ Prompt for the date format field. }
procedure GetDateFormat(Edit: Boolean);
begin
  if Edit then
    WritePrompt(GetPrompt(371))
  else
    WritePrompt(GetPrompt(152));
  CurrentUser.DateOrder := strS2I(ReadChoice('123', True));
end;

{ Prompt for the file list field. }
procedure GetFileList(Edit: Boolean);
begin
  if Edit then
    WritePrompt(GetPrompt(374))
  else
    WritePrompt(GetPrompt(320));
  CurrentUser.FileList := strS2I(ReadChoice('01', True));
end;

{ Prompt for the screen length field. }
procedure GetScreenLength(Edit: Boolean);
var
  A: Byte;
begin
  if Edit then
    WritePrompt(GetPrompt(372))
  else
    WritePrompt(GetPrompt(153));
  A := strS2I(ReadInput(2, 2, 12, '23'));
  if (A < 1) or (A > 255) then A := 23;
  CurrentUser.ScreenLength := A;
end;

{ Prompt for the password field. }
procedure GetPassword(Edit: Boolean);
var
  Str1, Str2: String[15];
begin
  if Edit then begin
    WritePrompt(GetPrompt(151));
    Str1 := ReadInput(15, 15, 16, '');
    if Str1 <> CurrentUser.Password then begin
      WriteMCI(GetPrompt(20));
      Exit;
    end;
  end;
  repeat
    repeat
      WritePrompt(GetPrompt(17));
      Str1 := ReadInput(15, 15, 16, '');
      if Length(Str1) < 4 then WriteMCI(GetPrompt(18));
    until Length(Str1) >= 4;
    WritePrompt(GetPrompt(19));
    Str2 := ReadInput(15, 15, 16, '');
    if Str1 <> Str2 then WriteMCI(GetPrompt(20));
  until (Str1 = Str2) or Edit;
  if Str1 = Str2 then CurrentUser.Password := Str1;
end;

{ List the languages usable in the current graphics mode and pick one. }
{ Prompt for the language field. }
procedure GetLanguage;
var
  Old: LanguageRec;  { Saved Language }
  Total, Choice: Byte;  { Running total, Menu selection }
begin
  Total := 0;
  Old := Language;
  WriteMCI(GetPrompt(182));
  Reset(LanguageFile);
  repeat
    Read(LanguageFile, Language);
    if (not Language.AllowASCII and (Graphics = 0)) or
       (not Language.AllowANSI and (Graphics = 1)) then Continue;
    Inc(Total);
    PromptInfo[1] := strI2S(Total);
    PromptInfo[2] := Language.Desc;
    WriteMCI(GetPrompt(183));
  until Eof(LanguageFile);
  WritePrompt(GetPrompt(184));
  Choice := strS2I(ReadInput(2, 2, 12, ''));
  if (Choice < 1) or (Choice > Total) then Choice := 1;
  Total := 0;
  Reset(LanguageFile);
  repeat
    Read(LanguageFile, Language);
    if (not Language.AllowASCII and (Graphics = 0)) or
       (not Language.AllowANSI and (Graphics = 1)) then Continue;
    Inc(Total);
  until Total = Choice;
  if not LoadLanguage(Language.FileName) then begin
    WriteMCI(GetPrompt(185));
    Language := Old;
  end else
    CurrentUser.Language := Language.FileName;
end;

{ New user application. }
{ Set up a new caller account. }
procedure CreateNewUser;
var
  Ch: Char;  { Input character }
begin
  if not Config.AllowNewUsers then begin
    ShowScreen('NONEWUSR');
    Halt;
  end;
  if Config.NewUserPassword <> '' then
    if not AskPassword(GetPrompt(5), 0, Config.NewUserPassword) then Halt;
  SetEditorStatus('NEW USER');
  ShowScreen('NEWUSER1');
  if Config.AskLanguage then
    GetLanguage
  else
    CurrentUser.Language := Config.DefLanguage;
  if Config.AskAlias then GetAlias(False);
  if Config.AskRealName then GetRealName(False);
  if Config.AskStreet then GetAddress(False);
  if Config.AskCityState then GetCityState(False);
  if Config.AskZipCode then GetZipCode(False);
  if Config.AskHomePhone then GetHomePhone(False);
  if Config.AskDataPhone then GetDataPhone(False);
  if Config.AskGender then GetGender(False);
  if Config.UserDateType = 4 then
    GetDateFormat(False)
  else
    CurrentUser.DateOrder := Config.UserDateType;
  if Config.AskBirthdate then GetBirthDate(False);
  if Config.UserEditorType = 2 then
    GetEditor(False)
  else
    CurrentUser.EditType := Config.UserEditorType;
  if Config.UserFileList = 2 then
    GetFileList(False)
  else
    CurrentUser.FileList := Config.UserFileList;
  GetScreenLength(False);
  GetPassword(False);
  Upgrade_User_Level(True, CurrentUser, Config.NewUserSecurity);
  CurrentUser.FirstOn := CurDateDos;
  CurrentUser.Archive := Config.QWKArchive;
  CurrentUser.LastFGroup := 0;
  CurrentUser.LastFBase := 0;
  CurrentUser.LastMBase := 0;
  CurrentUser.LastMGroup := 0;
  CurrentUser.Status := [];
  if CurrentUser.RealName = '' then CurrentUser.RealName := CurrentUser.Handle;
  if CurrentUser.Handle = '' then CurrentUser.Handle := CurrentUser.RealName;
  MenuName := 'NEWINFO';
  ExecuteMenu(False, False, False);
  WriteMCI(GetPrompt(21));
  Reset(UserFile);
  UserNumber := FileSize(UserFile) + 1;
  Seek(UserFile, UserNumber - 1);
  Write(UserFile, CurrentUser);
  Close(UserFile);
  SetEditorStatus('Created Account: ' + CurrentUser.Handle);
  if Config.NewUserFeedback then begin
    ShowScreen('FEEDBACK');
    if ExecuteCommand('MW', '/FSYSOP') then ;
  end;
  if FileExist(Config.ScriptPath + 'NEWUSER.MPE') then ExecuteMPL('NEWUSER');
end;

{ Record the caller, show the logon screens and any mandatory votes. }
{ Display the sign-on screens. }
procedure LogonScreens;
var
  A: Byte;
  Ch: Char;  { Input character }
begin
  if not LocalMode then begin
    Reset(LastCallerFile);
    if FileSize(LastCallerFile) >= 10 then
      RecordDelete(LastCallerFile, 1, SizeOf(LastCallerRec));
    LastCaller.Handle := CurrentUser.Handle;
    LastCaller.City := CurrentUser.City;
    LastCaller.Node := NodeNumber;
    LastCaller.DateTime := CurDateDos;
    LastCaller.CallNum := Config.TotalCalls;
    LastCaller.Address := CurrentUser.Address;
    if LocalMode then
      LastCaller.Baud := 'LOCAL'
    else
    if Modem.Unknown5 <> 0 then
      LastCaller.Baud := 'TELNET'
    else
      LastCaller.Baud := strI2S(BaudRate);
    Seek(LastCallerFile, FileSize(LastCallerFile));
    Write(LastCallerFile, LastCaller);
    Close(LastCallerFile);
  end;
  if CheckACS(Config.InvisibleACS) then
    Unknown0007 := ReadYesNo(GetPrompt(308), False);
  for A := 1 to 9 do
    ShowScreen('LOGON' + strI2S(A));
  ShowScreen('SL' + strI2S(CurrentUser.Security));
  for Ch := 'A' to 'Z' do
    if Ch in CurrentUser.Flags then
      ShowScreen('FLAG' + Ch);
  if DateDos2Str(CurDateDos, 0) = DateJulian2Str(CurrentUser.Birthday, 0) then
    ShowScreen('BIRTHDAY');
  Reset(VoteFile);
  while not Eof(VoteFile) do begin
    Read(VoteFile, Vote);
    if CheckACS(Vote.ACS) and CheckACS(Vote.ForceACS) and
       (CurrentUser.Vote[FilePos(VoteFile)] = 0) then begin
      A := FilePos(VoteFile);
      Close(VoteFile);
      Voting_Booth(True, A);
      Reset(VoteFile);
      Seek(VoteFile, A);
    end;
  end;
  Close(VoteFile);
end;

{ Per-call statistics, limits and the user's last message/file areas. }
{ Start the caller session. }
procedure User_Logon2;
var
  Temp1, Temp2: String;
  Temp3: String[79];
begin
  SetNodeAction(GetPrompt(345));
  Reset(SecurityFile);
  Seek(SecurityFile, CurrentUser.Security - 1);
  Read(SecurityFile, Security);
  Close(SecurityFile);
  if DateDos2Str(CurrentUser.LastOn, 1) <> DateDos2Str(CurDateDos, 1) then begin
    CurrentUser.CallsToday := 0;
    CurrentUser.DLsToday := 0;
    CurrentUser.DLkToday := 0;
    CurrentUser.TimeLeft := Security.TimeLimit;
  end;
  if not LocalMode then begin
    Reset(ConfigFile);
    Read(ConfigFile, Config);
    Inc(Config.TotalCalls);
    Reset(ConfigFile);
    Write(ConfigFile, Config);
    Close(ConfigFile);
  end;
  Inc(CurrentUser.Calls);
  Inc(CurrentUser.CallsToday);
  if ufLockedOut in CurrentUser.Status then begin
    WritePrompt(GetPrompt(129));
    SetEditorStatus('User has been locked out');
    Halt;
  end;
  if (CurrentUser.CallsToday >= Security.CallsPerDay) and (Security.CallsPerDay > 0) then begin
    WriteMCI(GetPrompt(157));
    Halt;
  end;
  if CurrentUser.LastMBase > 0 then MessageGroupChange(CurrentUser.LastMBase, False);
  if CurrentUser.LastMGroup > 0 then
    ChangeArea(strI2S(CurrentUser.LastMGroup - 1))
  else
    ChangeArea('+');
  if CurrentUser.LastFBase > 0 then FileGroupChange(CurrentUser.LastFBase, False);
  if CurrentUser.LastFGroup > 0 then
    ChangeFileArea(strI2S(CurrentUser.LastFGroup))
  else
    ChangeFileArea('+');
  if (TimeOffset = 0) or (TimeOffset > CurrentUser.TimeLeft) then
    SetTimeLeft(CurrentUser.TimeLeft);
  UpdateStatusLine(StatusPointer, '');
end;

{ Main logon sequence. }
{ Start the caller session. }
procedure User_Logon;
var
  SaveNum: Integer;  { Saved UserNumber }
begin
  SetNodeAction(GetPrompt(345));
  Graphics := 0;
  SetEditorStatus('Connection at ' + strI2S(BaudRate) + ' baud');
  if Config.SystemPassword <> '' then
    if not AskPassword(GetPrompt(4), 0, Config.SystemPassword) then begin
      ShowScreen('CLOSED');
      SetEditorStatus('Failed system password');
      Halt;
    end;
  WriteMCI('|CLMystic BBS v1.05/DOS - Node |ND (|BD Baud).');
  WriteMCI('Copyright (C) 1997-99 By James Coyle.  All Rights Reserved.');
  if Config.LoginTerminalMode = 0 then
    GetGraphics
  else begin
    DetectANSI;
    if (Graphics = 0) and (Config.LoginTerminalMode = 2) then GetGraphics;
  end;
  if not Language.AllowASCII and (Graphics = 0) then begin
    WriteMCI(GetPrompt(321));
    SetEditorStatus('ASCII login disabled');
    Halt;
  end else
  if not Language.AllowANSI and (Graphics = 1) then begin
    WriteMCI(GetPrompt(322));
    SetEditorStatus('ANSI login disabled');
    Halt;
  end;
  if Config.UseMatrix then
    repeat
      MenuName := Config.MatrixMenu;
      ExecuteMenu(False, False, False);
    until Unknown0006;
  ShowScreen('PRELOGON');
  repeat
    WritePrompt(GetPrompt(0));
    CurrentUser.Handle := strStripB(ReadInput(30, 30, 18, ''), ' ');
    if not FindUser(CurrentUser.Handle, True) then begin
      ShowScreen('NEWUSER');
      if ReadYesNo(GetPrompt(1), False) then begin
        CreateNewUser;
        User_Logon2;
        LogonScreens;
        Exit;
      end;
    end else
      Break;
  until False;
  SaveNum := UserNumber;
  UserNumber := -1;
  UpdateStatusLine(0, 'Password = ' + TempUser.Password);
  if not AskPassword(GetPrompt(2), 0, TempUser.Password) then Halt;
  UserNumber := SaveNum;
  CurrentUser := TempUser;
  SetEditorStatus('User: ' + CurrentUser.Handle + ' logged in');
  if not LoadLanguage(CurrentUser.Language) then begin
    WriteMCI(GetPrompt(186));
    if LoadLanguage(Config.DefLanguage) then CurrentUser.Language := Config.DefLanguage;
  end;
  User_Logon2;
  LogonScreens;
end;

end.
