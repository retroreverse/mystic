{ Caller services, voting and node chat. }
unit BBSGEN;

{$F+,G+,S-,I-,B-,O+}

interface

uses Records;




function Editor(var Lines: Byte; MaxLen, MaxLines: Byte; TEdit, Forced: Boolean): Boolean;
procedure Upgrade_User_Level(A: Boolean; var U: UserRec; Level: Byte);
procedure View_BBS_List(A: Boolean; S: String);
procedure Add_BBS_List(S: String);
procedure AutoSig_Edit;
procedure AutoSig_View;
procedure ShowUserList(S: String);
procedure PageForSysopChat(A: Boolean);
procedure Show_Whos_Online;
procedure ShowLastCallers;
procedure Add_TimeBank;
procedure Get_TimeBank;
procedure Edit_User_Settings(N: Byte);
procedure ShowOneLiners(S: String);
procedure ShowRandomQuote;
procedure Add_Booth;
procedure Voting_Booth(A: Boolean; N: Integer);
procedure Voting_Result(N: Integer);
procedure CheckNodeMessages;
procedure Send_Node_Message(Mode: Byte; S: String; Channel: Byte);
procedure Node_Chat;

implementation

uses MCommon, MStrings, BBSMsg, BBSUser, EditFull, EditLine, Crt, SysChat, BBSMenu;

type
  BBSListRec = packed record
    cType     : Byte;  { +0x00 Connection type }
    Phone     : String[15];  { +0x01 Contact number }
    Telnet    : String[40];  { +0x11 Telnet address }
    BBSName   : String[30];  { +0x3A Board name }
    Location  : String[25];  { +0x59 Caller location }
    SysopName : String[30];  { +0x73 Operator name }
    BaudRate  : String[6];  { +0x92 Connection rate }
    Software  : String[10];  { +0x99 BBS package }
    Deleted   : Boolean;  { +0xA4 Entry marked for removal }
    AddedBy   : String[30];  { +0xA5 Contributor name }
    Verified  : LongInt;  { +0xC4 Verification status }
    Res       : Array[1..6] of Byte;  { +0xC8 Reserved space }
  End;

  OneLineRec = packed record
    Text : String[79];  { +0x00 Text to display }
    From : String[30];  { +0x50 Author name }
  End;

const
  MaxLines: Byte = 9;
  MaxLen: Byte = 75;
  MaxField: Byte = 75;

{ Invoke the selected text editor. }
function Editor(var Lines: Byte; MaxLen, MaxLines: Byte; TEdit, Forced: Boolean): Boolean;
begin
  if (Graphics > 0) and
     ((CurrentUser.EditType = 1) or
      ((CurrentUser.EditType = 2) and ReadYesNo(GetPrompt(106), True))) then
    Editor := AnsiEditor(Lines, MaxLen, MaxLines, TEdit, Forced)
  else
    Editor := LineEditor(Lines, MaxLen, MaxLines, TEdit, Forced);
end;

{ Raise the account security level. }
procedure Upgrade_User_Level(A: Boolean; var U: UserRec; Level: Byte);
var
  Flag: Char;  { +0x6F Loop index }
  NewSecurity: SecurityRec;  { +0x70 Access level settings }
begin
  Reset(SecurityFile);
  Seek(SecurityFile, Level - 1);
  Read(SecurityFile, NewSecurity);
  Close(SecurityFile);
  U.Security := Level;
  U.StartMenu := NewSecurity.StartMenu;
  U.TimeLeft := NewSecurity.TimeLimit;
  for Flag := 'A' to 'Z' do
    if Flag in NewSecurity.UpgradeFlags then
      U.Flags := U.Flags + [Flag]
    else if NewSecurity.HardUpgrade then
      U.Flags := U.Flags - [Flag];
  if A then Security := NewSecurity;
end;

{ Edit the automatic signature. }
procedure AutoSig_Edit;
const
  MaxAutoSigOffset = $572;
var
  SignatureFile: File;  { Stream for Config.DataPath }
  Line: Byte;  { Current line }
begin
  if Config.Data[MaxAutoSigOffset] = 0 then Exit;
  Assign(SignatureFile, Config.DataPath + 'AUTOSIG.DAT');
  if CurrentUser.SigLength > 0 then begin
    Reset(SignatureFile, 1);
    Seek(SignatureFile, CurrentUser.SigOffset);
    for Line := 1 to CurrentUser.SigLength do begin
      BlockRead(SignatureFile, MessageState.Lines[Line][0], 1);
      BlockRead(SignatureFile, MessageState.Lines[Line][1],
                Ord(MessageState.Lines[Line][0]));
    end;
    Close(SignatureFile);
  end else
    Line := 0;

  if Editor(Line, 78, Config.Data[MaxAutoSigOffset], True, False) then begin
    Reset(SignatureFile, 1);
    {$I+}
    if IOResult <> 0 then Rewrite(SignatureFile, 1);
    CurrentUser.SigLength := Line;
    CurrentUser.SigOffset := FileSize(SignatureFile);
    Seek(SignatureFile, CurrentUser.SigOffset);
    for Line := 1 to Line do
      BlockWrite(SignatureFile, MessageState.Lines[Line][0],
                 Length(MessageState.Lines[Line]) + 1);
    Close(SignatureFile);
    {$I-}
  end;
end;

