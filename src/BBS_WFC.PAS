{ Modem control and the waiting-for-call screen. }
unit BBS_WFC;

{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

procedure WaitForCaller;
procedure HangUp;
procedure ModemOffHook;

implementation

uses Crt, MStrings, MCommon, Records, Fossil, CfgArc, CfgEvent, CfgFile, CfgGroup,
  CfgSec, CfgMsg, CfgProt, CfgSys, CfgUser, CfgVote, CfgMenu;

type
  String80 = String[80];

{ Paint node activity on the console. }
procedure DrawNodes;
var
  Count: Byte;  { Number of entries }
  Chat: ChatRec;  { Chat session data }
  Active: Boolean;  { Enabled flag }
  EventStr: String[10];  { Result of strI2S }
begin
  if NextEvent.Active then
    EventStr := strI2S(MinutesUntil(NextEvent.ExecTime)) + 'm'
  else
    EventStr := 'None';

  if not WFCBlanked then begin
    WriteXY(70, 19, EventStr, $1F);
    WriteXY(5, 24, TimeDos2Str(CurDateDos, True), 14);

    for Count := 0 to 7 do begin
      Active := False;
      Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(Count + WFCTopNode) + '.DAT');
      {$I-} Reset(ChatNodeFile); {$I+}
      if IOResult = 0 then begin
        Read(ChatNodeFile, Chat);
        Close(ChatNodeFile);
        Active := Chat.Active;
      end;
      if Active then
        WriteXY(5, Count + 4, strPadL(strI2S(Count + WFCTopNode), 3, '0') + ' ' +
          strPadR(Chat.Name, 25, ' ') + ' ' + Chat.Baud, $1F)
      else
        WriteXY(5, Count + 4, strPadL(strI2S(Count + WFCTopNode), 3, '0') +
          ' -                         -     ', $17);
    end;
  end;
end;

procedure SendModem(S: String); forward;

{ Disconnect the modem. }
procedure HangUp;
var
  Count: Byte;  { Number of entries }
begin
  if LocalMode or not Com^.Carrier then Exit;
  WriteLn('Hanging up modem...');
  Com^.PurgeInput;
  Com^.SetDTR(False);
  WaitMS(500);
  Count := 0;
  while Com^.Carrier do begin
    Inc(Count);
    SendModem(Modem.HangupStr);
    WaitMS(1000);
    if Count = 5 then Break;
  end;
  Com^.SetDTR(True);
end;

{ Send a command string to the modem. }
procedure SendModem(S: String);
var
  Count: Byte;  { Number of entries }
