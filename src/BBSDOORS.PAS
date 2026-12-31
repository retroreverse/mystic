{ Door drop files and external program launch. }
unit BBSDOORS;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure ExecuteDoor(Format: Byte; Cmd: String);

implementation

uses MCommon, MStrings, Records;

{ Write the DORINFO drop file. }
procedure Write_DORINFO;
var
  tFile: Text;  { Archive data stream }
  A: Byte;
begin
  Assign(tFile, TempPath + 'DORINFO1.DEF');
  Rewrite(tFile);

  WriteLn(tFile, Config.BBSName);

  A := Pos(' ', Config.SysopName);
  if A > 0 then
    WriteLn(tFile, Copy(Config.SysopName, 1, A - 1))
  else
    WriteLn(tFile, Config.SysopName);

  if A > 0 then
    WriteLn(tFile, Copy(Config.SysopName, A + 1, 255))
  else
    WriteLn(tFile, '');

  if LocalMode then
    WriteLn(tFile, 'COM0')
  else
    WriteLn(tFile, 'COM', Modem.ComPort);
  WriteLn(tFile, BaudRate, ' BAUD,N,8,1');
  WriteLn(tFile, '0');

  A := Pos(' ', CurrentUser.Handle);
  if A > 0 then
    WriteLn(tFile, Copy(CurrentUser.Handle, 1, A - 1))
  else
    WriteLn(tFile, CurrentUser.Handle);

  if A > 0 then
    WriteLn(tFile, Copy(CurrentUser.Handle, A + 1, 255))
  else
    WriteLn(tFile, '');

  WriteLn(tFile, CurrentUser.City);
  WriteLn(tFile, Graphics);
  WriteLn(tFile, CurrentUser.Security);
  WriteLn(tFile, TimeLeft);
  WriteLn(tFile, '-1');

  Close(tFile);
end;

{ Write the CHAIN.TXT drop file. }
procedure Write_CHAINTXT;
var
  tFile: Text;  { Archive data stream }
begin
  Assign(tFile, TempPath + 'CHAIN.TXT');
  Rewrite(tFile);

  WriteLn(tFile, UserNumber);
  WriteLn(tFile, CurrentUser.Handle);
  WriteLn(tFile, CurrentUser.RealName);
  WriteLn(tFile, '');
  WriteLn(tFile, '');
  WriteLn(tFile, CurrentUser.Gender);
  WriteLn(tFile, '');
  WriteLn(tFile, DateDos2Str(CurrentUser.LastOn, 1));
  WriteLn(tFile, '80');
  WriteLn(tFile, CurrentUser.ScreenLength);
  WriteLn(tFile, CurrentUser.Security);
  WriteLn(tFile, '0');
  WriteLn(tFile, '0');
  WriteLn(tFile, Graphics);
  WriteLn(tFile, Ord(not LocalMode));
  WriteLn(tFile, TimeLeft * 60);
  WriteLn(tFile, Language.TextPath);
  WriteLn(tFile, Config.DataPath);
  WriteLn(tFile, 'SYSOP.', NodeNumber);
  WriteLn(tFile, 'SYSOP.', NodeNumber);
  if LocalMode then
    WriteLn(tFile, 'KB')
  else
    WriteLn(tFile, BaudRate);
  WriteLn(tFile, Modem.ComPort);
  WriteLn(tFile, Config.BBSName);
  WriteLn(tFile, Config.SysopName);
  WriteLn(tFile, TimerSeconds);
  WriteLn(tFile, '0');
  WriteLn(tFile, CurrentUser.ULk);
  WriteLn(tFile, CurrentUser.ULs);
  WriteLn(tFile, CurrentUser.DLk);
  WriteLn(tFile, CurrentUser.DLs);
  WriteLn(tFile, 'N81');

  Close(tFile);
end;

{ Write the DOOR.SYS drop file. }
procedure Write_DOORSYS;
var
  tFile: Text;  { Archive data stream }