{$I+}
{ Display the automatic signature. }
procedure AutoSig_View;
var
  SignatureFile: File;  { Stream for Config.DataPath }
  Index: Byte;  { Current entry number }
  Line: String[80];  { Current line }
begin
  if CurrentUser.SigLength > 0 then begin
    Assign(SignatureFile, Config.DataPath + 'AUTOSIG.DAT');
    Reset(SignatureFile, 1);
    Seek(SignatureFile, CurrentUser.SigOffset);
    for Index := 1 to CurrentUser.SigLength do begin
      BlockRead(SignatureFile, Line[0], 1);
      BlockRead(SignatureFile, Line[1], Ord(Line[0]));
      WriteMCI(Line);
    end;
    Close(SignatureFile);
  end else
    WritePrompt(GetPrompt(336));
end;
{$I-}

{$I+}
{ Create a voting topic. }
procedure Add_Booth;
begin
  if not ReadYesNo(GetPrompt(275), True) then Exit;
  Reset(VoteFile);
  if FileSize(VoteFile) = 20 then begin
    Close(VoteFile);
    WritePrompt(GetPrompt(276));
    Exit;
  end;
  Close(VoteFile);
  WritePrompt(GetPrompt(277));
  Vote.Question := ReadInput(78, 78, 11, '');
  if Vote.Question = '' then Exit;
  WriteMCI(GetPrompt(278));
  for Vote.AnsNum := 1 to 15 do begin
    PromptInfo[1] := strI2S(Vote.AnsNum);
    WritePrompt(GetPrompt(279));
    Vote.Answer[Vote.AnsNum].Text := ReadInput(40, 40, 11, '');
    if Vote.Answer[Vote.AnsNum].Text = '' then begin
      Dec(Vote.AnsNum);
      Break;
    end;
    Vote.Answer[Vote.AnsNum].Votes := 0;
  end;
  if Vote.AnsNum = 0 then Exit;
  Vote.Votes := 0;
  Vote.ACS := '';
  Vote.AddACS := 's999';
  Vote.ForceACS := 's999';
  if ReadYesNo(GetPrompt(280), True) then Vote.AddACS := '';
  if ReadYesNo(GetPrompt(281), True) then begin
    Reset(VoteFile);
    Seek(VoteFile, FileSize(VoteFile));
    Write(VoteFile, Vote);
    Close(VoteFile);
  end;
end;

{ List voting topics. }
function VotingList: Byte;
var
  Total: Byte;  { Running total }
begin
  Reset(VoteFile);
  WriteMCI(GetPrompt(241));
  Total := 0;
  while not Eof(VoteFile) do begin
    Read(VoteFile, Vote);
    if CheckACS(Vote.ACS) then begin
      Inc(Total);
      PromptInfo[1] := strI2S(Total);
      PromptInfo[2] := Vote.Question;
      if CurrentUser.Vote[FilePos(VoteFile)] = 0 then
        PromptInfo[3] := '*'
      else
        PromptInfo[3] := ' ';
      WriteMCI(GetPrompt(242));
    end;
  end;
  Close(VoteFile);
  if Total = 0 then WriteMCI(GetPrompt(243));
  VotingList := Total;
end;

{ Show the ballot totals. }
procedure Voting_Result(N: Integer);
var
  Index, Selection: Byte;  { Current entry number, Highlighted item }
