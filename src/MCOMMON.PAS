{ Shared session services, prompts and terminal I/O. }
unit MCommon;

{ Shared BBS state and resident support routines. }
{$F+,G+,S-}

interface

uses Records, Fossil;

type
  LanguageName = String[8];
  DirectoryPath = String[80];
  AnsiSequence = String[20];
  PasswordText = String[20];
  PromptCode = String[2];

function FileExist(const Name: String): Boolean;

procedure RecordInsert(var F; Index: LongInt; RecordSize: Word);
procedure RecordDelete(var F; Index: LongInt; RecordSize: Word);
procedure SetEditorStatus(S: String);
procedure Prompt(S: String);
procedure WriteLine(S: String);
procedure WritePrompt(S: String);
function WritePromptCode(Code: PromptCode): Boolean;
function OnOff(Value: Boolean): String;
procedure WriteMCI(S: String);
function YesNo(Value: Boolean): String;
function BBSReadKey: Char;
function ReadChoice(S: String; Echo: Boolean): Char;
function ReadInput(Field, MaxLen, Mode: Byte; S: String): String;
function EditInput(X, Y, MaxLen, Width, Mode: Byte; S: String): String;

procedure ScheduleEvents;
procedure PutChar(Value: Char);
procedure WriteColorPrompt(S: String);

function EditColor(Attr: Byte): Byte;
function LoadLanguage(Name: LanguageName): Boolean;
procedure WriteColor(Attr: Byte);
function DirSlash(S: String): String;

function GetPrompt(Number: Word): String;
function MorePrompt: Char;
procedure Backspace(Count: Byte; Erase: Boolean);
procedure ClearScreen;
function ReadYesNo(S: String; Initial: Boolean): Boolean;
procedure WrapLine(var Current, Next);

procedure UpdateStatusLine(Mode: Byte; S: String);
procedure AnsiGotoXY(X, Y: Byte);
procedure ShowScreen(Name: String);
procedure ProcessSysopCommand(Ch: Char);
function CurDateDos: LongInt;
function TimerSeconds: LongInt;

{ M2: waiting-for-caller, modem and timer support. }
const
  { DS:0002-0192 initialized MCommon state in exact DGROUP order. }
  EMSOverlay: Boolean = False;
  Unknown0003: Boolean = False;
  Unknown0004: Boolean = False;
  Unknown0005: Boolean = False;
  Unknown0006: Boolean = False;
  Unknown0007: Boolean = False;
  Unknown0008: Boolean = False;
  Unknown0009: Boolean = False;
  DateTypeStr: array[1..4] of String[8] = ('MM/DD/YY', 'DD/MM/YY', 'YY/DD/MM', 'Ask');
  MenuStackPos: Byte = 0;
  TimeOffset: Word = 0;
  TimeSaved: Word = 0;
  PadNextPrompt: Boolean = False;
  PromptPadWidth: Byte = 0;
  PromptPadMode: Byte = 0;
  TimeLimitActive: Boolean = False;
  TimeWarningShown: Boolean = False;
  InUserEdit: Boolean = False;
  Unknown003A: Boolean = False;
  MacroPending: Boolean = False;
  MacroPosition: Byte = 0;
  MacroText: String = '';
  AllowPause: Boolean = False;
  AllowMCI: Boolean = True;
  InitFlag0140: Boolean = True;
  LocalInput: Boolean = False;
  AllowArrow: Boolean = False;
  IsArrow: Boolean = False;
  DrawInputField: Boolean = True;
  OverrideInputLength: Boolean = False;
  NextInputLength: Byte = 0;
  CmdResult: Boolean = False;
  SkipBaseACS: Boolean = False;
  InChat: Boolean = False;
  InitPad014A: Word = 0;
  MenuListing: Boolean = False;
  LocalMode: Boolean = False;
  UserNumber: Integer = -1;
  BaudRate: LongInt = 0;
  ExitLevel: Byte = 0;
  NodeNumber: Byte = 1;
  Graphics: Byte = 1;
  PausePosition: Byte = 1;
  StatusPointer: Byte = 1;
  BatchCount: Byte = 0;
  DelayCalibration: LongInt = 0;
  MsgFormatStr: array[0..1] of String[6] = ('JAM', 'Squish');
  MsgNetType: array[0..3] of String[8] = ('Local   ', 'EchoMail', 'UseNet  ', 'NetMail ');
  WinStart: Byte = 2;
  WinEnd: Byte = 22;
  InsertMode: Boolean = True;

procedure WriteXY(X, Y: Byte; S: String; Attr: Byte);
procedure GiveTimeSlice;
procedure WaitMS(MS: Word);
function ShellDOS(Cmd: String): Integer;
function TimerMinutes: Integer;
function MinutesUntil(Time: Integer): Integer;
procedure SetTimeLeft(Mins: Integer);
function TimeLeft: Integer;
function strAddr2Str(Addr: EchoAddrRec): String;
procedure AnsiClrEOL;
procedure SetNodeAction(S: String);
function AskPassword(S: String; Tries: Byte; Password: PasswordText): Boolean;
function CheckACS(S: PasswordText): Boolean;
procedure DetectOS;
function ShareInstalled: Boolean;
procedure DirClean(Path: DirectoryPath);
function DirExists(Dir: DirectoryPath): Boolean;

function FileErase(Name: String): Boolean;
function FileCopy(SourceName, DestName: String): Boolean;

function SessionMinutes: Integer;

procedure AnsiGotoY(Y: Byte);

procedure AnsiGotoX(X: Byte);

procedure PauseForKey;

function strStr2Addr(S: String; var Addr: EchoAddrRec): Boolean;

function Bool_Search(Mask, Value: String): Boolean;
function UserAge: Byte;
function AnsiColor(Code: Byte): AnsiSequence;

function LightbarYesNo(S: String; Initial: Boolean): Boolean;
function ReadSessionKey: Char;

var
  WFCBlanked: Boolean;  { Waiting screen blanked }
  WFCTopNode: Integer;  { First visible node }
  Com: PFossil;  { Serial driver instance }
  SessionTimeout: LongInt;  { Inactivity deadline }
  CurrentRoom: Byte;  { Active chat room }
  ChatMessageFile: file of ChatMessageRec;  { File of chat message records }
  ChatMessage: ChatMessageRec;  { Record for chat message }
  PromptInfo: array[1..10] of MessageLine;  { Prompt expansion data }
  ScreenInfo: array[0..9] of ScreenMarker;  { Saved screen markers }
  BatchQueue: array[1..99] of BatchRec;  { Pending file transfers }
  PromptFile: file of String;  { File of prompt strings }
  PromptBuffer: String;  { Loaded prompt text }
  ConfigFile: file of ConfigRec;  { File of config records }
  EventFile: file of EventRec;  { File of event records }
  ModemFile: file of ModemRec;  { File of modem records }
  FBaseFile: file of FBaseRec;  { File of fbase records }
  FDirFile: file of FDirRec;  { File of fdir records }
  MBaseFile: file of MBaseRec;  { File of mbase records }
  MScanFile: file of MessageScanRec;  { File of message scan records }
  FScanFile: file of FileScanRec;  { File of file scan records }
  MessageGroupFile: file of GroupRec;  { File of group records }
  FileGroupFile: file of GroupRec;  { File of group records }
  UserFile: file of UserRec;  { File of caller accounts }
  SecurityFile: file of SecurityRec;  { File of security records }
  ProtocolFile: file of RecProtocol;  { File of rec protocol records }
  ArchiveFile: file of RecArchive;  { File of rec archive records }
  LastCallerFile: file of LastCallerRec;  { File of last caller records }
  ChatNodeFile: file of ChatRec;  { File of chat records }
  RoomFile: file of RoomRec;  { File of room records }
  LanguageFile: file of LanguageRec;  { File of language records }
  VoteFile: file of VoteRec;  { File of vote records }
  Vote: VoteRec;  { Voting selection }
  ChatNode: ChatRec;  { Chat session data }
  LocalChat: ChatRec absolute ChatNode;  { Local chat status }
  Room: RoomRec;  { Chat room settings }
  Language: LanguageRec;  { Prompt language }
  LastCaller: LastCallerRec;  { Most recent caller data }
  Prot: RecProtocol;  { Selected transfer protocol }
  Arc: RecArchive;  { Selected archiver }
  Security: SecurityRec;  { Access level settings }
  Event: EventRec;  { Record for event }
  NextEvent: EventRec;  { Next scheduled event }
  Config: ConfigRec;  { Record for config }
  Modem: ModemRec;  { Record for modem }
  FBase: FBaseRec;  { File area settings }
  FDir: FDirRec;  { Record for fdir }
  MBase: MBaseRec;  { Message area settings }
  MScan: MessageScanRec;  { Message scan preferences }
  FScan: FileScanRec;  { Area scan settings }
  MessageGroup: GroupRec;  { Area group }
  FileGroup: GroupRec;  { Area group }
  CurrentUser: UserRec;  { Caller account }
  MessageState: MessageStateRec;  { Record for message state }
  TempUser: UserRec absolute MessageState;  { Alternate account view of shared storage }
  Menu: MenuRec;  { Record for menu }
  MenuCmd: array[1..50] of MenuCmdRec;  { Menu command entry }
  CmdCount: Byte;  { Number of menu commands }
  PrevMenu: String[8];  { Previous menu name }
  MenuName: String[8];  { Active menu name }
  MenuStack: array[1..8] of String[8];  { Return path through menus }
  OSType: Byte;  { Detected operating environment }
  SessionStartMinute: Integer;  { Session time boundary in minutes }
  SessionEndMinute: Integer;  { Session time boundary in minutes }
  DisplayedTimeLeft: Integer;  { Last time shown on the status line }
  TempPath: String[50];  { Temporary working directory }
  MenuFile: Text;  { Menu filename }

implementation

{ MYSTIC overlays these implementation dependencies. Match drivers can link
  the same unit interfaces directly. }