begin
  Assign(tFile, TempPath + 'DOOR.SYS');
  Rewrite(tFile);

  if LocalMode then
    WriteLn(tFile, 'COM0:')
  else
    WriteLn(tFile, 'COM', Modem.ComPort, ':');
  WriteLn(tFile, BaudRate);
  WriteLn(tFile, '8');
  WriteLn(tFile, NodeNumber);
  WriteLn(tFile, BaudRate);
  WriteLn(tFile, 'Y');
  WriteLn(tFile, 'N');
  WriteLn(tFile, 'Y');
  WriteLn(tFile, 'Y');
  WriteLn(tFile, CurrentUser.RealName);
  WriteLn(tFile, CurrentUser.City);
  WriteLn(tFile, CurrentUser.HomePhone);
  WriteLn(tFile, CurrentUser.DataPhone);
  WriteLn(tFile, CurrentUser.Password);
  WriteLn(tFile, CurrentUser.Security);
  WriteLn(tFile, CurrentUser.Calls);
  WriteLn(tFile, DateDos2Str(CurrentUser.LastOn, 1));
  WriteLn(tFile, TimeLeft * 60);
  WriteLn(tFile, TimeLeft);
  if Graphics = 1 then
    WriteLn(tFile, 'GR')
  else
    WriteLn(tFile, 'NG');
  WriteLn(tFile, '23');
  WriteLn(tFile, 'N');
  WriteLn(tFile, '');
  WriteLn(tFile, '');
  WriteLn(tFile, '');
  WriteLn(tFile, UserNumber);
  WriteLn(tFile, '');
  WriteLn(tFile, CurrentUser.ULs);
  WriteLn(tFile, CurrentUser.DLs);
  WriteLn(tFile, CurrentUser.DLk);
  WriteLn(tFile, Security.DownloadKB);
  WriteLn(tFile, CurrentUser.Birthday);
  WriteLn(tFile, Config.DataPath);
  WriteLn(tFile, Config.MsgsPath);
  WriteLn(tFile, Config.SysopName);
  WriteLn(tFile, CurrentUser.Handle);
  WriteLn(tFile, TimeDos2Str(NextEvent.ExecTime, False));
  WriteLn(tFile, 'Y');
  WriteLn(tFile, 'N');
  WriteLn(tFile, 'Y');
  WriteLn(tFile, '3');
  WriteLn(tFile, '0');
  WriteLn(tFile, '00/00/00');
  WriteLn(tFile, TimeDos2Str(CurrentUser.LastOn, False));
  WriteLn(tFile, TimeDos2Str(CurrentUser.LastOn, False));
  WriteLn(tFile, '32768');
  WriteLn(tFile, CurrentUser.DLsToday);
  WriteLn(tFile, CurrentUser.ULk);
  WriteLn(tFile, CurrentUser.DLk);
  WriteLn(tFile, '');
  WriteLn(tFile, '0');
  WriteLn(tFile, CurrentUser.Posts);

  Close(tFile);
end;

{ Prepare the caller's session and run a door. }
procedure ExecuteDoor(Format: Byte; Cmd: String);
{ Format: 1 = DORINFO1.DEF, 2 = DOOR.SYS, 3 = CHAIN.TXT }
var
  A: Byte;
  Temp: String;
begin
  case Format of
    1: Write_DORINFO;
    2: Write_DOORSYS;
    3: Write_CHAINTXT;
  end;

  Temp := '';

  for A := 1 to Length(Cmd) do
    if Cmd[A] = '%' then begin
      Inc(A);
      if Cmd[A] = '1' then Temp := Temp + strI2S(Modem.ComPort) else
      if Cmd[A] = '2' then Temp := Temp + strI2S(BaudRate) else
      if Cmd[A] = '3' then Temp := Temp + strI2S(NodeNumber);
    end else
      Temp := Temp + Cmd[A];

  SetEditorStatus('Executed Door: ' + Temp);

  if ShellDOS(Temp) = 0 then ;
end;

end.