begin
  Reset(VoteFile);
  if (N > 0) and (N <= FileSize(VoteFile)) then begin
    Seek(VoteFile, N - 1);
    Read(VoteFile, Vote);
    Close(VoteFile);
  end else begin
    Index := VotingList;
    if Index = 0 then Exit;
    repeat
      PromptInfo[1] := strI2S(Index);
      WritePrompt(GetPrompt(263));
      Selection := strS2I(ReadInput(2, 2, 12, ''));
      if Selection = 0 then Exit;
      if Selection <= Index then Break;
    until False;
    Reset(VoteFile);
    Index := 0;
    repeat
      Read(VoteFile, Vote);
      if CheckACS(Vote.ACS) then Inc(Index);
    until Index = Selection;
    Close(VoteFile);
  end;
  PromptInfo[1] := Vote.Question;
  PromptInfo[2] := strI2S(Vote.Votes);
  WriteMCI(GetPrompt(249));
  for Index := 1 to Vote.AnsNum do begin
    PromptInfo[1] := strI2S(Index);
    PromptInfo[2] := Vote.Answer[Index].Text;
    PromptInfo[3] := strI2S(Vote.Answer[Index].Votes);
    if Vote.Votes = 0 then begin
      PromptInfo[4] := '0';
      PromptInfo[5] := '';
    end else begin
      Selection := Round(Vote.Answer[Index].Votes / Vote.Votes * 100);
      PromptInfo[4] := strI2S(Selection);
      PromptInfo[5] := strRep(#178, Selection div 5) + strRep(#176, 20 - Selection div 5);
    end;
    WriteMCI(GetPrompt(250));
  end;
  WritePrompt(GetPrompt(251));
end;

{ Offer voting and results. }
procedure Voting_Booth(A: Boolean; N: Integer);
Var
  VPos  : Byte;  { File position }
  Temp  : Byte;
  Total : Byte;  { Running total }
  Str   : String[40];
Begin

  If Not A And (N = 0) Then Begin
    Total := VotingList;
    If Total = 0 Then Exit;

    Repeat
      PromptInfo[1] := strI2S(Total);
      WritePrompt (GetPrompt(244));
      Temp := strS2I(ReadInput(2, 2, 12, ''));
      If Temp = 0 Then Exit;
      If Temp <= Total Then Break;
    Until False;

    Total := 0;
    Reset (VoteFile);
    Repeat
      Read (VoteFile, Vote);
      If CheckACS(Vote.ACS) Then Inc(Total);
    Until Total = Temp;
  End Else Begin
    Reset (VoteFile);
    If N > FileSize(VoteFile) Then Begin
      Close (VoteFile);
      Exit;
    End;
    Seek (VoteFile, N - 1);
    Read (VoteFile, Vote);
  End;

  VPos := FilePos(VoteFile);

  Repeat
    PromptInfo[1] := Vote.Question;
    WriteMCI (GetPrompt(245));
    For Temp := 1 to Vote.AnsNum Do Begin
      PromptInfo[1] := strI2S(Temp);
      PromptInfo[2] := Vote.Answer[Temp].Text;
      If CurrentUser.Vote[VPos] = Temp Then
        PromptInfo[3] := '*'
      Else
        PromptInfo[3] := ' ';
      WriteMCI (GetPrompt(246));
    End;

    If CheckACS(Vote.AddACS) and (Vote.AnsNum < 15) Then Begin
      PromptInfo[1] := strI2S(Vote.AnsNum + 1);
      PromptInfo[2] := GetPrompt(252);
      PromptInfo[3] := ' ';
      WriteMCI (GetPrompt(246));
    End;

    WritePrompt (GetPrompt(247));
    Temp := strS2I(ReadInput(2, 2, 12, ''));

    If (Vote.AnsNum < 15) and CheckACS(Vote.AddACS) and (Temp = Succ(Vote.AnsNum)) Then Begin
      WritePrompt (GetPrompt(253));
      Str := ReadInput (40, 40, 11, '');
      If Str <> '' Then Begin
        Inc (Vote.AnsNum);
        Vote.Answer[Vote.AnsNum].Text  := Str;
        Vote.Answer[Vote.AnsNum].Votes := 0;
      End;
    End;

    If (Temp > 0) and (Temp <= Vote.AnsNum) Then Begin
      If CurrentUser.Vote[VPos] <> 0 Then Begin
        Dec (Vote.Answer[CurrentUser.Vote[VPos]].Votes);
        Dec (Vote.Votes);
      End;
      Inc(Vote.Answer[Temp].Votes);
      Inc(Vote.Votes);
      CurrentUser.Vote[VPos] := Temp;

      Seek  (VoteFile, VPos - 1);
      Write (VoteFile, Vote);
      Break;
    End Else
      If A Then WritePrompt (GetPrompt(254)) Else Break;
  Until False;

  Close (VoteFile);
  If ReadYesNo (GetPrompt(248), True) Then Voting_Result(VPos);
End;

{$I-}

{$I+}
{ Display a randomly selected quotation. }
procedure ShowRandomQuote;
var
  QuoteFile: Text;  { Stream for Config.DataPath }
  Buffer: array[1..1024] of Char;  { I/O buffer }
  Total, Selected: Integer;  { Running total, Result of Random }
  Line: String;  { Current line }
begin
  Assign(QuoteFile, Config.DataPath + 'QUOTES.DAT');
  {$I-}Reset(QuoteFile);{$I+}
  if IOResult <> 0 then Exit;
  SetTextBuf(QuoteFile, Buffer);
  Total := 0;
  while not Eof(QuoteFile) do begin
    ReadLn(QuoteFile, Line);
    if Line[1] = '*' then Inc(Total);
  end;
  if Total = 0 then begin
    Close(QuoteFile);
    Exit;
  end;
  Selected := Random(Total) + 1;
  Total := 0;
  Reset(QuoteFile);
  while Total <> Selected do begin
    ReadLn(QuoteFile, Line);
    if Line[1] = '*' then Inc(Total);
  end;
  while not Eof(QuoteFile) do begin
    ReadLn(QuoteFile, Line);
    if Line[1] = '*' then Break
    else WriteMCI(Line);
  end;
  Close(QuoteFile);
end;
{$I-}

{$I+}
{ Search the BBS directory. }
Function SearchBBS (Str : String; Temp : BBSListRec) : Boolean;
Begin
  Str := strUpper(Str);

  SearchBBS := Bool_Search(Str, Temp.BBSName) or
               Bool_Search(Str, Temp.SysopName) or
               Bool_Search(Str, Temp.Software) or
               Bool_Search(Str, Temp.Telnet) or
               Bool_Search(Str, Temp.Phone) or
               Bool_Search(Str, Temp.Location);
End;

{ Add a BBS directory entry. }
procedure Add_BBS_List(S: String);
Var
  BBSFile : File of BBSListRec;  { File of bbslist records }
  BBSList : BBSListRec;  { BBS directory entry }
  Temp    : BBSListRec;  { BBS directory entry }
Begin
  If S = '' Then Exit;

  WritePrompt (GetPrompt(361));
  Case ReadChoice ('DTB', True) of
    'D' : BBSList.cType := 0;
    'T' : BBSList.cType := 1;
    'B' : BBSList.cType := 2;
  End;

  WriteLine('');

  If BBSList.cType in [0, 2] Then Begin
    WritePrompt (GetPrompt(283));
    BBSList.Phone := ReadInput(15, 15, 12, '');
    If BBSList.Phone = '' Then Exit;
  End Else
    BBSList.Phone := 'None';

  If BBSList.cType in [1, 2] Then Begin
    WritePrompt (GetPrompt(330));
    BBSList.Telnet := ReadInput(40, 40, 11, '');
    If BBSList.Telnet = '' Then Exit;
  End Else
    BBSList.Telnet := 'None';

  Assign (BBSFile, Config.DataPath + S + '.BBI');
  {$I-} Reset(BBSFile); {$I+}
  If IoResult <> 0 Then ReWrite(BBSFile);

  While Not Eof(BBSFile) Do Begin
    Read (BBSFile, Temp);

    If ((strUpper(BBSList.Phone)  = strUpper(Temp.Phone))  and (Temp.Phone  <> 'None')) or
       ((strUpper(BBSList.Telnet) = strUpper(Temp.Telnet)) and (Temp.Telnet <> 'None')) Then Begin
      WriteMCI(GetPrompt(362));
      Close (BBSFile);
      Exit;
    End;
  End;
  Close (BBSFile);

  WritePrompt (GetPrompt(284));
  BBSList.BBSName := ReadInput(30, 30, 11, '');

  WritePrompt (GetPrompt(285));
  BBSList.Location := ReadInput(25, 25, 18, '');

  WritePrompt (GetPrompt(286));
  BBSList.SysopName := ReadInput(30, 30, 11, '');

  WritePrompt (GetPrompt(287));
  BBSList.BaudRate := ReadInput(6, 6, 11, '');

  WritePrompt (GetPrompt(288));
  BBSList.Software := ReadInput(10, 10, 11, '');

  If ReadYesNo(GetPrompt(290), True) Then Begin
    BBSList.Deleted  := False;
    BBSList.AddedBy  := CurrentUser.Handle;
    BBSList.Verified := CurDateDos;

    Reset (BBSFile);
    Seek  (BBSFile, FileSize(BBSFile));
    Write (BBSFile, BBSList);
    Close (BBSFile);
  End;
End;
{$I-}

{$I+}
{ Browse the BBS directory. }
procedure View_BBS_List(A: Boolean; S: String);
Var
  BBSFile : File of BBSListRec;  { File of bbslist records }
  BBSList : BBSListRec;  { BBS directory entry }
  Name    : String[8];  { Display name }
  Str     : String;
  Search  : Boolean;  { Search flag }
Begin
  Search := False;

  If Pos(';', S) > 0 Then Begin
    Name   := Copy(S, 1, Pos(';', S) - 1);
    Search := Pos(';SEARCH', S) > 0;
  End Else
    Name := S;

  If Name = '' Then Exit;

  Assign (BBSFile, Config.DataPath + Name + '.BBI');
  {$I-} Reset(BBSFile); {$I+}
  If IoResult <> 0 Then Begin
    WriteMCI (GetPrompt(291));
    Exit;
  End;

  If Search Then Begin
    WritePrompt (GetPrompt(292));
    Str := ReadInput(30, 30, 11, '');
  End;

  PausePosition   := 1;
  AllowPause := True;

  If A Then
    WriteMCI (GetPrompt(264))
  Else
    WriteMCI (GetPrompt(260));

  While Not EOF(BBSFile) Do Begin
    Read (BBSFile, BBSList);

    If BBSList.Deleted Then Continue;

    If (Search and SearchBBS(Str, BBSList)) or Not Search Then Begin
      PromptInfo[1] := BBSList.BBSName;

      Case BBSList.cType of
        0 : Begin
              PromptInfo[3] := BBSList.Phone;
              PromptInfo[2] := 'DIALUP';
            End;
        1 : Begin
              PromptInfo[3] := BBSList.Telnet;
              PromptInfo[2] := 'TELNET';
            End;
        2 : Begin
              PromptInfo[3] := BBSList.Telnet;
              PromptInfo[2] := 'DU/TEL';
            End;
      End;

      If (BBSList.cType = 0) and A Then PromptInfo[3] := BBSList.Telnet;

      PromptInfo[4]  := BBSList.Software;
      PromptInfo[5]  := BBSList.Location;
      PromptInfo[6]  := BBSList.SysopName;
      PromptInfo[7]  := BBSList.BaudRate;
      PromptInfo[8]  := BBSList.AddedBy;
      PromptInfo[9]  := BBSList.Phone;
      PromptInfo[10] := DateDos2Str(BBSList.Verified, 0);

      If A Then Begin
        WriteMCI (GetPrompt(265));
        WritePrompt   (GetPrompt(267));
        Case ReadChoice('DQV'#13, True) of
          'D' : If CheckACS(Config.BBSListEditorACS) or (strUpper(BBSList.AddedBy) = strUpper(CurrentUser.Handle)) Then Begin
                  If ReadYesNo(GetPrompt(294), False) Then Begin
                    BBSList.Deleted := True;
                    Seek  (BBSFile, FilePos(BBSFile) - 1);
                    Write (BBSFile, BBSList);
                  End;
                End Else
                  WriteMCI (GetPrompt(295));
          'Q' : Break;
          'V' : If ReadYesNo(GetPrompt(266), False) Then Begin
                  BBSList.Verified := CurDateDos;

                  Seek  (BBSFile, FilePos(BBSFile) - 1);
                  Write (BBSFile, BBSList);
                End;
        End;
      End Else Begin
        WriteMCI (GetPrompt(261));

        If (PausePosition >= CurrentUser.ScreenLength) and (AllowPause) Then
          Case MorePrompt of
            'N' : Break;
            'C' : AllowPause := False;
          End;
      End;
    End;
  End;

  Close (BBSFile);

  If Not A Then
    WriteMCI (GetPrompt(262));
End;
{$I-}

{$I+}
{ Display caller one-liners. }
procedure ShowOneLiners(S: String);
Var
  OneLineFile : File of OneLineRec;  { File of one line records }
  OneLine     : OneLineRec;  { Record for one line }
  Str         : String;
  A           : Byte;
Begin
  A := Pos(';', S);

  If A > 0 Then Begin
    MaxLines := strS2I(Copy(S, 1, A - 1)) - 1;

    Delete (S, 1, A);
    A := Pos(';', S);

    MaxLen   := strS2I(Copy(S, 1, A - 1));
    MaxField := strS2I(Copy(S, A + 1, Length(S)));
  End;

  WriteMCI(GetPrompt(188));
  Assign (OneLineFile, Config.DataPath + 'ONELINER.DAT');
  {$I-} Reset (OneLineFile); {$I+}

  If IoResult <> 0 Then ReWrite (OneLineFile);

    While Not Eof(OneLineFile) Do Begin
      Read (OneLineFile, OneLine);

      PromptInfo[1] := OneLine.Text;
      PromptInfo[2] := OneLine.From;
      PromptInfo[3] := OneLine.From[1];

      If Pos(' ', OneLine.From) > 0 Then
        PromptInfo[3] := PromptInfo[3] + OneLine.From[Pos(' ', OneLine.From) + 1];

      WriteMCI (GetPrompt(337));
    End;

    If ReadYesNo(GetPrompt(189), False) Then Begin
      WritePrompt (GetPrompt(190));

      Str := ReadInput (MaxField, MaxLen, 11, '');

      If Str <> '' Then Begin
        If FileSize(OneLineFile) > MaxLines Then
          RecordDelete (OneLineFile, 1, SizeOf(OneLineRec));

        OneLine.Text := Str;
        OneLine.From := CurrentUser.Handle;

        Seek  (OneLineFile, FileSize(OneLineFile));
        Write (OneLineFile, OneLine);
      End;
    End;

  Close (OneLineFile);
End;
{$I-}

{ Edit account preferences. }
procedure Edit_User_Settings(N: Byte);
begin
  case N of
     1: GetAddress(True);
     2: GetCityState(True);
     3: GetZipCode(True);
     4: GetHomePhone(True);
     5: GetDataPhone(True);
     6: GetBirthDate(True);
     7: GetGender(True);
     8: GetDateFormat(True);
     9: repeat
          GetGraphics;
          if (not Language.AllowASCII and (Graphics = 0)) or
             (not Language.AllowANSI and (Graphics = 1)) then
            WriteMCI(GetPrompt(325))
          else
            Break;
        until False;
    10: GetScreenLength(True);
    11: GetPassword(True);
    12: GetRealName(True);
    13: GetAlias(True);
    14: GetLanguage;
    15: GetEditor(True);
    16: begin
          if CheckACS(Config.InvisibleACS) then Unknown0007 := not Unknown0007;
          SetNodeAction(' ');
        end;
    17: GetFileList(True);
  end;
end;

{ Deposit unused session time. }
procedure Add_TimeBank;
var
  Minutes: Integer;  { Result of strS2I }
begin
  WritePrompt(GetPrompt(172));
  Minutes := strS2I(ReadInput(4, 4, 11, ''));
  if Minutes > 0 then
    if TimeLeft - 4 > Minutes then begin
      if (Security.BankMinutes > 0) and
         (CurrentUser.TimeBank + Minutes > Security.BankMinutes) then begin
        WriteMCI(GetPrompt(209));
        Exit;
      end;
      Inc(CurrentUser.TimeBank, Minutes);
      SetTimeLeft(TimeLeft - Minutes);
    end else
      WriteMCI(GetPrompt(210));
end;

{ Withdraw banked time for this call. }
procedure Get_TimeBank;
var
  Minutes: Integer;  { Result of strS2I }
begin
  WritePrompt(GetPrompt(173));
  Minutes := strS2I(ReadInput(4, 4, 11, ''));
  if (Minutes > 0) and (Minutes <= CurrentUser.TimeBank) then begin
    Dec(CurrentUser.TimeBank, Minutes);
    SetTimeLeft(TimeLeft + Minutes);
  end;
end;

{$I+}
{ Display the caller directory. }
procedure ShowUserList(S: String);
Var
  Total    : Integer;  { Running total }
Begin
  If S = 'SEARCH' Then Begin
    WritePrompt (GetPrompt(32));
    S := ReadInput (30, 30, 12, '');
  End;

  Reset  (UserFile);

  PausePosition   := 1;
  AllowPause := True;

  WriteMCI (GetPrompt(29));

  Total := 0;

  While Not Eof(UserFile) Do Begin
    Read (UserFile, MessageState.User);

    If ufDeleted in MessageState.User.Status Then Continue;

    PromptInfo[1]  := MessageState.User.Handle;
    PromptInfo[2]  := MessageState.User.City;
    PromptInfo[3]  := DateDos2Str(MessageState.User.LastOn, 0);
    PromptInfo[4]  := MessageState.User.Gender;
    PromptInfo[5]  := strI2S(MessageState.User.Security);
    PromptInfo[6]  := MessageState.User.Address;

    If (S = '') or (Pos(S, strUpper(MessageState.User.Handle)) > 0) Then Begin
      WriteMCI (GetPrompt(30));
      Inc (Total);

      If (PausePosition >= CurrentUser.ScreenLength) and (AllowPause) Then
        Case MorePrompt of
          'N' : Break;
          'C' : AllowPause := False;
        End;
    End;
  End;

  Close (UserFile);

  PromptInfo[1] := strI2S(Total);

  WritePrompt (GetPrompt(31));
End;
{$I-}

{ Page the sysop for chat. }
procedure PageForSysopChat(A: Boolean);
var
  Reason: String;  { Reason for request }
  Count, Tone: Integer;  { Number of entries, Loop index }
begin
  if A or ((TimerMinutes >= Config.ChatStart) and (TimerMinutes <= Config.ChatEnd)) then begin
    WritePrompt(GetPrompt(23));
    Reason := ReadInput(50, 50, 11, '');
    if Reason = '' then Exit;
    SetEditorStatus('Chat Page: ' + Reason);
    WriteXY(2, 24, 'User  : ' + strPadR(CurrentUser.Handle, 53, ' ') + 'ALT-S  Split Chat', $78);
    WriteXY(2, 25, 'Reason: ' + strPadR(Reason, 53, ' ') + 'ALT-C  Line Chat', $78);
    WritePrompt(GetPrompt(24));
    for Count := 1 to 10 do begin
      WritePrompt(GetPrompt(25));
      for Tone := 0 to 6 do begin
        Sound(523);
        WaitMS(50);
        Sound(659);
        WaitMS(50);
      end;
      NoSound;
      if KeyPressed then
        if ReadKey = #0 then begin
          case ReadKey of
            #31: if Graphics = 1 then SplitChat else LineChat;
            #46: LineChat;
          end;
          Exit;
        end;
      WaitMS(1000);
    end;
  end;
  UpdateStatusLine(StatusPointer, '');
  WritePrompt(GetPrompt(28));
  if Config.ChatFeedback then
    if ReadYesNo(GetPrompt(178), False) then
      PostMessage(True, Config.SysopName);
end;

{$I+}
{ Show active callers by node. }
procedure Show_Whos_Online;
var
  Node: Byte;  { Node number }
  Chat: ChatRec;  { Chat session data }
  UnusedLocals: array[1..752] of Byte;
begin
  WriteMCI(GetPrompt(138));
  for Node := 1 to Config.MaxNodes do begin
    Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(Node) + '.DAT');
    {$I-} Reset(ChatNodeFile); {$I+}
    if IOResult = 0 then begin
      Read(ChatNodeFile, Chat);
      Close(ChatNodeFile);
      if Chat.Active then begin
        PromptInfo[1] := strI2S(Node);
        PromptInfo[2] := Chat.Name;
        PromptInfo[3] := Chat.Action;
        PromptInfo[4] := Chat.Location;
        PromptInfo[5] := Chat.Baud;
        WriteMCI(GetPrompt(139));
      end else begin
        PromptInfo[1] := strI2S(Node);
        WriteMCI(GetPrompt(268));
      end;
    end;
  end;
  WritePrompt(GetPrompt(140));
end;
{$I-}

{$I+}
{ Show recent connections. }
procedure ShowLastCallers;
begin
  WriteMCI(GetPrompt(141));
  Reset(LastCallerFile);
  while not Eof(LastCallerFile) do begin
    Read(LastCallerFile, LastCaller);
    PromptInfo[1] := LastCaller.Handle;
    PromptInfo[2] := strI2S(LastCaller.Node);
    PromptInfo[3] := LastCaller.City;
    PromptInfo[4] := DateDos2Str(LastCaller.DateTime, 0);
    PromptInfo[5] := TimeDos2Str(LastCaller.DateTime, True);
    PromptInfo[6] := LastCaller.Baud;
    PromptInfo[7] := strI2S(LastCaller.CallNum);
    PromptInfo[8] := LastCaller.Address;
    WriteMCI(GetPrompt(142));
  end;
  Close(LastCallerFile);
  WritePrompt(GetPrompt(143));
end;
{$I-}

{$I+}
{ Poll for inter-node messages. }
procedure CheckNodeMessages;
var
  Unused: Word;
begin
  Assign(ChatMessageFile, Config.SystemPath + 'TEMP' + strI2S(NodeNumber) + '\CHAT.TMP');
  FileMode := $42;
  {$I-} Reset(ChatMessageFile); {$I+}
  if IOResult <> 0 then Exit;
  while not Eof(ChatMessageFile) do begin
    Read(ChatMessageFile, ChatMessage);
    PromptInfo[1] := ChatMessage.Sender;
    PromptInfo[2] := strI2S(ChatMessage.Node);
    case ChatMessage.Mode of
      1: if LocalChat.InRoom then begin
           if ChatMessage.Channel = 0 then WriteMCI(GetPrompt(319) + ChatMessage.Text);
           if ChatMessage.Channel = CurrentRoom then WriteMCI(GetPrompt(181) + ChatMessage.Text);
         end;
      2: begin
           WriteMCI(GetPrompt(179) + ChatMessage.Text);
           WriteMCI(GetPrompt(180));
         end;
      3: begin
           WriteMCI(GetPrompt(144) + '|CR' + ChatMessage.Text);
           WritePrompt(GetPrompt(145));
         end;
      4: if LocalChat.InRoom then WriteMCI(GetPrompt(218) + ChatMessage.Text);
      5: if LocalChat.InRoom then WriteMCI('|15' + ChatMessage.Text);
    end;
  end;
  Close(ChatMessageFile);
  Erase(ChatMessageFile);
end;

{ Deliver a message to another node. }
procedure Send_Node_Message(Mode: Byte; S: String; Channel: Byte);
var
  Target, Node, First, Last: Byte;  { Requested message number, Node number, Range boundary }
  Chat: ChatRec;  { Chat session data }
  Choice: String[3];  { Menu selection }
begin
  if S = '' then begin
    repeat
      WritePrompt(GetPrompt(146));
      Choice := ReadInput(3, 3, 12, '');
      if Choice = '?' then Show_Whos_Online else Break;
    until False;
    Target := strS2I(Choice);
    if (Target < 0) or (Target > Config.MaxNodes) then begin
      WriteMCI(GetPrompt(147));
      Exit;
    end;
    First := Target;
    Last := Target;
  end else begin
    if Pos(';', S) = 0 then Exit;
    Target := strS2I(Copy(S, 1, Pos(';', S) - 1));
    Delete(S, 1, Pos(';', S));
    if Target = 0 then begin
      First := 1;
      Last := Config.MaxNodes;
      if (Mode <> 1) and (Mode <> 5) then Mode := 2;
    end else begin
      First := Target;
      Last := Target;
    end;
  end;

  for Node := First to Last do begin
    Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(Node) + '.DAT');
    FileMode := $42;
    {$I-} Reset(ChatNodeFile); {$I+}
    if IOResult = 0 then begin
      Read(ChatNodeFile, Chat);
      Close(ChatNodeFile);
      if not Chat.Active and (Target > 0) then begin
        WriteMCI(GetPrompt(147));
        Exit;
      end;
      if Chat.Active then begin
        if S = '' then begin
          PromptInfo[1] := Chat.Name;
          PromptInfo[2] := strI2S(Node);
          WriteMCI(GetPrompt(148));
          ChatMessage.Text := ReadInput(79, 79, 11, '');
        end else
          ChatMessage.Text := S;
        if ChatMessage.Text = '' then Exit;
        ChatMessage.Node := NodeNumber;
        ChatMessage.Sender := CurrentUser.Handle;
        ChatMessage.Recipient := Chat.Name;
        ChatMessage.Mode := Mode;
        ChatMessage.Channel := Channel;
        Assign(ChatMessageFile, Config.SystemPath + 'TEMP' + strI2S(Node) + '\CHAT.TMP');
        FileMode := $42;
        {$I-} Reset(ChatMessageFile); {$I+}
        if IOResult <> 0 then Rewrite(ChatMessageFile);
        Seek(ChatMessageFile, FileSize(ChatMessageFile));
        Write(ChatMessageFile, ChatMessage);
        Close(ChatMessageFile);
      end;
    end;
  end;