uses Crt, Dos, MAnsi, Spawno, MStrings, SysChat, Screens{$I MCOMOVL.INC};

{ Select a display attribute. }
function EditColor(Attr: Byte): Byte;
var
  FG, BG: Byte;  { Result of strS2I }
begin
  WritePrompt('|CRFG Color: ');
  FG := strS2I(ReadInput(2, 2, 12, strI2S(Attr and 15)));
  WritePrompt('BG Color: ');
  BG := strS2I(ReadInput(2, 2, 12, strI2S((Attr shr 4) and 7)));
  EditColor := FG + (BG shl 4);
end;

{$I-}
{ Make room for a new file record. }
procedure RecordInsert(var F; Index: LongInt; RecordSize: Word);
var
  I: LongInt;
  Buffer: Pointer;  { I/O buffer }
begin
  if (Index < 1) or (Index > FileSize(File(F)) + 1) then Exit;
  GetMem(Buffer, RecordSize);
  Dec(Index);
  for I := FileSize(File(F)) - 1 downto Index do begin
    Seek(File(F), I);
    BlockRead(File(F), Buffer^, 1);
    BlockWrite(File(F), Buffer^, 1);
  end;
  Seek(File(F), Index);
  FreeMem(Buffer, RecordSize);
end;

{ Remove a record and close the gap. }
procedure RecordDelete(var F; Index: LongInt; RecordSize: Word);
var
  I: LongInt;
  Buffer: Pointer;  { I/O buffer }
begin
  if (Index < 1) or (Index > FileSize(File(F))) then Exit;
  GetMem(Buffer, RecordSize);
  Dec(Index);
  for I := Index to FileSize(File(F)) - 2 do begin
    Seek(File(F), I + 1);
    BlockRead(File(F), Buffer^, 1);
    Seek(File(F), I);
    BlockWrite(File(F), Buffer^, 1);
  end;
  Seek(File(F), FileSize(File(F)) - 1);
  Truncate(File(F));
  FreeMem(Buffer, RecordSize);
end;

{$I+}
{ Write text at screen coordinates. }
procedure WriteXY(X, Y: Byte; S: String; Attr: Byte);
assembler;
asm
  dec word ptr X
  dec word ptr Y
  mov ax, word ptr Y
  mov cl, 5
  shl ax, cl
  mov di, ax
  mov cl, 2
  shl ax, cl
  add di, ax
  shl word ptr X, 1
  add di, word ptr X
  mov ax, $B800
  mov es, ax
  xor ch, ch
  push ds
  lds si, S
  lodsb
  mov cl, al
  mov ah, Attr
  jcxz @@done
@@write:
  lodsb
  stosw
  loop @@write
@@done:
  pop ds
end;

{ Evaluate a Boolean search expression. }
function Bool_Search(Mask, Value: String): Boolean;
begin
  Bool_Search := True;
  if Mask = '' then Exit;
  Bool_Search := Pos(Mask, strUpper(Value)) > 0;
end;

{ Load the requested language prompts. }
function LoadLanguage(Name: LanguageName): Boolean;
begin
  LoadLanguage := False;
  {$I-}
  Reset(LanguageFile);
  while not Eof(LanguageFile) do begin
    Read(LanguageFile, Language);
    if Language.FileName = Name then begin
      if not FileExist(Config.DataPath + Language.FileName + '.LNG') then Break;
      Close(PromptFile);
      if IOResult <> 0 then;
      Assign(PromptFile, Config.DataPath + Language.FileName + '.LNG');
      {$I+}
      Reset(PromptFile);
      LoadLanguage := True;
      Break;
    end;
  end;
  Close(LanguageFile);
end;

{ Determine the upcoming events. }
procedure ScheduleEvents;
var
  Best: Integer;  { Result of MinutesUntil }
begin
  NextEvent.Active := False;
  Best := -1;
  Assign(EventFile, Config.DataPath + 'EVENTS.DAT');
  {$I-}
  Reset(EventFile);
  {$I+}
  if IOResult <> 0 then Rewrite(EventFile);
  while not Eof(EventFile) do begin
    Read(EventFile, Event);
    if Best = -1 then begin
      if Event.Active and ((Event.Node = 0) or (Event.Node = NodeNumber)) then begin
        Best := MinutesUntil(Event.ExecTime);
        NextEvent := Event;
      end;
    end else if Event.Active and ((Event.Node = 0) or (Event.Node = NodeNumber)) and
      (MinutesUntil(Event.ExecTime) < Best) then begin
      Best := MinutesUntil(Event.ExecTime);
      NextEvent := Event;
    end;
  end;
  Close(EventFile);
end;

{ Publish the current node activity. }
procedure SetNodeAction(S: String);
begin
  Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(NodeNumber) + '.DAT');
  Rewrite(ChatNodeFile);
  if (S <> '') and not Unknown0007 then begin
    ChatNode.Active := True;
    ChatNode.Name := CurrentUser.Handle;
    ChatNode.Location := CurrentUser.City;
    ChatNode.Action := S;
    if LocalMode then ChatNode.Baud := 'LOCAL'
    else if Boolean(Modem.Unknown5) then ChatNode.Baud := 'TELNET'
    else ChatNode.Baud := strI2S(BaudRate);
  end else begin
    ChatNode.Active := False;
    ChatNode.Name := '';
    ChatNode.Action := '';
    ChatNode.Location := '';
    ChatNode.Baud := '';
  end;
  ChatNode.InRoom := False;
  Write(ChatNodeFile, ChatNode);
  Close(ChatNodeFile);
end;

{ Fetch a language prompt by number. }
function GetPrompt(Number: Word): String;
begin
  if Number >= FileSize(PromptFile) then begin
    WritePrompt('|CR|12Error Reading Prompt #' + strI2S(Number) + ': Inform SysOp|CR|CR|PA');
    SetEditorStatus('Error Reading Prompt ' + strI2S(Number));
    Halt(1);
  end;
  Seek(PromptFile, Number);
  Read(PromptFile, PromptBuffer);
  if PromptBuffer[1] = '@' then begin
    ShowScreen(Copy(PromptBuffer, 2, Length(PromptBuffer)));
    PromptBuffer := '';
  end else if PromptBuffer[1] = '!' then begin
    ExecuteMPL(Copy(PromptBuffer, 2, Length(PromptBuffer)));
    PromptBuffer := '';
  end;
  GetPrompt := PromptBuffer;
end;

{ Compute age from the birth date. }
function UserAge: Byte;
var
  Days: LongInt;  { Result of DateStr2Julian }
begin
  Days := DateStr2Julian(DateDos2Str(CurDateDos, 1)) -
          DateStr2Julian(DateJulian2Str(CurrentUser.Birthday, 1));
  UserAge := Days div 365;
end;

{ Update the editor status display. }
procedure SetEditorStatus(S: String);
var
  Log: Text;  { Stream for Config.LogsPath }
begin
  Assign(Log, Config.LogsPath + 'SYSOP.' + strI2S(NodeNumber));
  {$I-}
  Append(Log);
  {$I+}
  if IOResult <> 0 then Rewrite(Log);
  if S = '-' then WriteLn(Log, strRep('-', 50))
  else WriteLn(Log, DateDos2Str(CurDateDos, 1) + ' ' +
                    TimeDos2Str(CurDateDos, False) + ' ' + S);
  Close(Log);
end;

{ Move the ANSI cursor to a row. }
procedure AnsiGotoY(Y: Byte);
var
  Current: Byte;  { Saved cursor row }