begin
  for Count := 1 to Length(S) do
    case S[Count] of
      '~': WaitMS(500);
      '|': Com^.SendChar(#13);
    else
      Com^.SendChar(S[Count]);
    end;
end;

{ Refresh waiting-for-call status. }
procedure WFCStatus(S: String80);
begin
  WriteXY(1, 13, strPadC(' ' + S + ' ', 80, #176), 8);
end;

{ Send the modem initialization sequence. }
procedure InitModem;
var
  Count: Byte;  { Number of entries }
  Str: String;
begin
  for Count := 1 to 5 do begin
    WFCStatus('Initializing Modem - Attempt #' + strI2S(Count));
    Str := '';
    SendModem(Modem.InitStr);
    WaitMS(2000);
    while Com^.CharReady do
      Str := Str + Com^.ReadChar;
    WriteLn(Str);
    if Pos(Modem.OkStr, Str) > 0 then Exit;
  end;
  WFCStatus('Unable to init modem');
  SetEditorStatus('Failed Modem Init');
  WaitMS(1000);
  Halt(1);
end;

{ Take the modem off hook. }
procedure ModemOffHook;
var
  Count: Byte;  { Number of entries }
  Str: String;
begin
  for Count := 1 to 5 do begin
    Str := '';
    SendModem(Modem.OffhookStr);
    WaitMS(2000);
    while Com^.CharReady do
      Str := Str + Com^.ReadChar;
    WriteLn(Str);
    if Pos(Modem.OkStr, Str) > 0 then Break;
  end;
end;

{ Draw the waiting-for-call display. }
procedure DrawWFC;
var
  SavedLocal: Boolean;  { Saved LocalMode }
begin
  if WFCBlanked then Exit;
  Window(1, 1, 80, 25);
  SavedLocal := LocalMode;
  LocalMode := True;
  ShowScreen(Config.DataPath + 'WFCSCRN.DAT');
  LocalMode := SavedLocal;
  TextAttr := $13;
  WriteXY(50, 1, strPadL(Config.BBSName, 30, ' '), $71);
  WriteXY(69, 24, DateDos2Str(CurDateDos, 1), 14);
  WriteXY(14, 1, '1.05', $71);
  WriteXY(70, 16, strI2S(NodeNumber), $1F);
  case OSType of
    0: WriteXY(70, 17, 'DOS', $1F);
    1: WriteXY(70, 17, 'OS/2', $1F);
    2: WriteXY(70, 17, 'Windows', $1F);
    3: WriteXY(70, 17, 'DesqView', $1F);
  end;
  if EMSOverlay then
    WriteXY(70, 18, 'EMS', $1F)
  else
    WriteXY(70, 18, 'Disk', $1F);
  DrawNodes;
  Window(50, 4, 76, 11);
  if not LocalMode then begin
    InitModem;
    WFCStatus('Waiting for a caller');
    while KeyPressed do
      if ReadKey = #0 then ;
  end else
    WFCStatus('Local Mode');
end;

{ Service the console while waiting for a call. }
procedure WaitForCaller;
var
  Count: Byte;  { Number of entries }
  Str: String;
  SavedLocal: Boolean;  { Saved LocalMode }
  Ch: Char;  { Input character }
  LastMin: Integer;  { Result of TimerMinutes }
  IdleStart: Integer;  { Result of LastMin }
  CurMin: Integer;  { Result of TimerMinutes }
begin
  Str := '';
  WFCTopNode := 1;
  DrawWFC;
  LastMin := TimerMinutes;
  IdleStart := LastMin;
  if not LocalMode then Com^.PurgeInput;
  if not LocalMode and Com^.Carrier then begin
    WFCStatus('Carrier detected; Hanging up modem');
    HangUp;
  end;
  if not LocalMode then Com^.PurgeInput;

  repeat
    CurMin := TimerMinutes;
    if LastMin <> CurMin then begin
      DrawNodes;
      LastMin := CurMin;
    end;
    GiveTimeSlice;
    if (Config.ScreenSaver > 0) and (CurMin - IdleStart >= Config.ScreenSaver) then begin
      WFCBlanked := True;
      Window(1, 1, 80, 25);
      TextAttr := 7;
      ClrScr;
    end;

    if KeyPressed then begin
      Ch := UpCase(ReadKey);
      if WFCBlanked then begin
        WFCBlanked := False;
        IdleStart := TimerMinutes;
        DrawWFC;
      end else
      if Ch = #0 then begin
        case ReadKey of
          #72, #73: begin
                      Dec(WFCTopNode, 8);
                      if WFCTopNode < 1 then WFCTopNode := 1;
                    end;
          #80, #81: begin
                      Inc(WFCTopNode, 8);
                      if WFCTopNode > 247 then WFCTopNode := 248;
                    end;
        end;
        DrawNodes;
      end else
      if (Ch = 'X') and not LocalMode then begin
        WFCStatus('Answering phone');
        SendModem(Modem.AnswerStr);
        Str := '';
      end else
      if Ch in [' ', '#', 'A', 'D'..'G', 'L'..'M', 'P'..'Q', 'S', 'U'..'V'] then begin
        TextAttr := 7;
        SavedLocal := LocalMode;
        LocalMode := True;
        UpdateStatusLine(0, '');
        case Ch of
          'A': Configuration_ArchiveEditor;
          'D': if ShellDOS('') = 0 then ;
          'E': Configuration_EventEditor;
          'F': Configuration_FileBaseEditor;
          'G': Configuration_GroupEditor;
          'L': Configuration_SecurityEditor;
          'M': Configuration_MessageBaseEditor;
          'P': Configuration_ProtocolEditor;
          'Q': Halt(255);
          'S': Configuration_MainMenu;
          'U': Configuration_UserEditor(False, False);
          'V': Vote_Editor;
          '#': Menu_Editor;
          ' ': begin
                 if not SavedLocal then begin
                   WFCStatus('Taking modem offhook');
                   ModemOffHook;
                 end;
                 Exit;
               end;
        end;
        LocalMode := SavedLocal;
        DrawWFC;
        IdleStart := TimerMinutes;
      end;
    end;

    while not LocalMode and Com^.CharReady do begin
      Ch := Com^.ReadChar;
      Write(Ch);
      Str := Str + Ch;
    end;

    if Pos('NO CARRIER', Str) > 0 then begin
      Str := '';
      DrawWFC;
    end;

    if Pos(Modem.RingStr, Str) > 0 then begin
      WFCStatus('Incomming caller; Answering phone');
      SendModem(Modem.AnswerStr);
      Str := '';
    end;

    for Count := 18 downto 1 do
      if Pos(Modem.Connect[Count].Result, Str) > 0 then begin
        BaudRate := Modem.Connect[Count].Baud;
        LocalMode := False;
        Com^.PurgeInput;
        WaitMS(1000);
        Exit;
      end;
  until False;
end;

end.
