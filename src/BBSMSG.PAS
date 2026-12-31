{ Message reading, posting and offline mail. }
unit BBSMSG;

{$F+,G+,S-,O+}

interface


type
  QwkIndexRec = packed array[0..4] of Byte;




procedure ToggleNewScan(QWK: Boolean);
procedure MessageGroupChange(N: Word; SelectFirst: Boolean);
procedure ChangeArea(S: String);
function ReadMessages(C: Char): Boolean;
procedure PostMessage(A: Boolean; S: String);
procedure CheckEMail;
procedure MessageNewScan(S: String);
procedure DownloadQWK;
procedure UploadREP;
procedure SetMessageScan;
procedure GetMessageScan;
function ListMessageAreas(Compress: Boolean): Word;
procedure ReplyToMessage(Email: Boolean);
procedure EditMessage;
procedure WriteQwkControl;
procedure QwkIndex(Value: Real; var Entry: QwkIndexRec);
function WriteQwkArea: LongInt;

implementation

uses MCommon, MStrings, Records, BBSUser, BBSFile, MsgAbs, MsgSqu, MsgJam, BBSGen, Crt;

var
  MsgBase: PMsgBaseABS;  { Active message base }
  QwkMessageCount, QwkAreaCount: Integer;  { Messages exported to QWK, Areas exported to QWK }

procedure AppendMessageText(var Msg: PMsgBaseABS; Lines: Byte); forward;
procedure AssignMessageData(var Msg: PMsgBaseABS); forward;


{$I-}
{ Append text to the outgoing message. }
procedure AppendMessageText(var Msg: PMsgBaseABS; Lines: Byte);
var
  SignatureFile: File;  { Stream for Config.DataPath }
  Text: String;  { Text to display }
  Line: Byte;  { Current line }
