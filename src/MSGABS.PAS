{ Message base interface and default methods. }
unit MSGABS;

{$A+,F+,G+,S-,I-,B-,R-,O-}

Interface

Uses
  Records;

Type
  MsgMailType = (mmtNormal, mmtEchoMail, mmtNetMail);

  PMsgBaseABS = ^TMsgBaseABS;
  TMsgBaseABS = Object
    LastSoft : Boolean;  { Soft line break pending }

    Procedure EditMsgInit; Virtual;
    Procedure EditMsgSave; Virtual;

    Constructor Init; {Initialize}
    Destructor Done; Virtual; {Done}
    Procedure SetMsgPath(MP: String); Virtual; {Set msg path/other info}
    Function  OpenMsgBase : Boolean; Virtual; {Open the message base}
    Procedure CloseMsgBase; Virtual; {Close the message base}
    Function  CreateMsgBase(MaxMsg: Word; MaxDays: Word): Boolean; Virtual;
    Function  MsgBaseExists: Boolean; Virtual; {Does msg base exist}
    Function  LockMsgBase: Boolean; Virtual; {Lock the message base}
    Function  UnLockMsgBase: Boolean; Virtual; {Unlock the message base}
    Procedure SetDest(Var Addr: EchoAddrRec); Virtual; {Set Zone/Net/Node/Point for Dest}
    Procedure SetOrig(Var Addr: EchoAddrRec); Virtual; {Set Zone/Net/Node/Point for Orig}
    Procedure SetFrom(Name: String); Virtual; {Set message from}
    Procedure SetTo(Name: String); Virtual; {Set message to}
    Procedure SetSubj(Str: String); Virtual; {Set message subject}
    Procedure SetCost(SCost: Word); Virtual; {Set message cost}
    Procedure SetRefer(SRefer: LongInt); Virtual; {Set message reference}
    Procedure SetSeeAlso(SAlso: LongInt); Virtual; {Set message see also}
    Procedure SetDate(SDate: String); Virtual; {Set message date}
    Procedure SetTime(STime: String); Virtual; {Set message time}
    Procedure SetLocal(LS: Boolean); Virtual; {Set local status}
    Procedure SetRcvd(RS: Boolean); Virtual; {Set received status}
    Procedure SetPriv(PS: Boolean); Virtual; {Set priveledge vs public status}
    Procedure SetCrash(SS: Boolean); Virtual; {Set crash netmail status}
    Procedure SetHold(SS: Boolean); Virtual; {Set hold netmail status}
    Procedure SetKillSent(SS: Boolean); Virtual; {Set kill/sent netmail status}
    Procedure SetSent(SS: Boolean); Virtual; {Set sent netmail status}
    Procedure SetFAttach(SS: Boolean); Virtual; {Set file attach status}
    Procedure SetReqRct(SS: Boolean); Virtual; {Set request receipt status}
    Procedure SetReqAud(SS: Boolean); Virtual; {Set request audit status}
    Procedure SetRetRct(SS: Boolean); Virtual; {Set return receipt status}
    Procedure SetFileReq(SS: Boolean); Virtual; {Set file request status}
    Procedure DoString(Str: String); Virtual; {Add string to message text}
    Procedure DoChar(Ch: Char); Virtual; {Add character to message text}
    Procedure DoStringLn(Str: String); Virtual; {Add string and newline to msg text}
    Procedure DoKludgeLn(Str: String); Virtual; {Add ^A kludge line to msg}
    Function  WriteMsg: Word; Virtual; {Write msg to msg base}
    Function  GetChar: Char; Virtual; {Get msg text character}
    Function  EOM: Boolean; Virtual; {No more msg text}
    Function  GetString(MaxLen: Word): String; Virtual; {Get wordwrapped string}
    Function  GetNoKludgeStr(MaxLen: Word): String; Virtual; {Get ww str no ^A lines}
    Function  GetFrom: String; Virtual; {Get from name on current msg}
    Function  GetTo: String; Virtual; {Get to name on current msg}
    Function  GetSubj: String; Virtual; {Get subject on current msg}
    Function  GetCost: Word; Virtual; {Get cost of current msg}
    Function  GetDate: String; Virtual; {Get date of current msg}
    Function  GetTime: String; Virtual; {Get time of current msg}
    Function  GetRefer: LongInt; Virtual; {Get reply to of current msg}
    Function  GetSeeAlso: LongInt; Virtual; {Get see also of current msg}
    Function  GetNextSeeAlso: LongInt; Virtual;
    Procedure SetNextSeeAlso(SAlso: LongInt); Virtual;
    Function  GetMsgNum: LongInt; Virtual; {Get message number}
    Function  GetTextLen: LongInt; Virtual; {Get text length}
    Procedure GetOrig (Var Addr : EchoAddrRec); Virtual; {Get origin address}
    Procedure GetDest (Var Addr : EchoAddrRec); Virtual; {Get destination address}
    Function  IsLocal: Boolean; Virtual; {Is current msg local}
    Function  IsCrash: Boolean; Virtual; {Is current msg crash}
    Function  IsKillSent: Boolean; Virtual; {Is current msg kill sent}
    Function  IsSent: Boolean; Virtual; {Is current msg sent}
    Function  IsFAttach: Boolean; Virtual; {Is current msg file attach}
    Function  IsReqRct: Boolean; Virtual; {Is current msg request receipt}
    Function  IsReqAud: Boolean; Virtual; {Is current msg request audit}
    Function  IsRetRct: Boolean; Virtual; {Is current msg a return receipt}
    Function  IsFileReq: Boolean; Virtual; {Is current msg a file request}
    Function  IsRcvd: Boolean; Virtual; {Is current msg received}
    Function  IsPriv: Boolean; Virtual; {Is current msg priviledged/private}
    Function  IsDeleted: Boolean; Virtual; {Is current msg deleted}
    Function  IsEchoed: Boolean; Virtual; {Is current msg unmoved echomail msg}
    Function  GetMsgLoc: LongInt; Virtual; {To allow reseeking to message}
    Procedure SetMsgLoc(ML: LongInt); Virtual; {Reseek to message}
    Procedure MsgStartUp; Virtual; {Do message set-up tasks}
    Procedure MsgTxtStartUp; Virtual; {Do message text start up tasks}
    Procedure StartNewMsg; Virtual; {Initialize for adding message}
    Procedure SeekFirst(MsgNum: LongInt); Virtual; {Start msg seek}
    Procedure SeekNext; Virtual; {Find next matching msg}
    Procedure SeekPrior; Virtual; {Prior msg}
    Function  SeekFound: Boolean; Virtual; {Msg was found}
    Procedure YoursFirst(Name: String; Handle: String); Virtual; {Seek your mail}
    Procedure YoursNext; Virtual; {Seek next your mail}
    Function  YoursFound: Boolean; Virtual; {Message found}
    Function  GetHighMsgNum: LongInt; Virtual; {Get highest msg number}
    Procedure SetMailType(MT: MsgMailType); Virtual; {Set message base type}
    Function  GetSubArea: Word; Virtual; {Get sub area number}
    Procedure ReWriteHdr; Virtual; {Rewrite msg header after changes}
    Procedure DeleteMsg; Virtual; {Delete current message}
    Procedure SetEcho(ES: Boolean); Virtual; {Set echo status}
    Function  NumberOfMsgs: LongInt; Virtual; {Number of messages}
    Function  GetLastRead(UNum: LongInt): LongInt; Virtual; {Get last read for user num}
    Procedure SetLastRead(UNum: LongInt; LR: LongInt); Virtual; {Set last read}
    Function  GetMsgDisplayNum: LongInt; Virtual; {Get msg number to display}
    Function  GetTxtPos: LongInt; Virtual; {Get indicator of msg text position}
    Procedure SetTxtPos(TP: LongInt); Virtual; {Set text position}
    Function  GetHighActiveMsgNum: LongInt; Virtual; {Get highest active msg num}
  End;