begin
  if Graphics = 0 then Exit;
  Current := WhereY;
  if Y > Current then Prompt(#27'[' + strI2S(Y - Current) + 'B')
  else if Y < Current then Prompt(#27'[' + strI2S(Current - Y) + 'A');
end;

{ Move the ANSI cursor to a column. }
procedure AnsiGotoX(X: Byte);
var
  Current: Byte;  { Saved cursor column }
begin
  if Graphics = 0 then Exit;
  Current := WhereX;
  if X > Current then Prompt(#27'[' + strI2S(X - Current) + 'C')
  else if X < Current then Prompt(#27'[' + strI2S(Current - X) + 'D');
end;

{ Pause output until the caller responds. }
procedure PauseForKey;
var
  Attr: Byte;  { Text attribute }
begin
  if not LocalMode then Com^.PurgeInput;
  Attr := TextAttr;
  WritePrompt(GetPrompt(22));
  repeat until BBSReadKey <> '';
  WriteColor(Attr);
  WriteLine('');
end;

{ Ask whether output should continue. }
function MorePrompt: Char;
var
  Attr: Byte;  { Text attribute }
begin
  Attr := TextAttr;
  WritePrompt(GetPrompt(132));
  MorePrompt := ReadChoice('YNC'#13, False);
  Backspace(WhereX, True);
  WriteColor(Attr);
  PausePosition := 1;
end;

{ Refresh the local status line. }
procedure UpdateStatusLine(Mode: Byte; S: String);
var
  Ch: Char;  { Input character }
  Flags: String[26];  { Attribute flags }
  X, Y: Byte;
begin
  X := WhereX;
  Y := WhereY;
  Window(1, 1, 80, 25);
  case Config.StatusLineType of
    0: begin
         WriteXY(1, 24, strRep(' ', 80), 120);
         WriteXY(1, 25, strRep(' ', 80), 120);
         if StatusPointer > 4 then begin
           StatusPointer := 1;
           Mode := 1;
         end;
         case Mode of
           0: WriteXY(1, 25, strPadC(S, 79, ' '), 120);
           1: begin
               WriteXY(2, 24, CurrentUser.Handle, 120);
               WriteXY(2, 25, CurrentUser.RealName, 120);
               WriteXY(35, 24, 'Sec: ' + strI2S(CurrentUser.Security), 120);
               Flags := '';
               for Ch := 'A' to 'Z' do
                 if Ch in CurrentUser.Flags then Flags := Flags + Ch else Flags := Flags + '-';
               WriteXY(33, 25, 'Flags: ' + Flags, 120);
               WriteXY(50, 24, 'Time: ' + strI2S(TimeLeft), 120);
               WriteXY(68, 24, 'Node: ' + strI2S(NodeNumber), 120);
               WriteXY(68, 25, 'Baud: ' + strI2S(BaudRate), 120);
             end;
           2: begin
               WriteXY(2, 24, CurrentUser.Address, 120);
               WriteXY(2, 25, CurrentUser.City + ' ' + CurrentUser.ZipCode, 120);
               WriteXY(29, 24, 'HP: ' + CurrentUser.HomePhone +
                 '  Birth : ' + DateDos2Str(CurrentUser.Birthday, 1) + '   FO: ' + DateDos2Str(CurrentUser.FirstOn, 1), 120);
               WriteXY(29, 25, 'DP: ' + CurrentUser.DataPhone +
                 '  Gender: ' + CurrentUser.Gender + '          LO: ' + DateDos2Str(CurrentUser.LastOn, 1), 120);
             end;
           3: begin
               WriteXY(2, 24, 'Calls: ' + strI2S(CurrentUser.Calls), 120);
               WriteXY(20, 24, 'DLs: ' + strI2S(CurrentUser.DLs), 120);
               WriteXY(36, 24, 'ULs: ' + strI2S(CurrentUser.ULs), 120);
               WriteXY(51, 24, 'Posts: ' + strI2S(CurrentUser.Posts), 120);
               WriteXY(67, 24, 'T-Bank: ' + strI2S(CurrentUser.TimeBank), 120);
               WriteXY(2, 25, 'Today: ' + strI2S(CurrentUser.CallsToday), 120);
               WriteXY(18, 25, 'Today: ' + strI2S(CurrentUser.DLsToday), 120);
               WriteXY(34, 25, 'UL kb: ' + strI2S(CurrentUser.ULk), 120);
               WriteXY(50, 25, 'E-Mail: ' + strI2S(CurrentUser.Emails), 120);
             end;
           4: begin
               WriteXY(2, 24, 'C Line Chat     H Hangup        S Split Chat', 120);
               WriteXY(2, 25, 'E Edit User     J Drop to DOS   U Upgrade User  B Status Bar', 120);
             end;
         end;
         Window(1, 1, 80, 23);
       end;
    1: begin
         case Mode of
           0: WriteXY(1, 25, strPadC(S, 79, ' '), 120);
           1: begin
               WriteXY(1, 25, ' [Alias]                                [Baud]          [Sec]       [Time]      ', 120);
               WriteXY(10, 25, CurrentUser.Handle, 112);
               WriteXY(48, 25, strI2S(BaudRate), 112);
               WriteXY(63, 25, strI2S(CurrentUser.Security), 112);
               WriteXY(76, 25, strI2S(TimeLeft), 112);
             end;
           2: begin
               WriteXY(1, 25, ' [Name]                                [Flags]                                  ', 120);
               WriteXY(9, 25, CurrentUser.RealName, 112);
               Flags := '';
               for Ch := 'A' to 'Z' do
                 if Ch in CurrentUser.Flags then Flags := Flags + Ch else Flags := Flags + '-';
               WriteXY(48, 25, Flags, 112);
             end;
           3: begin
               WriteXY(1, 25, ' [Address]                                                                      ', 120);
               WriteXY(12, 25, CurrentUser.Address, 112);
               WriteXY(43, 25, CurrentUser.City, 112);
               WriteXY(69, 25, CurrentUser.ZipCode, 112);
             end;
           4: begin
               WriteXY(1, 25, ' [BDay]           [Sex]     [Home PH]                 [Data PH]                 ', 120);
               WriteXY(9, 25, DateDos2Str(CurrentUser.Birthday, 0), 112);
               WriteXY(25, 25, CurrentUser.Gender, 112);
               WriteXY(39, 25, CurrentUser.HomePhone, 112);
               WriteXY(65, 25, CurrentUser.DataPhone, 112);
             end;
           5: WriteXY(1, 25, ' ALT (C)hat  (S)plit  (E)dit  (H)angup  (J) DOS  (U)pgrade  (B) Status Bar      ', 112);
         end;
         Window(1, 1, 80, 24);
       end;
  end;
  GotoXY(X, Y);
end;

{ Identify the operating environment. }
procedure DetectOS;
assembler;
asm
  mov OSType, 0
  mov ah, $30
  int $21
  cmp al, $14
  jae @@os2
  mov ax, $2B01
  mov cx, $4445
  mov dx, $5351
  int $21
  cmp al, $FF
  jne @@desqview
  mov ax, $160A
  int $2F
  cmp ax, 0
  je @@windows
  jmp @@done
@@os2:
  mov OSType, 1
  jmp @@done
@@windows:
  mov OSType, 2
  jmp @@done
@@desqview:
  mov OSType, 3
  jmp @@done
@@done:
end;

{ Yield processor time to the multitasker. }
procedure GiveTimeSlice;
assembler;
asm
  cmp OSType, 0
  je @@dos
  cmp OSType, 1
  je @@multiplex
  cmp OSType, 2
  je @@multiplex
  cmp OSType, 3
  je @@desqview
  jmp @@done
@@dos:
  int $28
  jmp @@done
@@desqview:
  mov ax, $1000
  int $15
  jmp @@done
@@multiplex:
  mov ax, $1680
  int $2F
@@done:
end;

{ Check for DOS file sharing support. }
function ShareInstalled: Boolean;
assembler;
asm
  mov ax, $1000
  int $2F
end;

{$F-}
{ Wait for the requested clock ticks. }
procedure WaitTicks;
assembler;
asm
@@again:
  sub ax, 1
  sbb dx, 0
  jb @@done
  cmp bl, es:[di]
  je @@again
@@done:
end;
{$F+}

{ Delay for a millisecond interval. }
procedure WaitMS(MS: Word);
assembler;
asm
  mov es, Seg0040
  mov cx, MS
  mov si, $6C
  mov ax, word ptr DelayCalibration
  or ax, word ptr DelayCalibration+2
  jne @@calibrated
  mov di, si
  mov bl, es:[di]
@@align:
  cmp bl, es:[di]
  je @@align
  mov bl, es:[di]
  mov ax, -28
  cwd
  call WaitTicks
  not ax
  not dx
  mov bx, ax
  mov ax, dx
  xor dx, dx
  mov cx, 55
  div cx
  mov word ptr DelayCalibration+2, ax
  mov ax, bx
  div cx
  mov word ptr DelayCalibration, ax
  mov cx, MS
  sub cx, 83
  jbe @@done
@@calibrated:
  jcxz @@done
  xor di, di
  mov bl, es:[di]
  cmp Test8086, 2
  jae @@start
@@bios:
  xor si, si
@@start:
  mov bh, es:[si]
@@millisecond:
  mov ax, word ptr DelayCalibration
  mov dx, word ptr DelayCalibration+2
  call WaitTicks
  cmp bh, es:[si]
  jne @@tick
@@next:
  loop @@millisecond
  jmp @@done
@@tick:
  cmp cx, 100
  jb @@next
  db $66
  mov dx, es:[si]
@@yield:
  mov ax, $1680
  int $2F
  or al, al
  jne @@bios
  db $66
  mov ax, dx
  db $66
  mov dx, es:[si]
  db $66
  sub ax, dx
  jbe @@negative
  db $66
  mov ax, dx
  jmp @@elapsed
@@negative:
  db $66
  neg ax
@@elapsed:
  db $66
  cmp ax, $04A7
  dw 0
  ja @@done
  push dx
  push cx
  mov cx, 55
  mul cx
  pop cx
  pop dx
  sub cx, ax
  jbe @@done
  cmp cx, 100
  jae @@yield
  jmp @@bios
@@done:
end;

{ Erase the preceding character. }
procedure Backspace(Count: Byte; Erase: Boolean);
var
  I: Byte;
  Sequence: String[3];  { Terminal escape bytes }
begin
  if Erase then Sequence := #8' '#8 else Sequence := #8;
  for I := 1 to Count do Prompt(Sequence);
end;

{ Emit one character. }
procedure PutChar(Value: Char);
begin
  if not LocalMode then Com^.SendChar(Value);
  AnsiWriteChar(Value);
end;

{ Display a prompt with color attributes. }
procedure WriteColorPrompt(S: String);
var
  I: Byte;
  Code: String[2];  { Result code }
begin
  if PadNextPrompt then begin
    PadNextPrompt := False;
    case PromptPadMode of
      1: S := strPadR(S, PromptPadWidth + Length(S) - strMCILen(S), ' ');
      2: S := strPadL(S, PromptPadWidth + Length(S) - strMCILen(S), ' ');
      3: S := strPadC(S, PromptPadWidth + Length(S) - strMCILen(S), ' ');
    end;
  end;
  for I := 1 to Length(S) do
    if (S[I] = '|') and (I < Length(S) - 1) then begin
      Code := Copy(S, I + 1, 2);
      if Code = '00' then Prompt(AnsiColor(0)) else
      if Code = '01' then Prompt(AnsiColor(1)) else
      if Code = '02' then Prompt(AnsiColor(2)) else
      if Code = '03' then Prompt(AnsiColor(3)) else
      if Code = '04' then Prompt(AnsiColor(4)) else
      if Code = '05' then Prompt(AnsiColor(5)) else
      if Code = '06' then Prompt(AnsiColor(6)) else
      if Code = '07' then Prompt(AnsiColor(7)) else
      if Code = '08' then Prompt(AnsiColor(8)) else
      if Code = '09' then Prompt(AnsiColor(9)) else
      if Code = '10' then Prompt(AnsiColor(10)) else
      if Code = '11' then Prompt(AnsiColor(11)) else
      if Code = '12' then Prompt(AnsiColor(12)) else
      if Code = '13' then Prompt(AnsiColor(13)) else
      if Code = '14' then Prompt(AnsiColor(14)) else
      if Code = '15' then Prompt(AnsiColor(15)) else
      if Code = '16' then Prompt(AnsiColor(16)) else
      if Code = '17' then Prompt(AnsiColor(17)) else
      if Code = '18' then Prompt(AnsiColor(18)) else
      if Code = '19' then Prompt(AnsiColor(19)) else
      if Code = '20' then Prompt(AnsiColor(20)) else
      if Code = '21' then Prompt(AnsiColor(21)) else
      if Code = '22' then Prompt(AnsiColor(22)) else
      if Code = '23' then Prompt(AnsiColor(23)) else
        Prompt(S[I] + Code);
      Inc(I, 2);
    end else
      PutChar(S[I]);
end;

{ Write a prompt without advancing the line. }
procedure Prompt(S: String);
var
  I: Byte;
begin
  if PadNextPrompt then begin
    PadNextPrompt := False;
    case PromptPadMode of
      1: S := strPadR(S, PromptPadWidth, ' ');
      2: S := strPadL(S, PromptPadWidth, ' ');
      3: S := strPadC(S, PromptPadWidth, ' ');
    end;
  end;
  for I := 1 to Length(S) do PutChar(S[I]);
end;

{ Write a line to the terminal. }
procedure WriteLine(S: String);
begin
  Prompt(S + #13#10);
  Inc(PausePosition);
end;

{ Interpret a prompt control code. }
function WritePromptCode(Code: PromptCode): Boolean;
var
  Index: Byte;  { Current entry number }
begin
  WritePromptCode := True;
  if not (AllowMCI and
          (Code[1] in ['!', '$', '&', '0'..'9', 'A'..'[']) and
          (Code[2] in ['!', '$', '&', '0'..'9', 'A'..'['])) then begin
    WritePromptCode := False;
    Exit;
  end;
  if Code = '00' then Prompt(AnsiColor(0)) else
  if Code = '01' then Prompt(AnsiColor(1)) else
  if Code = '02' then Prompt(AnsiColor(2)) else
  if Code = '03' then Prompt(AnsiColor(3)) else
  if Code = '04' then Prompt(AnsiColor(4)) else
  if Code = '05' then Prompt(AnsiColor(5)) else
  if Code = '06' then Prompt(AnsiColor(6)) else
  if Code = '07' then Prompt(AnsiColor(7)) else
  if Code = '08' then Prompt(AnsiColor(8)) else
  if Code = '09' then Prompt(AnsiColor(9)) else
  if Code = '10' then Prompt(AnsiColor(10)) else
  if Code = '11' then Prompt(AnsiColor(11)) else
  if Code = '12' then Prompt(AnsiColor(12)) else
  if Code = '13' then Prompt(AnsiColor(13)) else
  if Code = '14' then Prompt(AnsiColor(14)) else
  if Code = '15' then Prompt(AnsiColor(15)) else
  if Code = '16' then Prompt(AnsiColor(16)) else
  if Code = '17' then Prompt(AnsiColor(17)) else
  if Code = '18' then Prompt(AnsiColor(18)) else
  if Code = '19' then Prompt(AnsiColor(19)) else
  if Code = '20' then Prompt(AnsiColor(20)) else
  if Code = '21' then Prompt(AnsiColor(21)) else
  if Code = '22' then Prompt(AnsiColor(22)) else
  if Code = '23' then Prompt(AnsiColor(23)) else
  if Code = '$R' then begin
    PadNextPrompt := True;
    PromptPadMode := 1;
  end else
  if Code = '$L' then begin
    PadNextPrompt := True;
    PromptPadMode := 2;
  end else
  if Code = '$C' then begin
    PadNextPrompt := True;
    PromptPadMode := 3;
  end else
  if Code = '$D' then begin
    PadNextPrompt := True;
    PromptPadMode := 4;
  end else
  if Code = 'DF' then begin
    PadNextPrompt := True;
    PromptPadMode := 5;
  end else
  if Code = '[X' then begin
    PadNextPrompt := True;
    PromptPadMode := 6;
  end else
  if Code = '[Y' then begin
    PadNextPrompt := True;
    PromptPadMode := 7;
  end else
  if Code = '[A' then begin
    PadNextPrompt := True;
    PromptPadMode := 8;
  end else
  if Code = '[B' then begin
    PadNextPrompt := True;
    PromptPadMode := 9;
  end else
  if Code = '[C' then begin
    PadNextPrompt := True;
    PromptPadMode := 10;
  end else
  if Code = '[D' then begin
    PadNextPrompt := True;
    PromptPadMode := 11;
  end else
  if Code = 'IN' then begin
    PadNextPrompt := True;
    PromptPadMode := 12;
  end else
  if Code[1] = '!' then begin
    Index := strS2I(Code[2]);
    ScreenInfo[Index].X := WhereX;
    ScreenInfo[Index].Y := WhereY;
    ScreenInfo[Index].Attr := TextAttr;
  end else
  if Code[1] = '&' then begin
    if Code[2] = '0' then Index := 10 else Index := strS2I(Code[2]);
    WriteColorPrompt(PromptInfo[Index]);
  end else
  if Code = 'AG' then Prompt(strI2S(UserAge)) else
  if Code = 'AS' then Prompt(OnOff(Boolean(CurrentUser.Unknown292[292]))) else
  if Code = 'BD' then begin
    if LocalMode then Prompt('LOCAL')
    else if Boolean(Modem.Unknown5) then Prompt('TELNET')
    else Prompt(strI2S(BaudRate));
  end else
  if Code = 'BE' then PutChar(#7) else
  if Code = 'BI' then Prompt(DateDos2Str(CurrentUser.Birthday, 0)) else
  if Code = 'BN' then Prompt(Config.BBSName) else
  if Code = 'CL' then ClearScreen else
  if Code = 'CR' then WriteLine('') else
  if Code = 'CS' then Prompt(strI2S(CurrentUser.Calls)) else
  if Code = 'CT' then Prompt(strI2S(CurrentUser.CallsToday)) else
  if Code = 'DA' then Prompt(DateDos2Str(CurDateDos, 0)) else
  if Code = 'DE' then WaitMS(500) else
  if Code = 'DK' then Prompt(strI2S(CurrentUser.DLk)) else
  if Code = 'DL' then Prompt(strI2S(CurrentUser.DLs)) else
  if Code = 'DT' then Prompt(strI2S(CurrentUser.DLsToday)) else
  if Code = 'FB' then WriteColorPrompt(FBase.Name) else
  if Code = 'FG' then WriteColorPrompt(FileGroup.Name) else
  if Code = 'FK' then Prompt(strI2S(CurrentUser.ULk)) else
  if Code = 'FO' then Prompt(DateDos2Str(CurrentUser.FirstOn, 0)) else
  if Code = 'FU' then Prompt(strI2S(CurrentUser.ULs)) else
  if Code = 'IF' then DrawInputField := False else
  if Code = 'KT' then Prompt(strI2S(CurrentUser.DLkToday)) else
  if Code = 'LO' then Prompt(DateDos2Str(CurrentUser.LastOn, 0)) else
  if Code = 'MB' then WriteColorPrompt(MBase.Name) else
  if Code = 'ME' then Prompt(strI2S(CurrentUser.Emails)) else
  if Code = 'MG' then WriteColorPrompt(MessageGroup.Name) else
  if Code = 'MP' then Prompt(strI2S(CurrentUser.Posts)) else
  if Code = 'ND' then Prompt(strI2S(NodeNumber)) else
  if Code = 'NE' then Prompt(strI2S(MinutesUntil(NextEvent.ExecTime))) else
  if Code = 'OS' then Prompt('DOS') else
  if Code = 'PA' then PauseForKey else
  if Code = 'PN' then begin
    if not LocalMode then Com^.PurgeInput;
    repeat until BBSReadKey <> '';
  end else
  if Code = 'PO' then AllowPause := False else
  if Code = 'QA' then Prompt(CurrentUser.Archive) else
  if Code = 'QO' then ShowRandomQuote else
  if Code = 'RD' then Prompt(strI2S(Security.Ratio)) else
  if Code = 'RK' then Prompt(strI2S(Security.KBRatio)) else
  if Code = 'SB' then Prompt(strI2S(Security.BankMinutes)) else
  if Code = 'SC' then Prompt(strI2S(Security.CallsPerDay)) else
  if Code = 'SD' then Prompt(Security.Desc) else
  if Code = 'SK' then Prompt(strI2S(Security.DownloadKB)) else
  if Code = 'SL' then Prompt(strI2S(CurrentUser.Security)) else
  if Code = 'ST' then Prompt(strI2S(Security.TimeLimit)) else
  if Code = 'SX' then Prompt(strI2S(Security.DownloadsPerDay)) else
  if Code = 'TB' then Prompt(strI2S(CurrentUser.TimeBank)) else
  if Code = 'TC' then Prompt(strI2S(Config.TotalCalls)) else
  if Code = 'TE' then begin
    if Graphics = 1 then Prompt('Ansi') else Prompt('Ascii');
  end else
  if Code = 'TI' then Prompt(TimeDos2Str(CurDateDos, True)) else
  if Code = 'TL' then Prompt(strI2S(TimeLeft)) else
  if Code = 'TO' then Prompt(strI2S(SessionMinutes)) else
  if Code = 'UA' then Prompt(CurrentUser.Address) else
  if Code = 'UB' then case CurrentUser.FileList of
    0: Prompt('Normal');
    1: Prompt('Lightbar');
  end else
  if Code = 'UC' then Prompt(CurrentUser.City) else
  if Code = 'UD' then Prompt(CurrentUser.DataPhone) else
  if Code = 'UE' then case CurrentUser.EditType of
    0: Prompt('Line');
    1: Prompt('Full');
    2: Prompt('Ask');
  end else
  if Code = 'UF' then Prompt(DateTypeStr[CurrentUser.DateOrder]) else
  if Code = 'UG' then begin
    if CurrentUser.Gender = 'M' then Prompt('Male') else Prompt('Female');
  end else
  if Code = 'UH' then Prompt(CurrentUser.Handle) else
  if Code = 'UL' then Prompt(Language.Desc) else
  if Code = 'UN' then Prompt(CurrentUser.RealName) else
  if Code = 'UP' then Prompt(CurrentUser.HomePhone) else
  if Code = 'US' then Prompt(strI2S(CurrentUser.ScreenLength)) else
  if Code = 'UZ' then Prompt(CurrentUser.ZipCode) else
  if Code = 'VR' then Prompt('1.05') else
    WritePromptCode := False;
end;

{ Output a translated prompt. }
procedure WritePrompt(S: String);
label NextChar;
var
  I: Byte;
  Dir: DirStr;  { Directory path }
  Name: NameStr;  { Display name }
  Ext: ExtStr;  { File extension }
begin
  for I := 1 to Length(S) do begin
    if (S[I] = '|') and (I < Length(S) - 1) then begin
      if not WritePromptCode(Copy(S, I + 1, 2)) then begin
        PutChar(S[I]);
        goto NextChar;
      end;
      Inc(I, 2);
      if PadNextPrompt then begin
        if PromptPadMode = 5 then begin
          PadNextPrompt := False;
          FSplit(strStripLow(Copy(S, I + 1, Length(S))), Dir, Name, Ext);
          ShowScreen(Language.TextPath + Name + Ext);
          Exit;
        end;
        PromptPadWidth := strS2I(Copy(S, I + 1, 2));
        Inc(I, 2);
        case PromptPadMode of
          4: begin
               Inc(I);
               PadNextPrompt := False;
               Prompt(strRep(S[I], PromptPadWidth));
             end;
          6: begin
               AnsiGotoX(PromptPadWidth);
               PadNextPrompt := False;
             end;
          7: begin
               AnsiGotoY(PromptPadWidth);
               PadNextPrompt := False;
             end;
          8: begin
               AnsiGotoY(WhereY - PromptPadWidth);
               PadNextPrompt := False;
             end;
          9: begin
               AnsiGotoY(WhereY + PromptPadWidth);
               PadNextPrompt := False;
             end;
          10: begin
               AnsiGotoX(WhereX + PromptPadWidth);
               PadNextPrompt := False;
             end;
          11: begin
               AnsiGotoX(WhereX - PromptPadWidth);
               PadNextPrompt := False;
             end;
          12: begin
                OverrideInputLength := True;
                NextInputLength := PromptPadWidth;
                PadNextPrompt := False;
              end;
        end;
      end;
    end else
      PutChar(S[I]);
  NextChar:
  end;
end;

{ Expand MCI codes during output. }
procedure WriteMCI(S: String);
begin
  WritePrompt(S + #13#10);
  Inc(PausePosition);
end;

{ Erase to the end of the ANSI line. }
procedure AnsiClrEOL;
begin
  Prompt(#27'[K');
end;

{ Select an ANSI text attribute. }
function AnsiColor(Code: Byte): AnsiSequence;
var
  Sequence: String;  { Terminal escape bytes }
begin
  Sequence := '';
  AnsiColor := '';
  if Graphics = 0 then Exit;
  case Code of
    0: Sequence := #27'[0;30m';
    1: Sequence := #27'[0;34m';
    2: Sequence := #27'[0;32m';
    3: Sequence := #27'[0;36m';
    4: Sequence := #27'[0;31m';
    5: Sequence := #27'[0;35m';
    6: Sequence := #27'[0;33m';
    7: Sequence := #27'[0;37m';
    8: Sequence := #27'[1;30m';
    9: Sequence := #27'[1;34m';
    10: Sequence := #27'[1;32m';
    11: Sequence := #27'[1;36m';
    12: Sequence := #27'[1;31m';
    13: Sequence := #27'[1;35m';
    14: Sequence := #27'[1;33m';
    15: Sequence := #27'[1;37m';
  end;
  asm
    mov al, Code
    cmp al, 7
    ja @@background
    mov al, TextAttr
    xor ah, ah
    shr ax, 4
    and ax, 7
    add ax, 16
    mov Code, al
  @@background:
  end;
  case Code of
    16: Sequence := Sequence + #27 + '[40m';
    17: Sequence := Sequence + #27 + '[44m';
    18: Sequence := Sequence + #27 + '[42m';
    19: Sequence := Sequence + #27 + '[46m';
    20: Sequence := Sequence + #27 + '[41m';
    21: Sequence := Sequence + #27 + '[45m';
    22: Sequence := Sequence + #27 + '[43m';
    23: Sequence := Sequence + #27 + '[47m';
  end;
  AnsiColor := Sequence;
end;

{ Apply a terminal color. }
procedure WriteColor(Attr: Byte);
begin
  if Graphics = 0 then Exit;
  if (TextAttr and 15) <> (Attr and 15) then Prompt(AnsiColor(Attr and 15));
  if ((TextAttr shr 4) and 7) <> ((Attr shr 4) and 7) then
    Prompt(AnsiColor(((Attr shr 4) and 7) + 16));
end;

{ Move the ANSI cursor to a screen position. }
procedure AnsiGotoXY(X, Y: Byte);
begin
  if Graphics = 0 then Exit;
  if X = 0 then X := WhereX;
  if Y = 0 then Y := WhereY;
  Prompt(#27'[' + strI2S(Y) + ';' + strI2S(X) + 'H');
end;

{ Clear the display. }
procedure ClearScreen;
begin
  PutChar(#12);
  PausePosition := 1;
end;

{ Parse a FidoNet address. }
function strStr2Addr(S: String; var Addr: EchoAddrRec): Boolean;
var
  A, B, C: Byte;
  Point: Boolean;  { FidoNet point number }
begin
  strStr2Addr := False;
  Point := True;
  A := Pos(':', S);
  B := Pos('/', S);
  C := Pos('.', S);
  if (A = 0) or (B = 0) then Exit;
  if C = 0 then begin
    Point := False;
    C := Length(S) + 1;
    Addr.Point := 0;
  end;
  Addr.Zone := strS2I(Copy(S, 1, A - 1));
  Addr.Net := strS2I(Copy(S, A + 1, B - 1 - A));
  Addr.Node := strS2I(Copy(S, B + 1, C - 1 - B));
  if Point then Addr.Point := strS2I(Copy(S, C + 1, Length(S)));
  strStr2Addr := True;
end;

{ Format a FidoNet address. }
function strAddr2Str(Addr: EchoAddrRec): String;
var
  Temp: String[20];
begin
  Temp := strI2S(Addr.Zone) + ':' + strI2S(Addr.Net) + '/' +
          strI2S(Addr.Node);
  if Addr.Point <> 0 then Temp := Temp + '.' + strI2S(Addr.Point);
  strAddr2Str := Temp;
end;

{ Format a Boolean as yes or no. }
function YesNo(Value: Boolean): String;
begin
  if Value then YesNo := 'Yes' else YesNo := 'No';
end;

{ Format a switch as on or off. }
function OnOff(Value: Boolean): String;
begin
  if Value then OnOff := 'On' else OnOff := 'Off';
end;

{ Display a screen file. }
procedure ShowScreen(Name: String);
label Finished, NextChar, IncludeScreen;
var
  Buffer: array[1..1024] of Char;  { I/O buffer }
  ScreenFile: File;  { Working binary file }
  Ext: String[4];  { File extension }
  Code: String[2];  { Result code }
  BufSize: Word;  { Buffer capacity }
  SavedPause: Boolean;  { Saved pause }
  IncludeName: String;  { Include the caller name }
  BufPos: Word;  { Offset within buffer }
  Ch: Char;  { Input character }
  Done: Boolean;  { Loop exit flag }

  { Read the next character. }
  function GetChar: Char;
  begin
    if BufPos = BufSize then begin
      BlockRead(ScreenFile, Buffer, SizeOf(Buffer), BufSize);
      BufPos := 0;
      if BufSize = 0 then begin
        Done := True;
        Buffer[1] := #26;
      end;
    end;
    Inc(BufPos);
    GetChar := Buffer[BufPos];
  end;

begin
  if Pos('\', Name) = 0 then Name := Language.TextPath + Name;
  if Pos('.', Name) > 0 then Ext := ''
  else if (Graphics = 1) and FileExist(Name + '.ANS') then Ext := '.ANS'
  else Ext := '.ASC';
  if FileExist(Name + Copy(Ext, 1, 3) + '1') then begin
    repeat
      BufPos := Random(9);
      if BufPos = 0 then Code := Ext[Length(Ext)]
      else Code := strI2S(BufPos);
    until FileExist(Name + Copy(Ext, 1, 3) + Code);
    Ext := Copy(Ext, 1, 3) + Code;
  end;
  Assign(ScreenFile, Name + Ext);
  {$I-}Reset(ScreenFile, 1);{$I+}
  if IOResult <> 0 then begin
    MenuListing := True;
    Exit;
  end;
  MenuListing := False;
  SavedPause := AllowPause;
  AllowPause := True;
  PausePosition := 1;
  Done := False;
  BufPos := 0;
  BufSize := 0;
NextChar:
  while not Done do begin
    Ch := GetChar;
    if Ch = #26 then goto Finished;
    if Ch = #10 then Inc(PausePosition);
    if Ch = '|' then begin
      Code := GetChar + GetChar;
      if not WritePromptCode(Code) then begin
        PutChar('|');
        Dec(BufPos, 2);
        goto NextChar;
      end;
      if PadNextPrompt then begin
        if PromptPadMode = 5 then begin
          PadNextPrompt := False;
          IncludeName := '';
          while not Done do begin
            IncludeName := IncludeName + GetChar;
            if IncludeName[Length(IncludeName)] = #10 then goto IncludeScreen;
          end;
        IncludeScreen:
          ShowScreen(Language.TextPath + strStripLow(IncludeName));
          goto NextChar;
        end;
        PromptPadWidth := strS2I(GetChar + GetChar);
        case PromptPadMode of
          4: begin
               Prompt(strRep(GetChar, PromptPadWidth));
               PadNextPrompt := False;
             end;
          6: begin
               AnsiGotoX(PromptPadWidth);
               PadNextPrompt := False;
             end;
          7: begin
               AnsiGotoY(PromptPadWidth);
               PadNextPrompt := False;
             end;
          8: begin
               AnsiGotoY(WhereY - PromptPadWidth);
               PadNextPrompt := False;
             end;
          9: begin
               AnsiGotoY(WhereY + PromptPadWidth);
               PadNextPrompt := False;
             end;
          10: begin
               AnsiGotoX(WhereX + PromptPadWidth);
               PadNextPrompt := False;
             end;
          11: begin
               AnsiGotoX(WhereX - PromptPadWidth);
               PadNextPrompt := False;
             end;
          12: begin
                OverrideInputLength := True;
                NextInputLength := PromptPadWidth;
                PadNextPrompt := False;
              end;
        end;
      end;
    end else
      PutChar(Ch);
  end;
Finished:
  AllowPause := SavedPause;
  Close(ScreenFile);
end;

{ Handle a local operator command. }
procedure ProcessSysopCommand(Ch: Char);
type
  ConfigMacroView = packed record
    BeforeMacros: array[1..$42C] of Byte;  { +0x00 Text surrounding macro expansion }
    Macros: array[1..4] of String[80];  { Embedded macro codes }
    AfterMacros: array[1..$4B] of Byte;  { Text surrounding macro expansion }
  end;
var
  Level: Integer;  { Nesting depth }
  SavedLocal: Boolean;  { Saved LocalMode }
  X, Y: Byte;
begin
  case Ch of
    #22: begin
           X := WhereX;
           Y := WhereY;
           UpdateStatusLine(0, 'Upgrade Security Level: ');
           Window(1, 24, 80, 25);
           TextAttr := 120;
           GotoXY(52, 2);
           SavedLocal := LocalMode;
           LocalMode := True;
           Level := strS2I(ReadInput(3, 3, 2, ''));
           LocalMode := SavedLocal;
           if (Level > 0) and (Level < 256) then
             Upgrade_User_Level(True, CurrentUser, Level);
           UpdateStatusLine(StatusPointer, '');
           GotoXY(X, Y);
         end;
    #18: if (not InUserEdit) and (UserNumber <> -1) then
           Configuration_UserEditor(True, True);
    #20: begin
           X := WhereX;
           Y := WhereY;
           case Config.StatusLineType of
             0: begin
                  Inc(Config.StatusLineType);
                  WriteXY(1, 24, strRep(' ', 80), 0);
                  Window(1, 1, 80, 24);
                end;
             1: begin
                  Inc(Config.StatusLineType);
                  WriteXY(1, 24, strRep(' ', 80), 0);
                  WriteXY(1, 25, strRep(' ', 80), 0);
                  Window(1, 1, 80, 25);
                end;
             2: Config.StatusLineType := 0;
           end;
           GotoXY(X, Y);
           UpdateStatusLine(StatusPointer, '');
         end;
    #31: if not InChat then
           if Graphics = 1 then SplitChat else LineChat;
    #35: begin
           SetEditorStatus('SysOp hungup on user.');
           Halt(0);
         end;
    #36: begin
           WriteMCI(GetPrompt(328));
           if ShellDOS('') = 0 then;
           WriteMCI(GetPrompt(329));
         end;
    #46: if not InChat then LineChat;
    #48: begin
           if StatusPointer < 5 then Inc(StatusPointer) else StatusPointer := 1;
           UpdateStatusLine(StatusPointer, '');
         end;
    #59..#62: begin
                MacroText := ConfigMacroView(Config).Macros[Ord(Ch) - 58];
                MacroPosition := 1;
                MacroPending := MacroText <> '';
              end;
    #130: if TimeLeft > 1 then begin
            SetTimeLeft(TimeLeft - 1);
            UpdateStatusLine(StatusPointer, '');
          end;
    #131: if TimeLeft < 999 then begin
            SetTimeLeft(TimeLeft + 1);
            UpdateStatusLine(StatusPointer, '');
          end;
  end;
end;

{ Read a key during a call. }
function ReadSessionKey: Char;
var
  Ch: Char;  { Input character }
  Remaining: Integer;  { Result of TimeLeft }
begin
  if MacroPending then
    if MacroPosition <= Length(MacroText) then begin
      ReadSessionKey := MacroText[MacroPosition];
      Inc(MacroPosition);
      Exit;
    end else
      MacroPending := False;
  if (not LocalMode) and (not Com^.Carrier) then begin
    SetEditorStatus('User dropped carrier');
    Halt(0);
  end;
  if NextEvent.Active and (MinutesUntil(NextEvent.ExecTime) = NextEvent.Warning) and
     (not Unknown0003) and NextEvent.Forced then begin
    Unknown0003 := True;
    WriteMCI(GetPrompt(133));
  end;
  Remaining := TimeLeft;
  if Remaining <> DisplayedTimeLeft then begin
    UpdateStatusLine(StatusPointer, '');
    DisplayedTimeLeft := Remaining;
  end;
  if TimeLimitActive then
    if Remaining = 5 then begin
      if not TimeWarningShown then begin
        TimeWarningShown := True;
        WriteMCI(GetPrompt(134));
      end;
    end else if Remaining = 2 then begin
      if not TimeWarningShown then begin
        TimeWarningShown := True;
        WriteMCI(GetPrompt(134));
      end;
    end else if Remaining < 1 then begin
      if not TimeWarningShown then begin
        TimeWarningShown := True;
        WriteMCI(GetPrompt(135));
        SetEditorStatus('User ran out of time');
        Halt(0);
      end;
    end else
      TimeWarningShown := False;
  Ch := #1;
  IsArrow := False;
  if KeyPressed then begin
    Ch := ReadKey;
    LocalInput := True;
    if Ch = #0 then begin
      Ch := ReadKey;
      if AllowArrow and (Ch in [#71..#73, #75, #77, #79..#83]) then begin
        IsArrow := True;
        ReadSessionKey := Ch;
        Exit;
      end;
      ProcessSysopCommand(Ch);
      Ch := #1;
    end;
  end else if (not LocalMode) and Com^.CharReady then begin
    Ch := Com^.ReadChar;
    LocalInput := False;
    if AllowArrow then begin
      IsArrow := True;
      case Ch of
        #3: Ch := 'Q';
        #4: Ch := 'M';
        #5: Ch := 'H';
        #18: Ch := 'I';
        #19: Ch := 'K';
        #24: Ch := 'P';
        #27: begin
               if not Com^.CharReady then WaitMS(25);
               if not Com^.CharReady then WaitMS(25);
               if Com^.CharReady then begin
                 if Com^.ReadChar = '[' then
                   case Com^.ReadChar of
                     'A': Ch := 'H';
                     'B': Ch := 'P';
                     'C': Ch := 'M';
                     'D': Ch := 'K';
                     'H': Ch := 'G';
                     'K': Ch := 'O';
                   end;
               end else
                 IsArrow := False;
             end;
        #127: Ch := 'S';
        else IsArrow := False;
      end;
    end;
  end else
    GiveTimeSlice;
  ReadSessionKey := Ch;
end;

{ Read a local or remote key. }
function BBSReadKey: Char;
var
  Ch: Char;  { Input character }
begin
  SessionTimeout := TimerSeconds;
  repeat
    Ch := ReadSessionKey;
    if not LocalMode then
      if TimerSeconds - SessionTimeout >= Config.InactiveTimeout then begin
        SetEditorStatus('Inactivity timeout');
        WriteMCI(GetPrompt(136));
        Halt(0);
      end;
  until Ch <> #1;
  BBSReadKey := Ch;
end;

{ Choose yes or no with the highlight bar. }
function LightbarYesNo(S: String; Initial: Boolean): Boolean;
var
  Ch: Char;  { Input character }
  X: Byte;
  SavedArrow: Boolean;  { Saved AllowArrow }
begin
  WritePrompt(S);
  SavedArrow := AllowArrow;
  AllowArrow := True;
  X := WhereX;
  repeat
    AnsiGotoX(X);
    if Initial then WritePrompt(Language.HighlightYes)
    else WritePrompt(Language.HighlightNo);
    Ch := UpCase(BBSReadKey);
    if IsArrow then begin
      if Ch = 'M' then Initial := False;
      if Ch = 'K' then Initial := True;
    end else if Ch = #13 then Break
    else if Ch = 'Y' then begin
      Initial := True;
      AnsiGotoX(X);
      WritePrompt(Language.HighlightYes);
      Break;
    end else if Ch = 'N' then begin
      Initial := False;
      AnsiGotoX(X);
      WritePrompt(Language.HighlightNo);
      Break;
    end;
  until False;
  WriteLine('');
  AllowArrow := SavedArrow;
  LightbarYesNo := Initial;
end;

{ Read a confirmation response. }
function ReadYesNo(S: String; Initial: Boolean): Boolean;
begin
  if Language.LightbarYN and (Graphics = 1) then
    ReadYesNo := LightbarYesNo(S, Initial)
  else begin
    WritePrompt(S);
    case ReadChoice(#13'YN', False) of
      'Y': Initial := True;
      'N': Initial := False;
    end;
    WriteMCI(YesNo(Initial));
    ReadYesNo := Initial;
  end;
end;

{ Request password input. }
function AskPassword(S: String; Tries: Byte; Password: PasswordText): Boolean;
var
  Attempts: Byte;  { Attempts so far }
  Entered: String[15];  { Result of ReadInput }
begin
  AskPassword := True;
  if Password = '' then Exit;
  Attempts := 0;
  repeat
    WritePrompt(S);
    Entered := ReadInput(15, 15, 16, '');
    if Entered = Password then Exit
    else begin
      case Tries of
        0: WriteMCI(GetPrompt(3));
        1: WriteMCI(GetPrompt(311));
        2: WriteMCI(GetPrompt(293));
      end;
      Inc(Attempts);
      SetEditorStatus('Bad PW: ' + Entered);
    end;
  until Attempts = 3;
  AskPassword := False;
end;

{ Read an allowed selection. }
function ReadChoice(S: String; Echo: Boolean): Char;
var
  Ch: Char;  { Input character }
begin
  repeat
    Ch := UpCase(BBSReadKey);
  until Pos(Ch, S) > 0;
  if Echo then WriteMCI(Ch);
  ReadChoice := Ch;
end;

{ Collect input with editing and echo. }
function ReadInput(Field, MaxLen, Mode: Byte; S: String): String;
label EnterPressed;
var
  FillChar, Ch: Char;  { Fill char character, Input character }
  Value: String;  { Stored setting }
  TextPos: Integer;  { Offset into displayed text }
  StartX: Byte;  { Initial column }
  ScrollPos, CursorPos: Integer;  { First visible character, Insertion point }

  { Echo input to the display. }
  procedure Echo(S: String);
  begin
    if Mode = 6 then Prompt(strRep(Language.EchoChar, Length(S)))
    else Prompt(S);
  end;

  { Repaint the current display. }
  procedure Redraw;
  begin
    AnsiGotoX(StartX);
    Echo(strPadR(Copy(Value, ScrollPos, Field), Field, FillChar));
    AnsiGotoX(StartX + CursorPos - 1);
  end;

  { Refresh text after the cursor. }
  procedure RedrawTail;
  begin
    Echo(strPadR(Copy(Value, TextPos, Field - CursorPos + 1),
                 Field - CursorPos + 1, FillChar));
    AnsiGotoX(StartX + CursorPos - 1);
  end;

  { Shift the visible field right. }
  procedure ScrollRight;
  begin
    Inc(ScrollPos, Field div 2);
    if ScrollPos > Length(Value) then ScrollPos := Length(Value);
    if ScrollPos > MaxLen then ScrollPos := MaxLen;
    CursorPos := TextPos - ScrollPos + 1;
    Redraw;
  end;

  { Shift the visible field left. }
  procedure ScrollLeft;
  begin
    Dec(ScrollPos, Field div 2);
    if ScrollPos < 1 then ScrollPos := 1;
    CursorPos := TextPos - ScrollPos + 1;
    Redraw;
  end;

  { Insert a typed character. }
  procedure AddChar(Ch: Char);
  begin
    if CursorPos > Field then ScrollRight;
    Insert(Ch, Value, TextPos);
    if TextPos < Length(Value) then RedrawTail;
    Inc(TextPos);
    Inc(CursorPos);
    Echo(Ch);
  end;

begin
  if OverrideInputLength then begin
    Field := NextInputLength;
    OverrideInputLength := False;
  end;
  StartX := WhereX;
  FillChar := ' ';
  if Mode > 10 then begin
    Dec(Mode, 10);
    if DrawInputField and (Graphics = 1) then begin
      FillChar := Language.InputChar;
      WriteColor(Language.InputColor);
      Prompt(strRep(FillChar, Field));
      AnsiGotoX(StartX);
    end;
  end;
  if Mode = 8 then
    case Config.UserNameFormat of
      0: Mode := 1;
      1: Mode := 2;
      2: Mode := 7;
      3: Mode := 3;
    end;
  DrawInputField := True;
  AllowArrow := (Mode in [1..3, 7]) and (Graphics > 0);
  Value := S;
  TextPos := Length(Value) + 1;
  ScrollPos := TextPos - Field;
  if ScrollPos < 1 then ScrollPos := 1;
  CursorPos := TextPos - ScrollPos + 1;
  Echo(Copy(Value, ScrollPos, Field));
  while True do begin
    Ch := BBSReadKey;
    if IsArrow then
      case Ch of
        #71: if TextPos > 1 then begin
               TextPos := 1;
               ScrollPos := 1;
               CursorPos := 1;
               Redraw;
             end;
        #75: if TextPos > 1 then begin
               if CursorPos = 1 then ScrollLeft;
               Dec(TextPos);
               Dec(CursorPos);
               if CursorPos < 1 then CursorPos := 1;
               AnsiGotoX(WhereX - 1);
             end;
        #77: if TextPos < Length(Value) + 1 then begin
               if (CursorPos = Field) and (TextPos < Length(Value)) then ScrollRight;
               Inc(CursorPos);
               Inc(TextPos);
               AnsiGotoX(WhereX + 1);
             end;
        #79: begin
               TextPos := Length(Value) + 1;
               ScrollPos := TextPos - Field;
               if ScrollPos < 1 then ScrollPos := 1;
               CursorPos := TextPos - ScrollPos + 1;
               Redraw;
             end;
        #83: if (TextPos <= Length(Value)) and (Length(Value) > 0) then begin
               Delete(Value, TextPos, 1);
               RedrawTail;
             end;
      end
    else
      case Ch of
        #8: if TextPos > 1 then begin
              Dec(TextPos);
              Delete(Value, TextPos, 1);
              if CursorPos = 1 then ScrollLeft
              else if TextPos = Length(Value) + 1 then begin
                Prompt(#8 + FillChar + #8);
                Dec(CursorPos);
              end else begin
                PutChar(#8);
                Dec(CursorPos);
                RedrawTail;
              end;
            end;
        #13: goto EnterPressed;
        #25: begin
               Value := '';
               TextPos := 1;
               ScrollPos := 1;
               CursorPos := 1;
               Redraw;
             end;
        #32..#254: if Length(Value) < MaxLen then
          case Mode of
            1: AddChar(Ch);
            2: AddChar(UpCase(Ch));
            3: begin
                 if (CursorPos = 1) or (Value[TextPos - 1] = ' ') then Ch := UpCase(Ch)
                 else Ch := LoCase(Ch);
                 AddChar(Ch);
               end;
            4: if (Ch > '/') and (Ch < ':') then
                 case TextPos of
                   4, 8: begin
                           AddChar('-');
                           AddChar(Ch);
                         end;
                   3, 7: begin
                           AddChar(Ch);
                           AddChar('-');
                         end;
                   else AddChar(Ch);
                 end;
            5: if (Ch > '/') and (Ch < ':') then
                 case TextPos of
                   2, 5: begin
                           AddChar(Ch);
                           AddChar('/');
                         end;
                   3, 6: begin
                           AddChar('/');
                           AddChar(Ch);
                         end;
                   else AddChar(Ch);
                 end;
            6: AddChar(UpCase(Ch));
            7: AddChar(LoCase(Ch));
          end;
      end;
  end;
EnterPressed:
  WritePrompt('|16|CR');
  case Mode of
    3: Value := strTitle(Value);
    5: case CurrentUser.DateOrder of
         2: Value := Copy(Value, 4, 2) + '/' + Copy(Value, 1, 2) + '/' + Copy(Value, 7, 2);
         3: Value := Copy(Value, 7, 2) + '/' + Copy(Value, 4, 2) + '/' + Copy(Value, 1, 2);
       end;
  end;
  AllowArrow := False;
  ReadInput := Value;
end;

{ Edit the input buffer. }
function EditInput(X, Y, MaxLen, Width, Mode: Byte; S: String): String;
begin
  if Graphics = 0 then WritePrompt('|CR: ') else AnsiGotoXY(X, Y);
  EditInput := ReadInput(MaxLen, Width, Mode, S);
end;

{ Check whether the file exists. }
function FileExist(const Name: String): Boolean;
assembler;
asm
  push ds
  lds si, Name
  xor ah, ah
  lodsb
  xchg bx, ax
  mov byte ptr [bx+si], 0
  mov dx, si
  mov ax, $4300
  int $21
  mov al, 0
  jc @@done
  inc ax
@@done:
  pop ds
end;

{ Copy a file to a new path. }
function FileCopy(SourceName, DestName: String): Boolean;
var
  SourceFile, DestFile: File;  { Stream for SourceName, Stream for DestName }
  BytesRead, BytesWritten: Word;  { Input byte count, Block transfer data }
  Buffer: array[1..4096] of Byte;  { I/O buffer }
begin
  FileCopy := False;
  Assign(SourceFile, SourceName);
  {$I-}
  Reset(SourceFile, 1);
  {$I+}
  if IOResult <> 0 then Exit;
  Assign(DestFile, DestName);
  {$I-}
  Rewrite(DestFile, 1);
  {$I+}
  if IOResult <> 0 then Exit;
  repeat
    BlockRead(SourceFile, Buffer, SizeOf(Buffer), BytesRead);
    BlockWrite(DestFile, Buffer, BytesRead, BytesWritten);
  until (BytesRead = 0) or (BytesRead <> BytesWritten);
  Close(SourceFile);
  Close(DestFile);
  if BytesRead = BytesWritten then FileCopy := True;
end;

{ Remove a file from disk. }
function FileErase(Name: String): Boolean;
var
  F: File;  { Stream for Name }
begin
  Assign(F, Name);
  SetFAttr(F, Archive);
  {$I-}
  Erase(F);
  {$I+}
  FileErase := IOResult = 0;
end;

{ Clean the working directory. }
procedure DirClean(Path: DirectoryPath);
var
  Entry: SearchRec;  { DOS directory search result }
begin
  FindFirst(Path + '*.*', Archive, Entry);
  while DosError = 0 do begin
    if FileErase(Path + Entry.Name) then;
    FindNext(Entry);
  end;
end;

{ Check that the directory exists. }
function DirExists(Dir: DirectoryPath): Boolean;
var
  F: File;  { Stream for Dir }
  Attr: Word;  { Display or file attributes }
begin
  while Dir[Length(Dir)] = '\' do Dec(Dir[0]);
  Dir := Dir + '\.';
  Assign(F, Dir);
  GetFAttr(F, Attr);
  DirExists := (Attr and Directory) = Directory;
end;

{ Normalize the trailing path separator. }
function DirSlash(S: String): String;
begin
  while S[Length(S)] = '\' do Dec(S[0]);
  if (not DirExists(S)) and ReadYesNo('|CR|12Directory doesn''t exist.  Create? |11', True) then begin
    {$I-}
    MkDir(S);
    {$I+}
    if IOResult <> 0 then WritePrompt('|CR|14Error creating directory!|CR|PA');
  end;
  DirSlash := S + '\';
end;

{ Wrap text at the line width. }
procedure WrapLine(var Current, Next);
var
  I: Byte;
begin
  String(Next) := '';
  if Pos(' ', String(Current)) = 0 then Exit;
  for I := Length(String(Current)) downto 1 do
    if String(Current)[I] = ' ' then begin
      String(Next) := Copy(String(Current), Succ(I), Length(String(Current)));
      Delete(String(Current), I, Length(String(Current)));
      Break;
    end;
end;

{ Read the current DOS date. }
function CurDateDos: LongInt;
var
  DT: DateTime;  { Date and time stamp }
  Unused: Word;
  Stamp: LongInt;  { Argument to PackTime }
begin
  GetTime(DT.Hour, DT.Min, DT.Sec, Unused);
  GetDate(DT.Year, DT.Month, DT.Day, Unused);
  PackTime(DT, Stamp);
  CurDateDos := Stamp;
end;

{ Run a command through the DOS shell. }
function ShellDOS(Cmd: String): Integer;
var
  ExitCode: Integer;  { Result of Spawn }
  Args: String;  { Argument to Spawn }
  Image: ^ScreenImage;  { Argument to SaveScreen }
begin
  if UserNumber <> -1 then begin
    Reset(UserFile);
    Seek(UserFile, UserNumber - 1);
    Write(UserFile, CurrentUser);
    Close(UserFile);
  end;
  if not LocalMode then begin
    Com^.PurgeInput;
    Com^.DeinitPort;
  end;
  New(Image);
  SaveScreen(Image^);
  Window(1, 1, 80, 25);
  TextAttr := 7;
  ClrScr;
  if Cmd = '' then Args := ''
  else Args := '/C' + Cmd;
  Cmd := GetEnv('COMSPEC');
  Init_Spawno(Config.SystemPath, swap_all, 20, 0);
  ExitCode := Spawn(Cmd, Args, 0);
  if UserNumber <> -1 then begin
    Reset(UserFile);
    Seek(UserFile, UserNumber - 1);
    Read(UserFile, CurrentUser);
    Close(UserFile);
  end;
  if not LocalMode then begin
    if Com^.InitPort(Modem.ComPort, Modem.BaudRate) then;
    Com^.PurgeInput;
    Com^.PurgeOutput;
  end;
  ChDir(Copy(Config.SystemPath, 1, Pred(Length(Config.SystemPath))));
  RestoreScreen(Image^);
  Dispose(Image);
  UpdateStatusLine(StatusPointer, '');
  SessionTimeout := TimerSeconds;
  ShellDOS := ExitCode;
end;

{ Evaluate the access condition for this caller. }
function CheckACS(S: PasswordText): Boolean;
var
  Test: Char;
  Argument: String[20];  { Expression operand }
  Pending: Boolean;  { Unprocessed input }
  Expr: String[22];  { Access expression }
  NewTest: Boolean;  { New test flag }
  I, OpenPos, ClosePos: Byte;  { Parenthesis positions }
  LeftValue, RightValue: Char;  { Comparison operands }
  Group: String[22];  { Group text }
  Scratch: String[22]; { Reserved slot in the original stack frame. }

  { Test one access condition. }
  procedure EvaluateTest;
  label Done;
  var
    Passed: Boolean;  { Condition satisfied }
  begin
    Passed := False;
    case Test of
      'A': Passed := UserAge >= strS2I(Argument);
      'E': case Argument[1] of
             '1': Passed := Graphics = 1;
             '0': Passed := Graphics = 0;
           end;
      'F': Passed := Argument[1] in CurrentUser.Flags;
      'G': if SkipBaseACS then begin
             NewTest := True;
             Pending := False;
             Argument := '';
             goto Done;
           end else
             Passed := strS2I(Argument) = CurrentUser.LastMBase;
      'H': Passed := strS2I(Argument) < strS2I(Copy(TimeDos2Str(CurDateDos, False), 1, 2));
      'N': Passed := strS2I(Argument) = NodeNumber;
      'O': case Argument[1] of
             'K': Passed := CmdResult;
           end;
      'S': Passed := strS2I(Argument) <= CurrentUser.Security;
      'T': Passed := TimeLeft > strS2I(Argument);
      'Z': if SkipBaseACS then begin
             Pending := False;
             NewTest := True;
             Argument := '';
             goto Done;
           end else
             Passed := strS2I(Argument) = CurrentUser.LastFBase;
    end;
    if Passed then Expr := Expr + '^' else Expr := Expr + '%';
    Pending := False;
    NewTest := True;
    Argument := '';
  Done:
  end;

begin
  Argument := '';
  Expr := '';
  Pending := False;
  S := strUpper(S);
  NewTest := True;
  for I := 1 to Length(S) do
    if S[I] in ['!', '%', '&', '(', ')', '^', '|'] then begin
      if Pending then EvaluateTest;
      Expr := Expr + S[I];
    end else if (S[I] in ['A', 'E'..'H', 'N', 'O', 'S', 'T', 'Z']) and
                (NewTest or Pending) then begin
      if Pending then EvaluateTest;
      Test := S[I];
      if NewTest then NewTest := False;
    end else begin
      Argument := Argument + S[I];
      Pending := True;
      if I = Length(S) then EvaluateTest;
    end;
  Expr := '(' + Expr + ')';
  while Pos('&', Expr) <> 0 do Delete(Expr, Pos('&', Expr), 1);
  while Pos('(', Expr) <> 0 do begin
    ClosePos := 1;
    while (Expr[ClosePos] <> ')') and (ClosePos <= Length(Expr)) do begin
      if Expr[ClosePos] = '(' then OpenPos := ClosePos;
      Inc(ClosePos);
    end;
    Group := Copy(Expr, OpenPos + 1, ClosePos - OpenPos - 1);
    while Pos('!', Group) <> 0 do begin
      I := Pos('!', Group) + 1;
      if Group[I] = '^' then Group[I] := '%'
      else if Group[I] = '%' then Group[I] := '^';
      Delete(Group, I - 1, 1);
    end;
    while Pos('|', Group) <> 0 do begin
      I := Pos('|', Group) - 1;
      LeftValue := Group[I];
      RightValue := Group[I + 2];
      if (LeftValue in ['%', '^']) and (RightValue in ['%', '^']) then begin
        Delete(Group, I, 3);
        if (LeftValue = '^') or (RightValue = '^') then Insert('^', Group, I)
        else Insert('%', Group, I);
      end else
        Delete(Group, I + 1, 1);
    end;
    while Pos('%%', Group) <> 0 do Delete(Group, Pos('%%', Group), 1);
    while Pos('^^', Group) <> 0 do Delete(Group, Pos('^^', Group), 1);
    while Pos('%^', Group) <> 0 do Delete(Group, Pos('%^', Group) + 1, 1);
    while Pos('^%', Group) <> 0 do Delete(Group, Pos('^%', Group), 1);
    Delete(Expr, OpenPos, ClosePos - OpenPos + 1);
    Insert(Group, Expr, OpenPos);
  end;
  CheckACS := Pos('%', Expr) = 0;
end;

{ Read the timer in seconds. }
function TimerSeconds: LongInt;
var
  Hour, Minute, Second, Hundredth: Word;  { Clock fields }
begin
  GetTime(Hour, Minute, Second, Hundredth);
  TimerSeconds := Hour * 3600 + Minute * 60 + Second;
end;

{ Read the timer in minutes. }
function TimerMinutes: Integer;
assembler;
asm
  mov ax, $2C00
  int $21
  mov dx, cx
  shr dx, 8
  mov ax, 60
  mul dx
  and cx, $FF
  add ax, cx
end;

{ Adjust the session time allowance. }
procedure SetTimeLeft(Mins: Integer);
begin
  SessionStartMinute := TimerMinutes;
  SessionEndMinute := SessionStartMinute + Mins;
  TimeLimitActive := True;
end;

{ Compute elapsed call minutes. }
function SessionMinutes: Integer;
begin
  if TimerMinutes < SessionStartMinute then begin
    Dec(SessionStartMinute, 1440);
    Dec(SessionEndMinute, 1440);
  end;
  SessionMinutes := TimerMinutes - SessionStartMinute;
end;
{ Return the caller's remaining time. }
function TimeLeft: Integer;
begin
  if not TimeLimitActive then TimeLeft := 0
  else begin
    if TimerMinutes < SessionStartMinute then begin
      Dec(SessionStartMinute, 1440);
      Dec(SessionEndMinute, 1440);
    end;
    TimeLeft := SessionEndMinute - TimerMinutes;
  end;
end;

{ Compute minutes until a target time. }
function MinutesUntil(Time: Integer): Integer;
begin
  if TimerMinutes < Time then
    MinutesUntil := Time - TimerMinutes
  else if TimerMinutes > Time then
    MinutesUntil := 1440 - TimerMinutes + Time
  else begin
    if not NextEvent.Active then Exit;
    if DateDos2Str(NextEvent.LastRan, 1) = DateDos2Str(CurDateDos, 1) then
    begin
      MinutesUntil := 1440;
      Exit;
    end;
    if NextEvent.Forced or Unknown003A then begin
      Unknown0004 := True;
      if (not LocalMode) and Com^.Carrier then begin
        WriteMCI(GetPrompt(137));
        SetEditorStatus('User disconnected for system event');
      end;
      SetEditorStatus('Event: ' + NextEvent.Name);
      Halt(NextEvent.ErrLevel);
    end else
      Unknown0005 := True;
  end;
end;
end.