end;

{ Run the node chat session. }
procedure Node_Chat;
var
  Spare, Ch: Char;  { Input character }
  Line: String[79];  { Current line }
  LastPoll: LongInt;  { Previous polling time }

  { Enter the selected chat room. }
  procedure JoinRoom(Channel: Byte);
  begin
    if (Channel < 1) or (Channel > 99) then begin
      WriteMCI(GetPrompt(229));
      Exit;
    end;
    Reset(RoomFile);
    Seek(RoomFile, Channel - 1);
    Read(RoomFile, Room);
    Close(RoomFile);
    Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(NodeNumber) + '.DAT');
    Reset(ChatNodeFile);
    LocalChat.Channel := Channel;
    Write(ChatNodeFile, LocalChat);
    Close(ChatNodeFile);
    PromptInfo[1] := strI2S(Channel);
    PromptInfo[2] := Room.Name;
    WriteMCI(GetPrompt(226));
    CurrentRoom := Channel;
  end;

  { Send a private chat message. }
  procedure SendPrivate;
  var
    Node: Byte;  { Node number }
    Text: String[70];  { Text to display }
    Chat: ChatRec;  { Chat session data }
  begin
    WritePrompt(GetPrompt(237));
    Text := ReadInput(30, 30, 2, '');
    if Text = '' then Exit;
    for Node := 1 to Config.MaxNodes do begin
      Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(Node) + '.DAT');
      {$I-} Reset(ChatNodeFile); {$I+}
      if IOResult = 0 then begin
        Read(ChatNodeFile, Chat);
        Close(ChatNodeFile);
        if strUpper(Chat.Name) = Text then begin
          WritePrompt(GetPrompt(282));
          Text := ReadInput(70, 70, 11, '');
          if Text <> '' then Send_Node_Message(4, strI2S(Node) + ';' + Text, 0);
          Exit;
        end;
      end;
    end;
    WriteMCI(GetPrompt(156));
  end;

  { List participants in this room. }
  procedure ShowRoomUsers;
  var
    Node: Byte;  { Node number }
    Chat: ChatRec;  { Chat session data }
  begin
    PromptInfo[1] := strI2S(CurrentRoom);
    PromptInfo[2] := Room.Name;
    WriteMCI(GetPrompt(310));
    for Node := 1 to Config.MaxNodes do begin
      Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(Node) + '.DAT');
      {$I-} Reset(ChatNodeFile); {$I+}
      if IOResult = 0 then begin
        Read(ChatNodeFile, Chat);
        Close(ChatNodeFile);
        if Chat.InRoom and (CurrentRoom = Chat.Channel) then begin
          PromptInfo[1] := Chat.Name;
          WriteMCI(GetPrompt(311));
        end;
      end;
    end;
    WriteLine('');
  end;

  { List participants across rooms. }
  procedure ShowAllRoomUsers;
  var
    Node: Byte;  { Node number }
    Chat: ChatRec;  { Chat session data }
    NodeRoom: RoomRec;  { Chat room settings }
  begin
    WriteMCI(GetPrompt(332));
    for Node := 1 to Config.MaxNodes do begin
      Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(Node) + '.DAT');
      {$I-} Reset(ChatNodeFile); {$I+}
      if IOResult = 0 then begin
        Read(ChatNodeFile, Chat);
        Close(ChatNodeFile);
        if Chat.InRoom then begin
          Reset(RoomFile);
          Seek(RoomFile, Chat.Channel - 1);
          Read(RoomFile, NodeRoom);
          Close(RoomFile);
          PromptInfo[1] := Chat.Name;
          PromptInfo[2] := strI2S(Node);
          PromptInfo[3] := strI2S(Chat.Channel);
          PromptInfo[4] := NodeRoom.Name;
          WriteMCI(GetPrompt(333));
        end;
      end;
    end;
    WriteLine('');
  end;