Implementation

{ Override to set the delivery cost. }
Procedure TMsgBaseABS.SetCost(SCost: Word);
Begin
End;

{ Write a message control line. }
Procedure TMsgBaseABS.DoKludgeLn(Str: String);
Begin
  DoStringLn(Str);
End;

{ Override to return the delivery cost. }
Function TMsgBaseABS.GetCost: Word;
Begin
End;

{ Override to set the echo status. }
Procedure TMsgBaseABS.SetEcho(ES: Boolean);
Begin
End;

{ Return the display number. }
Function TMsgBaseABS.GetMsgDisplayNum: LongInt;
Begin
  GetMsgDisplayNum := GetMsgNum;
End;

{ Override to set the next reply reference. }
Procedure TMsgBaseABS.SetNextSeeAlso(SAlso: LongInt);
Begin
End;

{ Return the next reply reference. }
Function TMsgBaseABS.GetNextSeeAlso: LongInt;
Begin
  GetNextSeeAlso:=0;
End;

{ Read the next line, skipping control lines. }
Function TMsgBaseABS.GetNoKludgeStr(MaxLen: Word): String;
Var
  Line: String;  { Current line }
Begin
  Line := GetString(MaxLen);
  While (Length(Line) > 0) and (Line[1] = #1) and (Not EOM) Do
    Line := GetString(MaxLen);
  GetNoKludgeStr := Line;
End;

{ Find the highest active message number. }
Function TMsgBaseABS.GetHighActiveMsgNum: LongInt;
Begin
  SeekFirst(GetHighMsgNum);

  If Not SeekFound Then
    SeekPrior;

  If SeekFound Then
    GetHighActiveMsgNum := GetMsgNum
  Else
    GetHighActiveMsgNum := 0;
End;

{ No initialization required. }
Constructor TMsgBaseABS.Init;
Begin
End;

{ No cleanup required. }
Destructor TMsgBaseABS.Done;
Begin
End;

{ Override to set the message base path. }
Procedure TMsgBaseABS.SetMsgPath(MP: String);
Begin
End;

{ Override to open the message base files. }
Function TMsgBaseABS.OpenMsgBase: Boolean;
Begin
End;

{ Override to close the message base files. }
Procedure TMsgBaseABS.CloseMsgBase;
Begin
End;

{ Override to lock the base for updates. }
Function TMsgBaseABS.LockMsgBase: Boolean;
Begin
End;

{ Override to release the message base lock. }
Function TMsgBaseABS.UnLockMsgBase: Boolean;
Begin
End;

{ Override to set the destination address. }
Procedure TMsgBaseABS.SetDest(Var Addr: EchoAddrRec);
Begin
End;

{ Override to set the origin address. }
Procedure TMsgBaseABS.SetOrig(Var Addr: EchoAddrRec);
Begin
End;

{ Override to set the sender name. }
Procedure TMsgBaseABS.SetFrom(Name: String);
Begin
End;

{ Override to set the recipient name. }
Procedure TMsgBaseABS.SetTo(Name: String);
Begin
End;

{ Override to set the subject line. }
Procedure TMsgBaseABS.SetSubj(Str: String);
Begin
End;

{ Override to set the parent message number. }
Procedure TMsgBaseABS.SetRefer(SRefer: LongInt);
Begin
End;

{ Override to set the related message number. }
Procedure TMsgBaseABS.SetSeeAlso(SAlso: LongInt);
Begin
End;

{ Override to set the message date. }
Procedure TMsgBaseABS.SetDate(SDate: String);
Begin
End;

{ Override to set the message time. }
Procedure TMsgBaseABS.SetTime(STime: String);
Begin
End;

{ Override to set the local message flag. }
Procedure TMsgBaseABS.SetLocal(LS: Boolean);
Begin
End;

{ Override to set the received flag. }
Procedure TMsgBaseABS.SetRcvd(RS: Boolean);
Begin
End;

{ Override to set the private message flag. }
Procedure TMsgBaseABS.SetPriv(PS: Boolean);
Begin
End;

{ Override to set the hold flag. }
Procedure TMsgBaseABS.SetHold (SS: Boolean);
Begin
End;

{ Override to set the crash mail flag. }
Procedure TMsgBaseABS.SetCrash(SS: Boolean);
Begin
End;

{ Override to set the delete-after-send flag. }
Procedure TMsgBaseABS.SetKillSent(SS: Boolean);
Begin
End;

{ Override to set the sent flag. }
Procedure TMsgBaseABS.SetSent(SS: Boolean);
Begin
End;

{ Override to set the file attachment flag. }
Procedure TMsgBaseABS.SetFAttach(SS: Boolean);
Begin
End;

{ Override to set the receipt request flag. }
Procedure TMsgBaseABS.SetReqRct(SS: Boolean);
Begin
End;

{ Override to set the audit request flag. }
Procedure TMsgBaseABS.SetReqAud(SS: Boolean);
Begin
End;

{ Override to set the return receipt flag. }
Procedure TMsgBaseABS.SetRetRct(SS: Boolean);
Begin
End;

{ Override to set the file request flag. }
Procedure TMsgBaseABS.SetFileReq(SS: Boolean);
Begin
End;

{ Append text to the message. }
Procedure TMsgBaseABS.DoString (Str: String);
Var
  Count : Word;  { Number of entries }
Begin
  For Count := 1 to Length(Str) Do
    DoChar(Str[Count]);
End;

{ Override to append one character to the message. }
Procedure TMsgBaseABS.DoChar(Ch: Char);
Begin
End;

{ Append a line to the message. }
Procedure TMsgBaseABS.DoStringLn(Str: String);
Begin
  DoString(Str + #13);
{  DoChar(#13);}
End;

{ Override to store the message in the base. }
Function TMsgBaseABS.WriteMsg: Word;
Begin
End;

{ Override to read the next character. }
Function TMsgBaseABS.GetChar: Char;
Begin
End;

{ Override to test whether the message text is exhausted. }
Function TMsgBaseABS.EOM: Boolean;
Begin
End;

{ Read a line of message text. }
Function TMsgBaseABS.GetString(MaxLen: Word): String;
(*
  Var
    WPos: LongInt;
    WLen: Byte;
    StrDone: Boolean;
    TxtOver: Boolean;
    StartSoft: Boolean;
    CurrLen: Word;
    PPos: LongInt;
    TmpCh: Char;
    OldPos: LongInt;

  Begin
  If EOM Then
    GetString := ''
  Else
    Begin
    StrDone := False;
    CurrLen := 0;
    PPos := GetTxtPos;
    WPos := GetTxtPos;
    WLen := 0;
    StartSoft := LastSoft;
    LastSoft := True;
    OldPos := GetTxtPos;
    TmpCh := GetChar;
    While ((Not StrDone) And (CurrLen < MaxLen) And (Not EOM)) Do
      Begin
      Case TmpCh of
        #$00:;
        #$0d: Begin
              StrDone := True;
              LastSoft := False;
              End;
        #$8d:;
        #$0a:;
        #$20: Begin
              If ((CurrLen <> 0) or (Not StartSoft)) Then
                Begin
                Inc(CurrLen);
                WLen := CurrLen;
                GetString[CurrLen] := TmpCh;
                WPos := GetTxtPos;
                End
              Else
                StartSoft := False;
              End;
        Else
          Begin
          Inc(CurrLen);
          GetString[CurrLen] := TmpCh;
          End;
        End;
      If Not StrDone Then
        Begin
        OldPos := GetTxtPos;
        TmpCh := GetChar;
        End;
      End;
    If StrDone Then
      Begin
      GetString[0] := Chr(CurrLen);
      End
    Else
      If EOM Then
        Begin
        GetString[0] := Chr(CurrLen);
        End
      Else
        Begin
        If WLen = 0 Then
          Begin
          GetString[0] := Chr(CurrLen);
          SetTxtPos(OldPos);
          End
        Else
          Begin
          GetString[0] := Chr(WLen);
          SetTxtPos(WPos);
          End;
        End;
    End;
*)
{ the above stuff could be used to write universal GETSTRING and GETCHAR }
{ functions for ANY message base format. }
Begin
End;

{ Override to position at the first matching message. }
Procedure TMsgBaseABS.SeekFirst(MsgNum: LongInt);
Begin
End;

{ Override to advance to the next matching message. }
Procedure TMsgBaseABS.SeekNext;
Begin
End;

{ Override to return the sender name. }
Function TMsgBaseABS.GetFrom: String;
Begin
End;

{ Override to return the recipient name. }
Function TMsgBaseABS.GetTo: String;
Begin
End;

{ Override to return the subject line. }
Function TMsgBaseABS.GetSubj: String;
Begin
End;

{ Override to return the message date. }
Function TMsgBaseABS.GetDate: String;
Begin
End;

{ Override to return the message time. }
Function TMsgBaseABS.GetTime: String;
Begin
End;

{ Override to return the parent message number. }
Function TMsgBaseABS.GetRefer: LongInt;
Begin
End;

{ Override to return the related message number. }
Function TMsgBaseABS.GetSeeAlso: LongInt;
Begin
End;

{ Override to return the message number. }
Function TMsgBaseABS.GetMsgNum: LongInt;
Begin
End;

{ Override to return the message length. }
Function TMsgBaseABS.GetTextLen : LongInt;
Begin
End;

{ Override to return the origin address. }
Procedure TMsgBaseABS.GetOrig(Var Addr: EchoAddrRec);
Begin
End;

{ Override to return the destination address. }
Procedure TMsgBaseABS.GetDest(Var Addr: EchoAddrRec);
Begin
End;

{ Override to test the local message flag. }
Function TMsgBaseABS.IsLocal: Boolean;
Begin
End;

{ Override to test the crash mail flag. }
Function TMsgBaseABS.IsCrash: Boolean;
Begin
End;

{ Override to test the delete-after-send flag. }
Function TMsgBaseABS.IsKillSent: Boolean;
Begin
End;

{ Override to test the sent flag. }
Function TMsgBaseABS.IsSent: Boolean;
Begin
End;

{ Override to test the file attachment flag. }
Function TMsgBaseABS.IsFAttach: Boolean;
Begin
End;

{ Override to test the receipt request flag. }
Function TMsgBaseABS.IsReqRct: Boolean;
Begin
End;

{ Override to test the audit request flag. }
Function TMsgBaseABS.IsReqAud: Boolean;
Begin
End;

{ Override to test the return receipt flag. }
Function TMsgBaseABS.IsRetRct: Boolean;
Begin
End;

{ Override to test the file request flag. }
Function TMsgBaseABS.IsFileReq: Boolean;
Begin
End;

{ Override to test the received flag. }
Function TMsgBaseABS.IsRcvd: Boolean;
Begin
End;

{ Override to test the private message flag. }
Function TMsgBaseABS.IsPriv: Boolean;
Begin
End;

{ Override to test the deletion flag. }
Function TMsgBaseABS.IsDeleted: Boolean;
Begin
End;

{ Override to test the echo status. }
Function TMsgBaseABS.IsEchoed: Boolean;
Begin
End;

{ Override to return the message location. }
Function TMsgBaseABS.GetMsgLoc: LongInt;
Begin
End;

{ Override to set the message location. }
Procedure TMsgBaseABS.SetMsgLoc(ML: LongInt);
Begin
End;

{ Override to initialize the message reader. }
Procedure TMsgBaseABS.MsgStartUp;
Begin
End;

{ Override to position the reader at the start of the text. }
Procedure TMsgBaseABS.MsgTxtStartUp;
Begin
End;

{ Override to find the first message addressed to the reader. }
Procedure TMsgBaseABS.YoursFirst(Name: String; Handle: String);
Begin
End;

{ Override to find the next message addressed to the reader. }
Procedure TMsgBaseABS.YoursNext;
Begin
End;

{ Override to report whether a personal message was found. }
Function TMsgBaseABS.YoursFound: Boolean;
Begin
End;

{ Override to create an empty message base. }
Function TMsgBaseABS.CreateMsgBase(MaxMsg: Word; MaxDays: Word): Boolean;
Begin
End;

{ Override to check for an existing message base. }
Function TMsgBaseABS.MsgBaseExists: Boolean;
Begin
End;

{ Override to prepare a fresh message buffer. }
Procedure TMsgBaseABS.StartNewMsg;
Begin
End;

{ Override to return the highest message number. }
Function TMsgBaseABS.GetHighMsgNum: LongInt;
Begin
End;

{ Override to report whether the message search succeeded. }
Function TMsgBaseABS.SeekFound: Boolean;
Begin
End;

{ Override to set the mail category. }
Procedure TMsgBaseABS.SetMailType(MT: MsgMailType);
Begin
End;

{ Return the subarea number. }
Function TMsgBaseABS.GetSubArea: Word;
Begin
  GetSubArea := 0;
End;

{ Override to update the stored message header. }
Procedure TMsgBaseABS.ReWriteHdr;
Begin
End;

{ Override to mark the message for deletion. }
Procedure TMsgBaseABS.DeleteMsg;
Begin
End;

{ Override to move to the preceding message. }
Procedure TMsgBaseABS.SeekPrior;
Begin
End;

{ Override to return the message count. }
Function TMsgBaseABS.NumberOfMsgs: LongInt;
Begin
End;

{ Override to return the last-read message number. }
Function TMsgBaseABS.GetLastRead(UNum: LongInt): LongInt;
Begin
End;

{ Override to set the last-read message number. }
Procedure TMsgBaseABS.SetLastRead(UNum: LongInt; LR: LongInt);
Begin
End;

{ Return the message text position. }
Function TMsgBaseABS.GetTxtPos: LongInt;
Begin
  GetTxtPos := 0;
End;

{ Override to set the position in the message text. }
Procedure TMsgBaseABS.SetTxtPos(TP: LongInt);
Begin
End;

{ Override to prepare the message for editing. }
Procedure TMsgBaseABS.EditMsgInit;
Begin
End;

{ Override to store the edited message. }
Procedure TMsgBaseABS.EditMsgSave;
Begin
End;

End.