begin
  for Line := 1 to Lines do
    Msg^.DoStringLn(MessageState.Lines[Line]);
  if (CurrentUser.Unknown292[292] <> 0) and (CurrentUser.SigLength > 0) then begin
    Assign(SignatureFile, Config.DataPath + 'AUTOSIG.DAT');
    Reset(SignatureFile, 1);
    Seek(SignatureFile, CurrentUser.SigOffset);
    Msg^.DoStringLn('');
    for Line := 1 to CurrentUser.SigLength do begin
      BlockRead(SignatureFile, Text[0], 1);
      BlockRead(SignatureFile, Text[1], Ord(Text[0]));
      Msg^.DoStringLn(Text);
    end;
    Close(SignatureFile);
  end;
  if MBase.NetType > 0 then begin
    Msg^.DoStringLn(#13'--- Mystic BBS v1.05/DOS');
    Msg^.DoStringLn(' * Origin: ' + MBase.Origin + ' (' +
                    strAddr2Str(Config.NetAddress[MBase.NetAddr]) + ')');
  end;
end;
{$I+}

{ Populate the outgoing message header. }
procedure AssignMessageData(var Msg: PMsgBaseABS);
begin
  Msg^.StartNewMsg;
  if MBase.UseReal then Msg^.SetFrom(CurrentUser.RealName)
  else Msg^.SetFrom(CurrentUser.Handle);
  Msg^.SetLocal(True);
  if MBase.NetType > 0 then begin
    if MBase.NetType = 3 then Msg^.SetMailType(mmtNetMail)
    else Msg^.SetMailType(mmtEchoMail);
    Msg^.SetOrig(Config.NetAddress[MBase.NetAddr]);
    case MBase.NetType of
      1, 3: if ExitLevel > 5 then ExitLevel := 7 else ExitLevel := 5;
      2: if ExitLevel = 5 then ExitLevel := 7 else ExitLevel := 6;
    end;
  end else Msg^.SetMailType(mmtNormal);
  Msg^.SetPriv(MBase.PostType = 1);
  Msg^.SetDate(DateDos2Str(CurDateDos, 1));
  Msg^.SetTime(TimeDos2Str(CurDateDos, False));
end;

{ Save message scan settings. }
procedure SetMessageScan;
var
  Count: Integer;  { Number of entries }
  Defaults: MessageScanRec;  { Message scan preferences }
begin
  Defaults.NewScan := MBase.DefNScan;
  Defaults.QwkScan := MBase.DefQScan;
  Assign(MScanFile, Config.MsgsPath + MBase.FileName + '.SCN');
  {$I-}
  Reset(MScanFile);
  {$I+}
  if IOResult <> 0 then Rewrite(MScanFile);
  if FileSize(MScanFile) < UserNumber - 1 then begin
    Seek(MScanFile, FileSize(MScanFile));
    for Count := FileSize(MScanFile) to UserNumber - 1 do
      Write(MScanFile, Defaults);
  end;
  Seek(MScanFile, UserNumber - 1);
  Write(MScanFile, MScan);
  Close(MScanFile);
end;

{ Load message scan settings. }
procedure GetMessageScan;
begin
  MScan.NewScan := MBase.DefNScan;
  MScan.QwkScan := MBase.DefQScan;
  Assign(MScanFile, Config.MsgsPath + MBase.FileName + '.SCN');
  {$I-}
  Reset(MScanFile);
  {$I+}
  if IOResult <> 0 then Exit;
  if FileSize(MScanFile) >= UserNumber then begin
    Seek(MScanFile, UserNumber - 1);
    Read(MScanFile, MScan);
  end;
  Close(MScanFile);
end;

{ Select areas for new-message scans. }
procedure ToggleNewScan(QWK: Boolean);
var
  Total: Integer;  { Running total }
  Old: MBaseRec;  { Message area settings }
  Temp: String[11];
  Index, First, Last: Word;  { Current entry number, Range boundary }

  { Show areas and their scan settings. }
  procedure ListBases;
  begin
    PausePosition := 1;
    AllowPause := True;
    if QWK then WriteMCI(GetPrompt(90)) else WriteMCI(GetPrompt(91));
    WriteMCI(GetPrompt(92));
    Total := 0;
    Reset(MBaseFile);
    while not Eof(MBaseFile) do begin
      Read(MBaseFile, MBase);
      if CheckACS(MBase.ListACS) then begin
        Inc(Total);
        PromptInfo[1] := strI2S(Total);
        PromptInfo[2] := MBase.Name;
        GetMessageScan;
        if (MScan.NewScan and not QWK) or (MScan.QwkScan and QWK) then
          PromptInfo[3] := 'Yes'
        else
          PromptInfo[3] := 'No';
        WritePrompt(GetPrompt(93));
        if (Total mod 2 = 0) and (Total > 0) then WriteLine('');
      end;
      if Eof(MBaseFile) and (Total mod 2 <> 0) then WriteLine('');
      if (PausePosition = CurrentUser.ScreenLength) and AllowPause then
        case MorePrompt of
          'N': Break;
          'C': AllowPause := False;
        end;
    end;
  end;

  { Change scan participation for one area. }
  procedure ToggleBase(Target: Word);
  var
    Accessible: Word;  { Caller has access }
  begin
    Accessible := 0;
    Reset(MBaseFile);
    repeat
      Read(MBaseFile, MBase);
      if CheckACS(MBase.ListACS) then Inc(Accessible);
      if Target = Accessible then Break;
    until False;
    GetMessageScan;
    PromptInfo[1] := MBase.Name;
    if QWK then begin
      MScan.QwkScan := not MScan.QwkScan;
      if not MScan.QwkScan then WriteMCI(GetPrompt(96)) else WriteMCI(GetPrompt(97));
    end else begin
      MScan.NewScan := not MScan.NewScan;
      if not MScan.NewScan then WriteMCI(GetPrompt(98)) else WriteMCI(GetPrompt(99));
    end;
    SetMessageScan;
  end;

begin
  Old := MBase;
  ListBases;
  if Total = 0 then begin
    WriteMCI(GetPrompt(94));
    MBase := Old;
    Exit;
  end;
  repeat
    WritePrompt(GetPrompt(95));
    Temp := ReadInput(11, 11, 12, '');
    if Temp = 'Q' then Break;
    if Temp = '?' then ListBases
    else begin
      if Pos('-', Temp) > 0 then begin
        First := strS2I(Copy(Temp, 1, Pos('-', Temp) - 1));
        Last := strS2I(Copy(Temp, Pos('-', Temp) + 1, Length(Temp)));
      end else begin
        First := strS2I(Temp);
        Last := First;
      end;
      for Index := First to Last do
        if (Index > 0) and (Index <= Total) then ToggleBase(Index);
    end;
  until False;
  Close(MBaseFile);
  MBase := Old;
end;

{ Change the active message group. }
procedure MessageGroupChange(N: Word; SelectFirst: Boolean);
var
  Selected, Total: Word;  { Result of strS2I, Running total }
  SavedGroup: GroupRec;  { Area group }
  Area: MBaseRec;  { Message area settings }
  SavedIndex, AreaCount: Word;  { Saved CurrentUser.LastMBase, Argument to strI2S }
begin
  SavedGroup := MessageGroup;
  Reset(MessageGroupFile);
  if (N > 0) and (N <= FileSize(MessageGroupFile)) then begin
    Seek(MessageGroupFile, Pred(N));
    Read(MessageGroupFile, MessageGroup);
    if CheckACS(MessageGroup.ACS) then begin
      CurrentUser.LastMBase := FilePos(MessageGroupFile);
      ShowScreen('GROUP' + strI2S(N));
    end else
      MessageGroup := SavedGroup;
    Close(MessageGroupFile);
    if SelectFirst then begin
      CurrentUser.LastMGroup := 1;
      ChangeArea('+');
    end;
  end else begin
    WriteMCI(GetPrompt(174));
    SavedIndex := CurrentUser.LastMBase;
    Total := 0;
    while not Eof(MessageGroupFile) do begin
      Read(MessageGroupFile, MessageGroup);
      if CheckACS(MessageGroup.ACS) then begin
        AreaCount := 0;
        CurrentUser.LastMBase := FilePos(MessageGroupFile);
        Reset(MBaseFile);
        Read(MBaseFile, Area);
        while not Eof(MBaseFile) do begin
          Read(MBaseFile, Area);
          if CheckACS(Area.ListACS) then Inc(AreaCount);
        end;
        Close(MBaseFile);
        Inc(Total);
        PromptInfo[1] := strI2S(Total);
        PromptInfo[2] := MessageGroup.Name;
        PromptInfo[3] := strI2S(AreaCount);
        WriteMCI(GetPrompt(175));
      end;
    end;
    CurrentUser.LastMBase := SavedIndex;
    if Total = 0 then WriteMCI(GetPrompt(176))
    else begin
      WritePrompt(GetPrompt(177));
      Selected := strS2I(ReadInput(5, 5, 11, ''));
      if (Selected > 0) and (Selected <= Total) then begin
        Total := 0;
        Reset(MessageGroupFile);
        repeat
          Read(MessageGroupFile, MessageGroup);
          if CheckACS(MessageGroup.ACS) then Inc(Total);
          if Selected = Total then Break;
        until False;
        CurrentUser.LastMBase := FilePos(MessageGroupFile);
        ShowScreen('GROUP' + strI2S(CurrentUser.LastMBase));
        CurrentUser.LastMGroup := 1;
        ChangeArea('+');
      end else
        MessageGroup := SavedGroup;
    end;
    Close(MessageGroupFile);
  end;
end;

{ List accessible message areas. }
function ListMessageAreas(Compress: Boolean): Word;
var
  Total, Listed: Word;  { Running total, Entries displayed }
begin
  Reset(MBaseFile);
  PausePosition := 1;
  AllowPause := True;
  Total := 0;
  Listed := 0;
  while not Eof(MBaseFile) do begin
    Read(MBaseFile, MBase);
    if CheckACS(MBase.ListACS) then begin
      Inc(Listed);
      if Listed = 1 then WriteMCI(GetPrompt(100));
      if Compress then Inc(Total) else Total := FilePos(MBaseFile);
      PromptInfo[1] := strI2S(Total);
      PromptInfo[2] := MBase.Name;
      case MBase.BaseFormat of
        0: MsgBase := New(PMsgBaseJAM, Init);
        1: MsgBase := New(PMsgBaseSquish, Init);
      end;
      MsgBase^.SetMsgPath(MBase.Path + MBase.FileName);
      PromptInfo[3] := '0';
      if MsgBase^.OpenMsgBase then begin
        PromptInfo[3] := strI2S(MsgBase^.NumberOfMsgs);
        MsgBase^.CloseMsgBase;
      end;
      Dispose(MsgBase, Done);
      WritePrompt(GetPrompt(101));
      if (Listed mod Config.MColumns = 0) and (Listed > 0) then WriteLine('');
    end;
    if Eof(MBaseFile) and (Listed mod Config.MColumns <> 0) then WriteLine('');
    if (PausePosition = CurrentUser.ScreenLength) and AllowPause then
      case MorePrompt of
        'N': Break;
        'C': AllowPause := False;
      end;
  end;
  Close(MBaseFile);
  ListMessageAreas := Total;
end;

{ Switch message areas. }
procedure ChangeArea(S: String);
var
  Count, Total: Word;  { Number of entries, Running total }
  Old: MBaseRec;  { Message area settings }
  Pick: String[5];  { Menu selection }

  { Verify the area password. }
  function CheckPassword: Boolean;
  begin
    CheckPassword := True;
    if MBase.Password <> '' then
      if not AskPassword(GetPrompt(103), 0, MBase.Password) then begin
        WriteMCI(GetPrompt(67));
        MBase := Old;
        Close(MBaseFile);
        CheckPassword := False;
        Exit;
      end;
  end;

begin
  Old := MBase;
  if S = '+' then begin
    Reset(MBaseFile);
    {$I-}
    Seek(MBaseFile, CurrentUser.LastMGroup);
    {$I+}
    if IOResult <> 0 then begin
      Close(MBaseFile);
      Exit;
    end;
    while not Eof(MBaseFile) do begin
      Read(MBaseFile, MBase);
      if CheckACS(MBase.ListACS) then begin
        if not CheckPassword then Exit;
        CurrentUser.LastMGroup := FilePos(MBaseFile);
        Close(MBaseFile);
        Exit;
      end;
    end;
    Close(MBaseFile);
    MBase := Old;
    Exit;
  end;
  if S = '-' then begin
    Reset(MBaseFile);
    {$I-}
    Seek(MBaseFile, CurrentUser.LastMGroup);
    {$I+}
    if IOResult <> 0 then begin
      Close(MBaseFile);
      Exit;
    end;
    while FilePos(MBaseFile) > 1 do begin
      Seek(MBaseFile, FilePos(MBaseFile) - 2);
      Read(MBaseFile, MBase);
      if CheckACS(MBase.ListACS) then begin
        if not CheckPassword then Exit;
        CurrentUser.LastMGroup := FilePos(MBaseFile);
        Close(MBaseFile);
        Exit;
      end;
    end;
    Close(MBaseFile);
    MBase := Old;
    Exit;
  end;
  Count := strS2I(S);
  if Count > 0 then begin
    Inc(Count);
    Reset(MBaseFile);
    if Count <= FileSize(MBaseFile) then begin
      Seek(MBaseFile, Pred(Count));
      Read(MBaseFile, MBase);
      if CheckACS(MBase.ListACS) then begin
        if not CheckPassword then Exit;
        CurrentUser.LastMGroup := FilePos(MBaseFile);
      end else
        MBase := Old;
    end;
    Close(MBaseFile);
    Exit;
  end;
  Total := ListMessageAreas(Config.MCompress);
  if Total = 0 then begin
    WriteMCI(GetPrompt(94));
    MBase := Old;
    Exit;
  end;
  repeat
    WritePrompt(GetPrompt(102));
    Pick := ReadInput(5, 5, 12, '');
    if Pick = '?' then Total := ListMessageAreas(Config.FCompress)
    else Break;
  until False;
  Count := strS2I(Pick);
  if (Count > 0) and (Count <= Total) then begin
    Reset(MBaseFile);
    if not Config.MCompress then begin
      Seek(MBaseFile, Pred(Count));
      Read(MBaseFile, MBase);
      if not CheckACS(MBase.ListACS) then begin
        MBase := Old;
        Close(MBaseFile);
        Exit;
      end;
    end else begin
      Total := 0;
      repeat
        Read(MBaseFile, MBase);
        if CheckACS(MBase.ListACS) then Inc(Total);
        if Count = Total then Break;
      until False;
    end;
    if not CheckPassword then Exit;
    CurrentUser.LastMGroup := FilePos(MBaseFile);
    Close(MBaseFile);
    Exit;
  end;
  MBase := Old;
end;

{ Compose a reply to the current message. }
procedure ReplyToMessage(Email: Boolean);
var
  Recipient: String[30];  { Intended caller }
  Subject: String[60];  { Message subject }
  Address: EchoAddrRec;  { Street address }
  OutMsg: PMsgBaseABS;  { Argument to AssignMessageData }
  Initials: String[2];  { Author initials for quotes }
  Quote: String[80];  { Result of ReadInput }
  QuoteFile: Text;  { Stream for TempPath }
  Reserved, Lines: Byte; { original stack slot before Lines }
begin
  if not CheckACS(MBase.PostACS) then begin
    WriteMCI(GetPrompt(105));
    Exit;
  end;
  SetNodeAction(GetPrompt(349));
  WritePrompt(GetPrompt(119));
  Recipient := ReadInput(30, 30, 18, MsgBase^.GetFrom);
  if Recipient = '' then Exit;
  if MBase.NetType = 3 then begin
    WritePrompt(GetPrompt(342));
    MsgBase^.GetOrig(Address);
    Quote := ReadInput(20, 20, 12, strAddr2Str(Address));
    if not strStr2Addr(Quote, Address) then Exit;
  end;
  Subject := MsgBase^.GetSubj;
  if Pos('Re:', Subject) = 0 then Subject := 'Re: ' + Subject;
  WritePrompt(GetPrompt(120));
  Subject := ReadInput(60, 60, 11, Subject);
  if Subject = '' then Exit;
  Assign(QuoteFile, TempPath + 'MSGTMP');
  {$I-}
  Rewrite(QuoteFile);
  {$I+}
  if IOResult = 0 then begin
    Quote := MsgBase^.GetFrom;
    Initials := Quote[1];
    if Pos(' ', Quote) > 0 then
      Initials := Initials + Quote[Succ(Pos(' ', Quote))];
    WriteLn(QuoteFile, 'On ' + MsgBase^.GetDate + ', ' + Quote + ' said...');
    WriteLn(QuoteFile, '');
    Lines := 0;
    MsgBase^.MsgTxtStartUp;
    while not MsgBase^.EOM and (Lines < 198) do begin
      Inc(Lines);
      Quote := MsgBase^.GetString(79);
      WriteLn(QuoteFile, Initials + '> ' + Copy(Quote, 1, 74));
    end;
    Close(QuoteFile);
  end;
  Lines := 0;
  PromptInfo[1] := MsgBase^.GetFrom;
  PromptInfo[2] := Subject;
  if Editor(Lines, 78, 200, False, False) then begin
    WritePrompt(GetPrompt(107));
    case MBase.BaseFormat of
      0: OutMsg := New(PMsgBaseJAM, Init);
      1: OutMsg := New(PMsgBaseSquish, Init);
    end;
    OutMsg^.SetMsgPath(MBase.Path + MBase.FileName);
    if not OutMsg^.OpenMsgBase then Exit;
    AssignMessageData(OutMsg);
    if MBase.NetType = 2 then OutMsg^.SetTo('All')
    else OutMsg^.SetTo(MsgBase^.GetFrom);
    OutMsg^.SetSubj(Subject);
    OutMsg^.SetRefer(MsgBase^.GetMsgNum);
    AppendMessageText(OutMsg, Lines);
    if OutMsg^.WriteMsg <> 0 then begin end;
    OutMsg^.CloseMsgBase;
    if MsgBase^.GetSeeAlso = 0 then MsgBase^.SetSeeAlso(OutMsg^.GetMsgNum);
    MsgBase^.ReWriteHdr;
    if Email then begin
      SetEditorStatus('Sent Email to ' + OutMsg^.GetTo);
      Inc(CurrentUser.Emails);
    end else begin
      SetEditorStatus('Posted #' + strI2S(OutMsg^.GetMsgNum) + ': "' +
                      Subject + '" to ' + MBase.Name);
      Inc(CurrentUser.Posts);
    end;
    Dispose(OutMsg, Done);
    WriteMCI(GetPrompt(122));
  end else
    WriteMCI(GetPrompt(109));
  if FileErase(TempPath + 'MSGTMP') then begin end;
end;

{ Edit a stored message. }
procedure EditMessage;
var
  Index, Lines: Byte;  { Current entry number, Display line count }
  Recipient: String;  { Intended caller }
  Reserved: String;  { Reserved space }
  UserName: String30 absolute Recipient;  { Account name }
  Address: EchoAddrRec;  { Street address }

  { Read the message body. }
  procedure ReadText;
  begin
    MsgBase^.MsgTxtStartUp;
    Lines := 1;
    while not MsgBase^.EOM and (Lines < 200) do begin
      MessageState.Lines[Lines] := MsgBase^.GetString(79);
      Inc(Lines);
    end;
  end;

begin
  ReadText;
  repeat
    PromptInfo[1] := MsgBase^.GetTo;
    PromptInfo[2] := MsgBase^.GetSubj;
    if MBase.NetType = 3 then begin
      MsgBase^.GetDest(Address);
      PromptInfo[1] := PromptInfo[1] + ' (' + strAddr2Str(Address) + ')';
    end;
    WritePrompt(GetPrompt(296));
    case ReadChoice('ABQ!', True) of
      'A': begin
             WritePrompt(GetPrompt(297));
             if MBase.NetType = 3 then begin
               Recipient := ReadInput(30, 30, 11, MsgBase^.GetTo);
               WritePrompt(GetPrompt(298));
               if strStr2Addr(ReadInput(20, 20, 12, strAddr2Str(Address)), Address) then begin
                 MsgBase^.SetTo(Recipient);
                 MsgBase^.SetDest(Address);
               end;
             end else if MBase.PostType = 1 then begin
               Recipient := ReadInput(30, 30, 11, MsgBase^.GetTo);
               if SearchUser(UserName, MBase.UseReal) then
                 MsgBase^.SetTo(Recipient);
             end else
               MsgBase^.SetTo(ReadInput(30, 30, 11, MsgBase^.GetTo));
           end;
      'B': begin
             WritePrompt(GetPrompt(299));
             MsgBase^.SetSubj(ReadInput(50, 50, 11, MsgBase^.GetSubj));
           end;
      '!': if not Editor(Lines, 78, 200, False, False) then ReadText;
      'Q': begin
             if ReadYesNo(GetPrompt(300), False) then begin
               MsgBase^.EditMsgInit;
               for Index := 1 to Lines do MsgBase^.DoStringLn(MessageState.Lines[Index]);
               MsgBase^.EditMsgSave;
             end;
             Break;
           end;
    end;
  until False;
end;

{ Display messages and handle reader commands. }
function ReadMessages(C: Char): Boolean;
var
  Personal: Boolean;  { Addressed to the caller }
  Reserved: Word;  { Reserved space }
  Line: String;  { Current line }
  QuotePos: Byte;  { Quote buffer position }
  LastRead: LongInt;  { Last message read }
  HelpFile: String[8];  { Help file text }
  Finished: Boolean;  { Processing complete }
  Target: LongInt;  { Requested message number }
  Address: EchoAddrRec;  { Street address }
  ExportFile: Text;  { Working text stream }

  { Match a name against the signed-in caller. }
  function IsCurrentUser(Name: String): Boolean;
  begin
    Name := strUpper(Name);
    IsCurrentUser := (strUpper(CurrentUser.RealName) = Name) or
                     (strUpper(CurrentUser.Handle) = Name);
  end;

  { Locate the requested message. }
  function FindMessage(Here, Reverse: Boolean): Boolean;
  begin
    FindMessage := False;
    if not Here then
      if Reverse then MsgBase^.SeekPrior else MsgBase^.SeekNext;
    while MsgBase^.SeekFound do begin
      MsgBase^.MsgStartUp;
      if Personal then begin
        if C = 'E' then begin
          if IsCurrentUser(MsgBase^.GetTo) then begin
            FindMessage := True;
            Exit;
          end;
        end else begin
          if IsCurrentUser(MsgBase^.GetFrom) or IsCurrentUser(MsgBase^.GetTo) then begin
            FindMessage := True;
            Exit;
          end;
        end;
      end else begin
        FindMessage := True;
        Exit;
      end;
      if Reverse then MsgBase^.SeekPrior else MsgBase^.SeekNext;
    end;
  end;

  { Display the message header. }
  procedure ShowHeader;
  begin
    PausePosition := 1;
    ShowScreen(MBase.Header);
    if MenuListing then begin
      WriteMCI('|CL|03From : |14|$R40|&1 |03Msg #    : |14|&5 |03of |14|&6');
      WriteMCI('|03To   : |10|$R40|&2 |03Refer to : |10|&7');
      WriteMCI('|03Subj : |12|$R40|&3 |03See Also : |12|&8');
      WriteMCI('|03Date : |11|$R40|&4 |03Status   : |13|&9');
      WriteMCI('|03Base : |14|MB|CR');
    end;
    WriteColor(MBase.ColText);
  end;

begin
  if MBase.FileName = '' then begin
    WriteMCI(GetPrompt(110));
    Exit;
  end;
  if not CheckACS(MBase.ReadACS) then begin
    WriteMCI(GetPrompt(111));
    Exit;
  end;
  if not (C in ['E'..'G', 'N', 'P', 'Y']) then begin
    WritePrompt(GetPrompt(112));
    C := ReadChoice('FNYQ', True);
    if C = 'Q' then Exit;
  end;
  case MBase.BaseFormat of
    0: MsgBase := New(PMsgBaseJAM, Init);
    1: MsgBase := New(PMsgBaseSquish, Init);
  end;
  MsgBase^.SetMsgPath(MBase.Path + MBase.FileName);
  if not MsgBase^.OpenMsgBase then begin
    if C = 'E' then WriteMCI(GetPrompt(113))
    else if not (C in ['G', 'P']) then WriteMCI(GetPrompt(114));
    Dispose(MsgBase, Done);
    Exit;
  end;
  Personal := (MBase.PostType = 1) or (C = 'Y') or (C = 'P');
  LastRead := MsgBase^.GetLastRead(UserNumber);
  Target := 1;
  if C = 'F' then begin
    PromptInfo[1] := strI2S(MsgBase^.GetHighMsgNum);
    WritePrompt(GetPrompt(338));
    Target := strS2I(ReadInput(6, 6, 12, ''));
  end;
  if C in ['E'..'F', 'Y'] then MsgBase^.SeekFirst(Target)
  else MsgBase^.SeekFirst(LastRead + 1);
  if FindMessage(True, False) then
    repeat
      SetNodeAction(GetPrompt(348));
      Unknown0008 := True;
      if MsgBase^.GetMsgNum > LastRead then LastRead := MsgBase^.GetMsgNum;
      PromptInfo[1] := MsgBase^.GetFrom;
      if MBase.NetType = 3 then begin
        MsgBase^.GetOrig(Address);
        PromptInfo[1] := PromptInfo[1] + ' (' + strAddr2Str(Address) + ')';
      end;
      PromptInfo[2] := MsgBase^.GetTo;
      if MBase.NetType = 3 then begin
        MsgBase^.GetDest(Address);
        PromptInfo[2] := PromptInfo[2] + ' (' + strAddr2Str(Address) + ')';
      end;
      PromptInfo[3] := MsgBase^.GetSubj;
      PromptInfo[4] := MsgBase^.GetDate + ' ' + MsgBase^.GetTime;
      PromptInfo[5] := strI2S(MsgBase^.GetMsgNum);
      PromptInfo[6] := strI2S(MsgBase^.GetHighMsgNum);
      PromptInfo[7] := strI2S(MsgBase^.GetRefer);
      PromptInfo[8] := strI2S(MsgBase^.GetSeeAlso);
      if MsgBase^.IsLocal then PromptInfo[9] := 'Local'
      else PromptInfo[9] := 'Echo';
      if MsgBase^.IsPriv then PromptInfo[9] := PromptInfo[9] + ' Private';
      if MsgBase^.IsSent then PromptInfo[9] := PromptInfo[9] + ' Sent';
      AllowPause := True;
      ShowHeader;
      MsgBase^.MsgTxtStartUp;
      while not MsgBase^.EOM do begin
        Line := MsgBase^.GetString(79);
        QuotePos := Pos('>', Line);
        if (QuotePos > 0) and (QuotePos < 5) then begin
          WriteColor(MBase.ColQuote);
          WriteMCI(Line);
          WriteColor(MBase.ColText);
        end else if Copy(Line, 1, 4) = '--- ' then begin
          WriteColor(MBase.ColTear);
          WriteMCI(Line);
          WriteColor(MBase.ColText);
        end else if Copy(Line, 1, 2) = ' *' then begin
          WriteColor(MBase.ColOrigin);
          WriteMCI(Line);
          WriteColor(MBase.ColText);
        end else
          WriteMCI(Line);
        if (PausePosition = CurrentUser.ScreenLength) and AllowPause then begin
          case MorePrompt of
            'N': Break;
            'C': AllowPause := False;
          end;
          if Config.MShowHeader then ShowHeader;
        end;
      end;
      AllowPause := False;
      Finished := False;
      repeat
        CheckNodeMessages;
        PromptInfo[1] := strI2S(MsgBase^.GetMsgNum);
        PromptInfo[2] := strI2S(MsgBase^.GetHighMsgNum);
        if C = 'E' then begin
          WritePrompt(GetPrompt(115));
          Line := 'ADJNPQRX'#13;
        end else if CheckACS(MBase.SysopACS) or IsCurrentUser(MsgBase^.GetFrom) then begin
          HelpFile := 'READSHLP';
          Line := 'ADEGHIJNPQRTX[]?'#13;
          WritePrompt(GetPrompt(213));
        end else begin
          HelpFile := 'READHLP';
          Line := 'AGHIJNPQRTX[]?'#13;
          WritePrompt(GetPrompt(116));
        end;
        Line := ReadChoice(Line, True);
        case Line[1] of
          'A': Break;
          'D': if ReadYesNo(GetPrompt(117), True) then begin
                 MsgBase^.DeleteMsg;
                 if not FindMessage(False, False) then Finished := True;
                 Break;
               end;
          'E': begin
                 EditMessage;
                 Break;
               end;
          'G': begin
                 Finished := True;
                 Break;
               end;
          'I': begin
                 MsgBase^.SetLastRead(UserNumber, MsgBase^.GetHighMsgNum);
                 MsgBase^.CloseMsgBase;
                 Dispose(MsgBase, Done);
                 Exit;
               end;
          'J': begin
                 WritePrompt(GetPrompt(334));
                 Target := strS2I(ReadInput(9, 9, 12, ''));
                 if (Target > 0) and (MsgBase^.GetHighMsgNum >= Target) then begin
                   MsgBase^.SeekFirst(Target);
                   if FindMessage(True, False) then Break;
                 end;
               end;
          #13, 'N', 'P': begin
                 Finished := not FindMessage(False, Line[1] = 'P');
                 Break;
               end;
          'Q': begin
                 if C <> 'E' then MsgBase^.SetLastRead(UserNumber, LastRead);
                 MsgBase^.CloseMsgBase;
                 Dispose(MsgBase, Done);
                 ReadMessages := False;
                 Exit;
               end;
          'R': begin
                 ReplyToMessage(C = 'E');
                 Break;
               end;
          'T': begin
                 PromptInfo[1] := MBase.Name;
                 GetMessageScan;
                 if MScan.NewScan then begin
                   WriteMCI(GetPrompt(98));
                   MScan.NewScan := False;
                 end else begin
                   WriteMCI(GetPrompt(99));
                   MScan.NewScan := True;
                 end;
                 SetMessageScan;
               end;
          'X': begin
                 if LocalMode then begin
                   WritePrompt(GetPrompt(363));
                   Line := ReadInput(40, 40, 12, '');
                 end else begin
                   WritePrompt(GetPrompt(326));
                   Line := TempPath + ReadInput(8, 8, 12, '');
                 end;
                 PromptInfo[1] := Line;
                 if Line <> '' then begin
                   Assign(ExportFile, Line);
                   {$I-}
                   Rewrite(ExportFile);
                   {$I+}
                   if IOResult = 0 then begin
                     WriteLn(ExportFile, 'From: ' + MsgBase^.GetFrom);
                     WriteLn(ExportFile, '  To: ' + MsgBase^.GetTo);
                     WriteLn(ExportFile, 'Subj: ' + MsgBase^.GetSubj);
                     WriteLn(ExportFile, 'Date: ' + MsgBase^.GetDate + ' ' + MsgBase^.GetTime);
                     WriteLn(ExportFile, 'Base: ' + MBase.Name);
                     WriteLn(ExportFile, '');
                     MsgBase^.MsgTxtStartUp;
                     while not MsgBase^.EOM do begin
                       Line := MsgBase^.GetString(79);
                       WriteLn(ExportFile, Line);
                     end;
                     Close(ExportFile);
                     WriteMCI(GetPrompt(327));
                     if not LocalMode then begin
                       ShowScreen(Line);
                       if FileErase(Line) then begin end;
                     end;
                   end;
                 end;
               end;
          '?': ShowScreen(HelpFile);
          '[': if MsgBase^.GetRefer > 0 then begin
                 MsgBase^.SeekFirst(MsgBase^.GetRefer);
                 MsgBase^.MsgStartUp;
                 Break;
               end else WriteMCI(GetPrompt(128));
          ']': if MsgBase^.GetSeeAlso > 0 then begin
                 MsgBase^.SeekFirst(MsgBase^.GetSeeAlso);
                 MsgBase^.MsgStartUp;
                 Break;
               end else WriteMCI(GetPrompt(199));
        end;
      until False;
    until Finished;
  if not (C in ['G', 'P']) then WriteMCI(GetPrompt(118));
  if not (C in ['E', 'P']) then MsgBase^.SetLastRead(UserNumber, LastRead);
  MsgBase^.CloseMsgBase;
  Dispose(MsgBase, Done);
  ReadMessages := True;
end;

{ Post a message to the current area. }
procedure PostMessage(A: Boolean; S: String);
var
  Recipient: String30;  { Intended caller }
  Subject: String[60];  { Message subject }
  Address: String[20];  { Street address }
  Dest: EchoAddrRec;  { Destination address }
  Reserved, Lines: Byte; { original stack slot before Lines }
  Forced: Boolean;  { Force event during a call }
  Old: MBaseRec;  { Message area settings }
begin
  Old := MBase;
  Forced := False;
  if A then begin
    Reset(MBaseFile);
    Read(MBaseFile, MBase);
    Close(MBaseFile);
  end;
  if MBase.Name = '' then begin
    WriteMCI(GetPrompt(110));
    MBase := Old;
    Exit;
  end;
  if not CheckACS(MBase.PostACS) then begin
    WriteMCI(GetPrompt(105));
    MBase := Old;
    Exit;
  end;
  SetNodeAction(GetPrompt(349));
  if MBase.NetType = 2 then Recipient := 'All'
  else if MBase.NetType = 3 then begin
    WritePrompt(GetPrompt(119));
    Recipient := ReadInput(30, 30, 18, '');
    WritePrompt(GetPrompt(342));
    Address := ReadInput(20, 20, 12, '');
    if not strStr2Addr(Address, Dest) then Recipient := '';
  end else if MBase.PostType = 1 then begin
    if S = '' then begin
      WritePrompt(GetPrompt(119));
      Recipient := ReadInput(30, 30, 18, '');
      if not SearchUser(Recipient, MBase.UseReal) then Recipient := '';
    end else begin
      if Pos('/F', strUpper(S)) > 0 then begin
        Forced := True;
        Delete(S, Pos('/F', strUpper(S)), 2);
      end;
      if strUpper(S) = 'SYSOP' then S := Config.SysopName;
      Recipient := S;
    end;
    if FindUser(Recipient, False) then begin
      PromptInfo[1] := Recipient;
      WriteMCI(GetPrompt(108));
    end else
      Recipient := '';
  end else begin
    WritePrompt(GetPrompt(119));
    Recipient := ReadInput(30, 30, 18, 'All');
  end;
  if Recipient = '' then begin
    MBase := Old;
    Exit;
  end;
  repeat
    WritePrompt(GetPrompt(120));
    Subject := ReadInput(60, 60, 11, '');
    if Subject = '' then
      if Forced then WritePrompt(GetPrompt(307))
      else begin
        MBase := Old;
        Exit;
      end;
  until Subject <> '';
  Lines := 0;
  PromptInfo[1] := Recipient;
  PromptInfo[2] := Subject;
  if Editor(Lines, 78, 200, False, Forced) then begin
    WritePrompt(GetPrompt(107));
    case MBase.BaseFormat of
      0: MsgBase := New(PMsgBaseJAM, Init);
      1: MsgBase := New(PMsgBaseSquish, Init);
    end;
    MsgBase^.SetMsgPath(MBase.Path + MBase.FileName);
    if not MsgBase^.OpenMsgBase then begin
      if not MsgBase^.CreateMsgBase(MBase.MaxMsgs, MBase.MaxAge) then begin
        Dispose(MsgBase, Done);
        MBase := Old;
        Exit;
      end else if not MsgBase^.OpenMsgBase then begin
        Dispose(MsgBase, Done);
        MBase := Old;
        Exit;
      end;
    end;
    AssignMessageData(MsgBase);
    MsgBase^.SetTo(Recipient);
    MsgBase^.SetSubj(Subject);
    if MBase.NetType = 3 then begin
      MsgBase^.SetOrig(Config.NetAddress[MBase.NetAddr]);
      MsgBase^.SetDest(Dest);
      MsgBase^.SetCrash(Config.NetCrash);
      MsgBase^.SetHold(Config.NetHold);
      MsgBase^.SetKillSent(Config.NetKillSent);
    end;
    AppendMessageText(MsgBase, Lines);
    if MsgBase^.WriteMsg <> 0 then begin end;
    MsgBase^.CloseMsgBase;
    if A then begin
      SetEditorStatus('Sent Email to ' + Recipient);
      Inc(CurrentUser.Emails);
    end else begin
      SetEditorStatus('Posted #' + strI2S(MsgBase^.GetMsgNum) + ': "' +
                      Subject + '" to ' + MBase.Name);
      Inc(CurrentUser.Posts);
    end;
    Dispose(MsgBase, Done);
    WriteMCI(GetPrompt(122));
  end else
    WriteMCI(GetPrompt(109));
  MBase := Old;
end;

{ Check for personal mail. }
procedure CheckEMail;
var
  Old: MBaseRec;  { Message area settings }
  Total: Integer;  { Running total }
begin
  WritePrompt(GetPrompt(123));
  Old := MBase;
  Reset(MBaseFile);
  Read(MBaseFile, MBase);
  Close(MBaseFile);
  case MBase.BaseFormat of
    0: MsgBase := New(PMsgBaseJAM, Init);
    1: MsgBase := New(PMsgBaseSquish, Init);
  end;
  MsgBase^.SetMsgPath(MBase.Path + MBase.FileName);
  if not MsgBase^.OpenMsgBase then begin
    WriteMCI(GetPrompt(124));
    Dispose(MsgBase, Done);
    MBase := Old;
    Exit;
  end;
  Total := 0;
  MsgBase^.YoursFirst(CurrentUser.RealName, CurrentUser.Handle);
  if MsgBase^.YoursFound then begin
    WriteMCI(GetPrompt(125));
    Total := 0;
    while MsgBase^.YoursFound do begin
      MsgBase^.MsgStartUp;
      Inc(Total);
      PromptInfo[1] := strI2S(Total);
      PromptInfo[2] := MsgBase^.GetFrom;
      PromptInfo[3] := MsgBase^.GetSubj;
      PromptInfo[4] := MsgBase^.GetDate;
      WriteMCI(GetPrompt(126));
      MsgBase^.YoursNext;
    end;
    if ReadYesNo(GetPrompt(127), True) then begin
      MsgBase^.CloseMsgBase;
      Dispose(MsgBase, Done);
      if ReadMessages('E') then begin end;
      MBase := Old;
      Exit;
    end;
  end else
    WriteMCI(GetPrompt(124));
  MsgBase^.CloseMsgBase;
  Dispose(MsgBase, Done);
  MBase := Old;
end;

{ Scan areas for unread messages. }
procedure MessageNewScan(S: String);
var
  Old: MBaseRec;  { Message area settings }
  Mode: Char;  { Access mode }
begin
  Old := MBase;
  Reset(MBaseFile);
  if Pos('/P', S) > 0 then begin
    Mode := 'P';
    SetEditorStatus('Scan for personal messages');
  end else begin
    Read(MBaseFile, MBase);
    Mode := 'G';
    SetEditorStatus('Scan for new messages');
  end;
  SkipBaseACS := Pos('/G', S) > 0;
  WriteLine('');
  while not Eof(MBaseFile) do begin
    Read(MBaseFile, MBase);
    Unknown0008 := False;
    if CheckACS(MBase.ReadACS) then begin
      GetMessageScan;
      if MScan.NewScan then begin
        Backspace(WhereX, True);
        WritePrompt(GetPrompt(130));
        if not ReadMessages(Mode) then begin
          WriteLine('');
          Break;
        end;
        if Unknown0008 then WriteLine('');
      end;
    end;
  end;
  if not Unknown0008 then WriteMCI('|CR');
  WritePrompt(GetPrompt(131));
  Close(MBaseFile);
  SkipBaseACS := False;
  MBase := Old;
end;

{ Write the QWK control file. }
procedure WriteQwkControl;
var
  Control: Text;  { Stream for TempPath }
begin
  Assign(Control, TempPath + 'CONTROL.DAT');
  Rewrite(Control);
  WriteLn(Control, Config.BBSName);
  WriteLn(Control, '');
  WriteLn(Control, '');
  WriteLn(Control, Config.SysopName);
  WriteLn(Control, '0,' + Config.QWKBBSID);
  WriteLn(Control, DateDos2Str(CurDateDos, 1), ',', TimeDos2Str(CurDateDos, False));
  WriteLn(Control, strUpper(CurrentUser.Handle));
  WriteLn(Control, '');
  WriteLn(Control, '0');
  WriteLn(Control, QwkMessageCount);
  WriteLn(Control, Pred(QwkAreaCount));
  Reset(MBaseFile);
  Read(MBaseFile, MBase);
  while not Eof(MBaseFile) do begin
    Read(MBaseFile, MBase);
    if CheckACS(MBase.ReadACS) then begin
      GetMessageScan;
      if MScan.QwkScan then begin
        WriteLn(Control, MBase.Index);
        WriteLn(Control, MBase.QWKName);
      end;
    end;
  end;
  WriteLn(Control, Config.QWKWelcome);
  WriteLn(Control, Config.QWKNews);
  WriteLn(Control, Config.QWKGoodbye);
  Close(Control);
end;

{ Build a QWK index entry. }
procedure QwkIndex(Value: Real; var Entry: QwkIndexRec);
var
  Bytes: array[0..5] of Byte absolute Value;  { Data to copy }
begin
  Entry[3] := Bytes[0];
  Move(Bytes[3], Entry, 3);
end;

{ Export one area to the packet. }
function WriteQwkArea: LongInt;
label NextMessage;
var
  Packet: File;  { Stream for TempPath }
  IndexFile: file of QwkIndexRec;  { File of qwk index records }
  IndexEntry: QwkIndexRec;  { Record for index entry }
  Header: packed record  { Header data }
    case Boolean of
      False: (Data: packed array[0..127] of Char);  { False value, Payload bytes }
      True: (Prefix: packed array[0..122] of Char; Conference: Integer);  { Argument to Backspace, Leading packet bytes, Offline conference number }
  end;
  Buffer: String;  { I/O buffer }
  Total: Integer;  { Running total }
  Column: Byte;  { Screen column }
  C: Char;
  Reserved: Word;  { Reserved space }
  LastMsg: LongInt;  { Argument to SeekFirst }
begin
  Inc(QwkAreaCount);
  Total := 0;
  case MBase.BaseFormat of
    0: MsgBase := New(PMsgBaseJAM, Init);
    1: MsgBase := New(PMsgBaseSquish, Init);
  end;
  MsgBase^.SetMsgPath(MBase.Path + MBase.FileName);
  if not MsgBase^.OpenMsgBase then begin
    Dispose(MsgBase, Done);
    Exit;
  end;
  WritePrompt(GetPrompt(231));
  Assign(Packet, TempPath + 'MESSAGES.DAT');
  Reset(Packet, 1);
  Seek(Packet, FileSize(Packet));
  Assign(IndexFile, TempPath + strPadL(strI2S(MBase.Index), 3, '0') + '.NDX');
  Rewrite(IndexFile);
  LastMsg := MsgBase^.GetLastRead(UserNumber) + 1;
  MsgBase^.SeekFirst(LastMsg);
  NextMessage:
  while MsgBase^.SeekFound do begin
    if ((Config.QWKMaxBase > 0) and (Total = Config.QWKMaxBase)) or
       ((Config.QWKMaxPacket > 0) and (QwkMessageCount = Config.QWKMaxPacket)) then Break;
    FillChar(Header, 128, ' ');
    MsgBase^.MsgStartUp;
    if MsgBase^.IsPriv and (MsgBase^.GetTo <> CurrentUser.RealName) and
       (MsgBase^.GetTo <> CurrentUser.Handle) then begin
      MsgBase^.SeekNext;
      goto NextMessage;
    end;
    Inc(Total);
    Inc(QwkMessageCount);
    LastMsg := MsgBase^.GetMsgNum;
    Buffer := strPadR(strUpper(MsgBase^.GetFrom), 25, ' ');
    Move(Buffer[1], Header.Data[46], 25);
    Buffer := strPadR(strUpper(MsgBase^.GetTo), 25, ' ');
    Move(Buffer[1], Header.Data[21], 25);
    Buffer := strPadR(MsgBase^.GetSubj, 25, ' ');
    Move(Buffer[1], Header.Data[71], 25);
    Buffer := MsgBase^.GetDate;
    Move(Buffer[1], Header.Data[8], 8);
    Buffer := MsgBase^.GetTime;
    Move(Buffer[1], Header.Data[16], 5);
    Buffer := strPadR(strI2S(MsgBase^.GetMsgNum), 7, ' ');
    Move(Buffer[1], Header.Data[1], 7);
    Buffer := strPadR(strI2S(MsgBase^.GetRefer), 8, ' ');
    Move(Buffer[1], Header.Data[108], 8);
    Header.Data[122] := #225;
    Header.Conference := MBase.Index;
    Header.Data[0] := ' ';
    MsgBase^.MsgTxtStartUp;
    Buffer := strI2S(MsgBase^.GetTextLen div 128 + 2);
    Move(Buffer[1], Header.Data[116], 6);
    QwkIndex(FileSize(Packet) div 128 + 1, IndexEntry);
    Write(IndexFile, IndexEntry);
    BlockWrite(Packet, Header, 128);
    Column := 0;
    while not MsgBase^.EOM do begin
      C := MsgBase^.GetChar;
      if (C = #13) or (C = #10) then C := #227;
      BlockWrite(Packet, C, 1);
      Inc(Column);
      if Column = 128 then Column := 0;
    end;
    if Column < 128 then begin
      Buffer := strRep(' ', 128 - Column);
      BlockWrite(Packet, Buffer[1], Length(Buffer));
    end;
    MsgBase^.SeekNext;
  end;
  Close(Packet);
  Close(IndexFile);
  PromptInfo[1] := strI2S(MBase.Index);
  PromptInfo[2] := MBase.Name;
  PromptInfo[3] := MBase.QWKName;
  PromptInfo[4] := strI2S(MsgBase^.NumberOfMsgs);
  PromptInfo[5] := strI2S(Total);
  MsgBase^.CloseMsgBase;
  Dispose(MsgBase, Done);
  Backspace(WhereX, True);
  WriteMCI(GetPrompt(232));
  WriteQwkArea := LastMsg;
end;

{ Import offline replies. }
procedure UploadREP;
var
  Packet: File;  { Stream for TempPath }
  Old: MBaseRec;  { Message area settings }
  Header: array[0..127] of Char;  { Header data }
  Buffer: String[128];  { I/O buffer }
  Block, Index, Blocks, Reserved: Byte;  { Loop index, Current entry number, Size in blocks, Reserved space }
begin
  if LocalMode then
    ExecuteArchive(Config.QWKPath + Config.QWKBBSID + '.REP', CurrentUser.Archive, '*.*', 2)
  else begin
    if SelectProtocol(False) then begin
      ExecuteProtocol(TempPath + Config.QWKBBSID + '.REP', True);
      if not dszSearch(Config.QWKBBSID + '.REP', True) then begin
        PromptInfo[1] := Config.QWKBBSID + '.REP';
        WriteMCI(GetPrompt(84));
        Exit;
      end;
    end;
    ExecuteArchive(TempPath + Config.QWKBBSID + '.REP', CurrentUser.Archive, '*.*', 2);
  end;
  Assign(Packet, TempPath + Config.QWKBBSID + '.MSG');
  {$I-}
  Reset(Packet, 1);
  {$I+}
  if IOResult <> 0 then begin
    WritePrompt(GetPrompt(238));
    Exit;
  end;
  BlockRead(Packet, Buffer[1], 128);
  Buffer[0] := #128;
  if Pos(Config.QWKBBSID, Buffer) = 0 then begin
    WriteMCI(GetPrompt(239));
    Close(Packet);
    Exit;
  end;
  WriteMCI(GetPrompt(240));
  Old := MBase;
  while not Eof(Packet) do begin
    BlockRead(Packet, Header, 128);
    Move(Header[1], Buffer[1], 7);
    Buffer[0] := #7;
    Reset(MBaseFile);
    while not Eof(MBaseFile) do begin
      Read(MBaseFile, MBase);
      if strS2I(Buffer) = MBase.Index then begin
        case MBase.BaseFormat of
          0: MsgBase := New(PMsgBaseJAM, Init);
          1: MsgBase := New(PMsgBaseSquish, Init);
        end;
        MsgBase^.SetMsgPath(MBase.Path + MBase.FileName);
        if MsgBase^.OpenMsgBase then begin
          AssignMessageData(MsgBase);
          Buffer[0] := #25;
          Move(Header[21], Buffer[1], 25);
          MsgBase^.SetTo(strStripR(strTitle(Buffer), ' '));
          Move(Header[71], Buffer[1], 25);
          MsgBase^.SetSubj(strStripR(Buffer, ' '));
          Move(Header[108], Buffer[1], 6);
          Buffer[0] := #6;
          MsgBase^.SetRefer(strS2I(strStripR(Buffer, ' ')));
          Move(Header[116], Buffer[1], 6);
          Blocks := strS2I(Buffer) - 1;
          for Block := 1 to Blocks do begin
            BlockRead(Packet, Buffer[1], 128);
            Buffer[0] := #128;
            Buffer := strStripR(Buffer, ' ');
            for Index := 1 to Length(Buffer) do begin
              if Buffer[Index] = #227 then Buffer[Index] := #13;
              MsgBase^.DoChar(Buffer[Index]);
            end;
          end;
          if MBase.NetType > 0 then begin
            MsgBase^.DoStringLn(#13'--- Mystic BBS v1.05/DOS');
            MsgBase^.DoStringLn(' * Origin: ' + MBase.Origin + ' (' +
                                strAddr2Str(Config.NetAddress[MBase.NetAddr]) + ')');
          end;
          if MsgBase^.WriteMsg <> 0 then begin end;
          MsgBase^.CloseMsgBase;
        end;
        Dispose(MsgBase, Done);
        Break;
      end;
    end;
    Close(MBaseFile);
  end;
  Close(Packet);
  DirClean(TempPath);
  MBase := Old;
end;

{ Build an offline mail packet. }
procedure DownloadQWK;
type
  LastReadRec = packed record
    Area: Word;  { +0x00 Area number }
    MsgNum: LongInt;  { +0x02 Message number }
  end;
var
  Old: MBaseRec;  { +0x06 Message area settings }
  Packet: File;  { Stream for TempPath }
  FileName: String;  { File name }
  LastRead: LastReadRec;  { Last message read }
  Pointers: file of LastReadRec;  { File of last read records }
begin
  if CurrentUser.Unknown250 <> 0 then ExportFileList(True, True);
  Old := MBase;
  FileName := strPadR('Produced By Mystic BBS v1.05. Copyright (C) 1997-99 By James Coyle.  All Rights Reserved.', 128, ' ');
  Assign(Packet, TempPath + 'MESSAGES.DAT');
  Rewrite(Packet, 1);
  BlockWrite(Packet, FileName[1], 128);
  Close(Packet);
  Assign(Pointers, TempPath + 'QLR.DAT');
  Rewrite(Pointers);
  Reset(MBaseFile);
  Read(MBaseFile, MBase);
  WriteMCI(GetPrompt(230));
  QwkMessageCount := 0;
  QwkAreaCount := 0;
  while not Eof(MBaseFile) do begin
    Read(MBaseFile, MBase);
    if CheckACS(MBase.ReadACS) then begin
      GetMessageScan;
      if MScan.QwkScan then begin
        LastRead.Area := FilePos(MBaseFile);
        LastRead.MsgNum := WriteQwkArea;
        Write(Pointers, LastRead);
      end;
    end;
  end;
  WriteQwkControl;
  Close(Pointers);
  PromptInfo[1] := strI2S(QwkMessageCount);
  PromptInfo[2] := strI2S(QwkAreaCount);
  WriteMCI(GetPrompt(233));
  FileName := Config.QWKBBSID + '.QWK';
  WriteMCI(GetPrompt(234));
  if LocalMode then begin
    ExecuteArchive(Config.QWKPath + FileName, CurrentUser.Archive, TempPath + '*.*', 1);
    WriteMCI(GetPrompt(235));
  end else begin
    ExecuteArchive(TempPath + FileName, CurrentUser.Archive, TempPath + '*.*', 1);
    if SendFile(TempPath + FileName) then begin end;
  end;
  if ReadYesNo(GetPrompt(236), True) then begin
    Reset(MBaseFile);
    Reset(Pointers);
    while not Eof(Pointers) do begin
      Read(Pointers, LastRead);
      Seek(MBaseFile, Pred(LastRead.Area));
      Read(MBaseFile, MBase);
      case MBase.BaseFormat of
        0: MsgBase := New(PMsgBaseJAM, Init);
        1: MsgBase := New(PMsgBaseSquish, Init);
      end;
      MsgBase^.SetMsgPath(MBase.Path + MBase.FileName);
      if MsgBase^.OpenMsgBase then begin
        MsgBase^.SetLastRead(UserNumber, LastRead.MsgNum);
        MsgBase^.CloseMsgBase;
      end;
      Dispose(MsgBase, Done);
    end;
    Close(Pointers);
  end;
  Close(MBaseFile);
  MBase := Old;
  DirClean(TempPath);
end;

end.