begin
  SetNodeAction(GetPrompt(347));
  Assign(ChatNodeFile, Config.DataPath + 'CHAT' + strI2S(NodeNumber) + '.DAT');
  Reset(ChatNodeFile);
  LocalChat.InRoom := True;
  LocalChat.Active := True;
  Write(ChatNodeFile, LocalChat);
  Close(ChatNodeFile);
  WriteMCI(GetPrompt(187));
  CurrentRoom := 1;
  JoinRoom(CurrentRoom);
  Line := '';
  Send_Node_Message(5, '0;' + CurrentUser.Handle + ' has entered chat.', 0);
  repeat
    SessionTimeout := TimerSeconds;
    LastPoll := SessionTimeout;
    Ch := #1;
    if (WhereX = 1) and (Line = '') then WritePrompt('|09:|15');
    repeat
      Ch := ReadSessionKey;
      if not LocalMode and (TimerSeconds - SessionTimeout >= Config.InactiveTimeout) then begin
        SetEditorStatus('Inactivity Timeout');
        WriteMCI(GetPrompt(136));
        Halt(0);
      end;
      if Line = '' then begin
        if TimerSeconds - LastPoll >= 2 then begin
          Backspace(WhereX, True);
          CheckNodeMessages;
          LastPoll := TimerSeconds;
          WritePrompt('|09:|15');
        end;
      end else
        GiveTimeSlice;
    until Ch <> #1;

    if (Ch = '/') and (Line = '') then begin
      WritePrompt(GetPrompt(318));
      case ReadChoice('?BCJPSTUWQ', True) of
        '?': ShowScreen('NODECHAT');
        'B': begin
               WritePrompt(GetPrompt(317));
               Line := ReadInput(74, 74, 11, '');
               if Line <> '' then begin
                 Send_Node_Message(1, '0;' + Line, 0);
                 Line := '';
               end;
             end;
        'J': begin
               WritePrompt(GetPrompt(316));
               JoinRoom(strS2I(ReadInput(2, 2, 12, '')));
             end;
        'P': SendPrivate;
        'S': ShowRoomUsers;
        'T': begin
               WritePrompt(GetPrompt(315));
               Line := ReadInput(40, 40, 11, '');
               if Line <> '' then begin
                 Room.Name := Line;
                 Reset(RoomFile);
                 Seek(RoomFile, CurrentRoom - 1);
                 Write(RoomFile, Room);
                 Close(RoomFile);
                 Send_Node_Message(5, '0;|15Channel ' + strI2S(CurrentRoom) + ' topic changed to ' + Room.Name, 0);
                 Line := '';
               end;
             end;
        'U': ShowAllRoomUsers;
        'W': if ExecuteCommand('NW', '') then;
        'Q': Break;
      end;
    end else
      case Ch of
        #8: if Length(Line) > 0 then begin
              Backspace(1, True);
              Dec(Line[0]);
            end;
        #13: if Length(Line) > 0 then begin
               Send_Node_Message(1, '0;' + Line, CurrentRoom);
               Line := '';
               WriteLine('');
               CheckNodeMessages;
             end;
        else if Length(Line) < 78 then begin
          Line := Line + Ch;
          PutChar(Ch);
        end;
      end;
  until False;
  Send_Node_Message(5, '0;' + CurrentUser.Handle + ' has left chat.', 0);
  if FileErase(TempPath + 'CHAT.TMP') then;
end;
{$I-}

end.
