{ JAM message storage, indexing and last-read pointers. }
Unit MSGJAM;

{$A+,F+,G+,S-,I-,B-,R-}

Interface

Uses
  MStrings,
  MCommon, Records,
  MSGABS;

Const
  JamIdxBufSize = 500;
  JamSubBufSize = 4000;
  JamTxtBufSize = 4000;
  TxtSubBufSize = 2000;

  Jam_Local =        $00000001;
  Jam_InTransit =    $00000002;
  Jam_Priv =         $00000004;
  Jam_Rcvd =         $00000008;
  Jam_Sent =         $00000010;
  Jam_KillSent =     $00000020;
  Jam_AchvSent =     $00000040;
  Jam_Hold =         $00000080;
  Jam_Crash =        $00000100;
  Jam_Imm =          $00000200;
  Jam_Direct =       $00000400;
  Jam_Gate =         $00000800;
  Jam_Freq =         $00001000;
  Jam_FAttch =       $00002000;
  Jam_TruncFile =    $00004000;
  Jam_KillFile =     $00008000;
  Jam_RcptReq =      $00010000;
  Jam_ConfmReq =     $00020000;
  Jam_Orphan =       $00040000;
  Jam_Encrypt =      $00080000;
  Jam_Compress =     $00100000;
  Jam_Escaped =      $00200000;
  Jam_FPU =          $00400000;
  Jam_TypeLocal =    $00800000;
  Jam_TypeEcho =     $01000000;
  Jam_TypeNet =      $02000000;
  Jam_NoDisp =       $20000000;
  Jam_Locked =       $40000000;
  Jam_Deleted =      $80000000;

Type
  JamHdrType = Record
    Signature  : Array[1..4] of Char;  { +0x00 Identification signature }
    Created    : LongInt;  { +0x04 Base creation timestamp }
    ModCounter : LongInt;  { +0x08 Base modification count }
    ActiveMsgs : LongInt;  { +0x0C Live message count }
    PwdCRC     : LongInt;  { +0x10 Password checksum }
    BaseMsgNum : LongInt;  { +0x14 First message number }
    Extra      : Array[1..1000] of Char;  { +0x18 Reserved extension bytes }
  End;

  JamMsgHdrType = Record
    Signature   : Array[1..4] of Char;  { +0x00 Identification signature }
    Rev         : Word;  { +0x04 Header revision }
    Resvd       : Word;  { +0x06 Reserved space }
    SubFieldLen : LongInt;  { +0x08 Subfield bytes following the header }
    TimesRead   : LongInt;  { +0x0C Read count }
    MsgIdCrc    : LongInt;  { +0x10 Message ID checksum }
    ReplyCrc    : LongInt;  { +0x14 Parent ID checksum }
    ReplyTo     : LongInt;  { +0x18 Parent message number }
    ReplyFirst  : LongInt;  { +0x1C First reply in thread }
    ReplyNext   : LongInt;  { +0x20 Next reply in thread }
    DateWritten : LongInt;  { +0x24 Creation timestamp }
    DateRcvd    : LongInt;  { +0x28 Receipt timestamp }
    DateArrived : LongInt;  { +0x2C Arrival timestamp }
    MsgNum      : LongInt;  { +0x30 Message number }
    Attr1       : LongInt;  { +0x34 Message attribute bits }
    Attr2       : LongInt;  { +0x38 Message attribute bits }
    TextOfs     : LongInt;  { +0x3C Offset in message text file }
    TextLen     : LongInt;  { +0x40 Message body length }
    PwdCrc      : LongInt;  { +0x44 Password checksum }
    Cost        : LongInt;  { +0x48 Delivery charge }
  End;

  JamIdxType = Record
    MsgToCrc : LongInt;  { +0x00 Recipient checksum }
    HdrLoc   : LongInt;  { +0x04 Message header offset }
  End;

  JamLastType = Record
    NameCrc  : LongInt;  { +0x00 Caller name checksum }
    UserNum  : LongInt;  { +0x04 Account number }
    LastRead : LongInt;  { +0x08 Last message read }
    HighRead : LongInt;  { +0x0C Highest message read }
  End;

  JamIdxArrayType = Array[0..JamIdxBufSize] of JamIdxType;
  JamSubBuffer    = Array[1..JamSubBufSize] of Char;
  JamTxtBufType   = Array[0..JamTxtBufSize] Of Char;

  HdrType = Record
    JamHdr : JamMsgHdrType;  { Fixed JAM message header }
    SubBuf : JamSubBuffer;  { Variable header subfields }
  End;

  JamMsgType = Record
    HdrFile     : File;  { Message headers }
    TxtFile     : File;  { Message bodies }
    IdxFile     : File;  { Message index }
    MsgPath     : String[128];  { Msg directory }
    BaseHdr     : JamHdrType;  { Cached base header }
    Dest        : EchoAddrRec;  { Destination address }
    Orig        : EchoAddrRec;  { Origin address }
    MsgFrom     : String[65];  { Author name }
    MsgTo       : String[65];  { Recipient name }
    MsgSubj     : String[100];  { Message subject }
    MsgDate     : String[8];  { Message timestamp }
    MsgTime     : String[5];  { Message timestamp }
    CurrMsgNum  : LongInt;  { Selected message number }
    YourName    : String[35];  { Recipient search keys }
    YourHdl     : String[35];  { Recipient search keys }
    NameCrc     : LongInt;  { Caller name checksum }
    HdlCrc      : LongInt;  { Alias checksum }
    TxtPos      : LongInt;  { Text read position }
    TxtEnd      : LongInt;  { End of message text }
    TxtBufStart : LongInt;  { File position of buffered text }
    TxtRead     : Word;  { Text bytes read }
    IdxRead     : Word;  { Index entries read }
    MailType    : MsgMailType;  { Local, echo or netmail }
    BufFile     : File;  { Working binary file }
    LockCount   : LongInt;  { Nested locks held }
    IdxStart    : LongInt;  { First buffered index position }
    TxtSubBuf   : Array[0..TxtSubBufSize] of Char;  { Text fragment buffer }
    TxtSubChars : Integer;  { Buffered fragment length }
  End;

  PMsgBaseJAM = ^TMsgBaseJAM;
  TMsgBaseJAM = Object(TMsgBaseABS)
    JM     : ^JamMsgType;  { Pointer to jm }
    MsgHdr : ^HdrType;  { Message header }
    JamIdx : ^JamIdxArrayType;  { Pointer to jam idx }
    TxtBuf : ^JamTxtBufType;  { Pointer to txt buf }
    Error  : Word;  { I/O or processing error }

    Procedure   EditMsgInit; Virtual;
    Procedure   EditMsgSave; Virtual;
    Constructor Init;
    Destructor  Done; Virtual;
    Procedure   SetMsgPath     (St: String); Virtual;
    Function    GetHighMsgNum  : LongInt; Virtual;
    Function    LockMsgBase    : Boolean; Virtual;
    Function    UnLockMsgBase  : Boolean; Virtual;
    Procedure   SetDest        (Var Addr: EchoAddrRec); Virtual;
    Procedure   SetOrig        (Var Addr: EchoAddrRec); Virtual;
    Procedure   SetFrom        (Name: String); Virtual;
    Procedure   SetTo          (Name: String); Virtual;
    Procedure   SetSubj        (Str: String); Virtual;
    Procedure   SetCost        (SCost: Word); Virtual;
    Procedure   SetRefer       (SRefer: LongInt); Virtual;
    Procedure   SetSeeAlso     (SAlso: LongInt); Virtual;
    Function    GetNextSeeAlso : LongInt; Virtual;
    Procedure   SetNextSeeAlso (SAlso: LongInt); Virtual;
    Procedure   SetDate        (SDate: String); Virtual;
    Procedure   SetTime        (STime: String); Virtual;
    Procedure   SetLocal       (LS: Boolean); Virtual;
    Procedure   SetRcvd        (RS: Boolean); Virtual;
    Procedure   SetPriv        (PS: Boolean); Virtual;
    Procedure   SetHold        (SS: Boolean); Virtual;
    Procedure   SetCrash       (SS: Boolean); Virtual;
    Procedure   SetKillSent    (SS: Boolean); Virtual;
    Procedure   SetSent        (SS: Boolean); Virtual;
    Procedure   SetFAttach     (SS: Boolean); Virtual;
    Procedure   SetReqRct      (SS: Boolean); Virtual;
    Procedure   SetReqAud      (SS: Boolean); Virtual;
    Procedure   SetRetRct      (SS: Boolean); Virtual;
    Procedure   SetFileReq     (SS: Boolean); Virtual;
    Procedure   DoString       (Str: String); Virtual;
    Procedure   DoChar         (Ch: Char); Virtual;
    Procedure   DoStringLn     (Str: String); Virtual;
    Procedure   DoKludgeLn     (Str: String); Virtual;
    Function    WriteMsg       : Word; Virtual;
    Function    GetChar        : Char; Virtual;
    Procedure   MsgStartUp;    Virtual;
    Function    EOM            : Boolean; Virtual;
    Function    GetString      (MaxLen: Word): String; Virtual;
    Procedure   SeekFirst      (MsgNum: LongInt); Virtual;
    Procedure   SeekNext;      Virtual;
    Procedure   SeekPrior;     Virtual;
    Function    GetFrom        : String; Virtual;
    Function  GetTo: String; Virtual;
    Function  GetSubj: String; Virtual;
    Function  GetCost: Word; Virtual;
    Function  GetDate: String; Virtual;
    Function  GetTime: String; Virtual;
    Function  GetRefer: LongInt; Virtual;
    Function  GetSeeAlso: LongInt; Virtual;
    Function  GetMsgNum: LongInt; Virtual;
    Procedure GetOrig(Var Addr: EchoAddrRec); Virtual;
    Procedure GetDest(Var Addr: EchoAddrRec); Virtual;
    Function  GetTextLen : LongInt; Virtual;
    Function  IsLocal: Boolean; Virtual;
    Function  IsCrash: Boolean; Virtual;
    Function  IsKillSent: Boolean; Virtual;
    Function  IsSent: Boolean; Virtual;
    Function  IsFAttach: Boolean; Virtual;

    Function IsReqRct: Boolean; Virtual;
    Function IsReqAud: Boolean; Virtual;
    Function IsRetRct: Boolean; Virtual;
    Function IsFileReq: Boolean; Virtual;
    Function  IsRcvd: Boolean; Virtual;
    Function  IsPriv: Boolean; Virtual;
    Function  IsDeleted: Boolean; Virtual;
    Function  IsEchoed: Boolean; Virtual;
    Function  GetMsgLoc: LongInt; Virtual;
    Procedure SetMsgLoc(ML: LongInt); Virtual;
    Procedure YoursFirst(Name: String; Handle: String); Virtual;
    Procedure YoursNext; Virtual;
    Function  YoursFound: Boolean; Virtual;
    Procedure StartNewMsg; Virtual;
    Function  OpenMsgBase : Boolean; Virtual;
    Procedure CloseMsgBase; Virtual;
    Function  MsgBaseExists: Boolean; Virtual;
    Function  CreateMsgBase(MaxMsg: Word; MaxDays: Word): Boolean; Virtual;
    Function  SeekFound: Boolean; Virtual;
    Procedure SetMailType(MT: MsgMailType); Virtual;
    Function  GetSubArea: Word; Virtual;
    Procedure ReWriteHdr; Virtual;
    Procedure DeleteMsg; Virtual;
    Function  NumberOfMsgs: LongInt; Virtual;
    Function  GetLastRead(UNum: LongInt): LongInt; Virtual;
    Procedure SetLastRead(UNum: LongInt; LR: LongInt); Virtual;
    Procedure MsgTxtStartUp; Virtual;
    Function  GetTxtPos: LongInt; Virtual;
    Procedure SetTxtPos(TP: LongInt); Virtual;
    Procedure SetAttr1(Mask: LongInt; St: Boolean);
    Function  ReadIdx: Word;
    Function  WriteIdx: Word;
    Procedure AddSubField(id: Word; Data: String);
    Function  FindLastRead(Var LastFile: File; UNum: LongInt): LongInt;
    Function  ReReadIdx(Var IdxLoc : LongInt) : Word;
  End;

Function JamStrCrc(St: String): LongInt;

Implementation

Uses DOS, MFileIO, m_CRC, M_Date;

Type
  SubFieldPTR  = ^SubFieldType;
  SubFieldType = Record
    LoId    : Word;  { Subfield identifier }
    HiId    : Word;  { Subfield identifier }
    DataLen : LongInt;  { Data length }
    Data    : Array[1..1000] of Char;  { Payload bytes }
  End;

{ Initialize the JAM message base. }
Constructor TMsgBaseJAM.Init;
Begin
  New (JM);
  New (JamIdx);
  New (MsgHdr);
  New (TxtBuf);

  If ((JM = Nil) Or (JamIdx = Nil) or (MsgHdr = Nil) or (TxtBuf = Nil)) Then Begin
    If JM     <> Nil Then Dispose(JM);
    If JamIdx <> Nil Then Dispose(JamIdx);
    If MsgHdr <> Nil Then Dispose(MsgHdr);
    If TxtBuf <> Nil Then Dispose(TxtBuf);
    Fail;
    Exit;
  End Else Begin
    FillChar(JM^, SizeOf(JM^), #0);

    JM^.MsgPath  := '';
    JM^.IdxStart := -30;
    JM^.IdxRead  := 0;
    Error        := 0;
  End;
End;

{ Release resources for the JAM message base. }
Destructor TMsgBaseJAM.Done;
Begin
  If JM     <> Nil Then Dispose(JM);
  If JamIdx <> Nil Then Dispose(JamIdx);
  If MsgHdr <> Nil Then Dispose(MsgHdr);
  If TxtBuf <> Nil Then Dispose(TxtBuf);
End;

{ Compute the JAM string checksum. }
Function JamStrCrc(St: String): LongInt;
Var
  i: Word;
  crc: LongInt;  { Result of Crc32 }
Begin
  Crc := -1;

  For i := 1 to Length(St) Do
    Crc := Crc32(Ord(LoCase(St[i])), Crc);

  JamStrCrc := Crc;
End;

{ Set the message base path. }
Procedure TMsgBaseJAM.SetMsgPath(St: String);
Begin
  JM^.MsgPath := Copy(St, 1, 124);
End;

{ Return the highest message number. }
Function TMsgBaseJAM.GetHighMsgNum: LongInt;
Begin
  GetHighMsgNum := JM^.BaseHdr.BaseMsgNum + FileSize(JM^.IdxFile) - 1;
End;

{ Set the destination address. }
Procedure TMsgBaseJAM.SetDest(Var Addr: EchoAddrRec);
Begin
  JM^.Dest := Addr;
End;

{ Set the origin address. }
Procedure TMsgBaseJAM.SetOrig(Var Addr: EchoAddrRec);
  Begin
  JM^.Orig := Addr;
  End;

{ Set the sender name. }
Procedure TMsgBaseJAM.SetFrom(Name: String);
  Begin
  JM^.MsgFrom := Name;
  End;

{ Set the recipient name. }
Procedure TMsgBaseJAM.SetTo(Name: String);
  Begin
  JM^.MsgTo := Name;
  End;

{ Set the subject line. }
Procedure TMsgBaseJAM.SetSubj(Str: String);
  Begin
  JM^.MsgSubj := Str;
  End;

{ Set the delivery cost. }
Procedure TMsgBaseJAM.SetCost(SCost: Word);
  Begin
  MsgHdr^.JamHdr.Cost := SCost;
  End;

{ Set the parent message number. }
Procedure TMsgBaseJAM.SetRefer(SRefer: LongInt);
  Begin
  MsgHdr^.JamHdr.ReplyTo := SRefer;
  End;

{ Set the related message number. }
Procedure TMsgBaseJAM.SetSeeAlso(SAlso: LongInt);
  Begin
  MsgHdr^.JamHdr.ReplyFirst := SAlso;
  End;

{ Set the message date. }
Procedure TMsgBaseJAM.SetDate(SDate: String);
  Begin
  JM^.MsgDate := SDate;
  End;

{ Set the message time. }
Procedure TMsgBaseJAM.SetTime(STime: String);
  Begin
  JM^.MsgTime := STime;
  End;

{ Update a JAM attribute bit. }
Procedure TMsgBaseJAM.SetAttr1(Mask: LongInt; St: Boolean);
  Begin
  If St Then
    MsgHdr^.JamHdr.Attr1 := MsgHdr^.JamHdr.Attr1 Or Mask
  Else
    MsgHdr^.JamHdr.Attr1 := MsgHdr^.JamHdr.Attr1 And (Not Mask);
  End;

{ Set the local message flag. }
Procedure TMsgBaseJAM.SetLocal(LS: Boolean);
Begin
  SetAttr1(Jam_Local, LS);
End;

{ Set the received flag. }
Procedure TMsgBaseJAM.SetRcvd(RS: Boolean);
Begin
  SetAttr1(Jam_Rcvd, RS);
End;

{ Set the private message flag. }
Procedure TMsgBaseJAM.SetPriv(PS: Boolean);
Begin
  SetAttr1(Jam_Priv, PS);
End;

{ Set the hold flag. }
Procedure TMsgBaseJAM.SetHold(SS: Boolean);
Begin
  SetAttr1 (Jam_Hold, SS);
End;

{ Set the crash mail flag. }
Procedure TMsgBaseJAM.SetCrash(SS: Boolean);
Begin
  SetAttr1(Jam_Crash, SS);
End;

{ Set the delete-after-send flag. }
Procedure TMsgBaseJAM.SetKillSent(SS: Boolean);
Begin
  SetAttr1(Jam_KillSent, SS);
End;

{ Set the sent flag. }
Procedure TMsgBaseJAM.SetSent(SS: Boolean);
Begin
  SetAttr1(Jam_Sent, SS);
End;

{ Set the file attachment flag. }
Procedure TMsgBaseJAM.SetFAttach(SS: Boolean);
Begin
  SetAttr1(Jam_FAttch, SS);
End;

{ Set the receipt request flag. }
Procedure TMsgBaseJAM.SetReqRct(SS: Boolean);
Begin
  SetAttr1(Jam_RcptReq, SS);
End;

{ Set the audit request flag. }
Procedure TMsgBaseJAM.SetReqAud(SS: Boolean);
Begin
  SetAttr1(Jam_ConfmReq, SS);
End;

{ No action required for this format. }
Procedure TMsgBaseJAM.SetRetRct(SS: Boolean);
Begin
End;

{ Set the file request flag. }
Procedure TMsgBaseJAM.SetFileReq(SS: Boolean);
Begin
  SetAttr1(Jam_Freq, SS);
End;

{ Append text to the message. }
Procedure TMsgBaseJAM.DoString(Str: String);
Var
  i: Word;
Begin
  i := 1;
  While i <= Length(Str) Do Begin
    DoChar(Str[i]);
    Inc(i);
  End;
End;

{ Append one character to the message. }
Procedure TMsgBaseJAM.DoChar(Ch: Char);
Var

  TempName: String;  { Saved TempFileName }
  NumWrite: Word;  { Block transfer data }
Begin
  Case ch of
    #13: LastSoft := False;
    #10:;
  Else
    LastSoft := True;
  End;
  If (JM^.TxtPos - JM^.TxtBufStart) >= JamTxtBufSize Then Begin
    If JM^.TxtBufStart = 0 Then Begin

      GetDir(0, TempName);
      TempName := TempFileName(TempName);
      Assign(JM^.BufFile, TempName);
      FileMode := $42;
      ReWrite(JM^.BufFile, 1);
    End;
    NumWrite := JM^.TxtPos - JM^.TxtBufStart;
    BlockWrite(JM^.BufFile, TxtBuf^, NumWrite);
    Error := IoResult;
    JM^.TxtBufStart := FileSize(JM^.BufFile);
  End;
  TxtBuf^[JM^.TxtPos - JM^.TxtBufStart] := Ch;
  Inc(JM^.TxtPos);
End;

{ Append a line to the message. }
Procedure TMsgBaseJAM.DoStringLn(Str: String);
Begin
  DoString(Str);
  DoChar(#13);
End;

{ Write a message control line. }
Procedure TMsgBaseJAM.DoKludgeLn(Str: String);
Var
  TmpStr: String;

Begin
  If Str[1] = #1 Then
    Str := Copy(Str,2,255);

  If Copy(Str,1,3) = 'PID' Then Begin
    TmpStr := strStripL(Copy(Str,4,255),':');
    TmpStr := Copy(strStripB(TmpStr, ' '),1,40);
    AddSubField(7, TmpStr);
  End Else
  If Copy(Str,1,5) = 'MSGID' Then Begin
    TmpStr := strStripL(Copy(Str,6,255),':');
    TmpStr := Copy(strStripB(TmpStr,' '),1,100);
    AddSubField(4, TmpStr);
    MsgHdr^.JamHdr.MsgIdCrc := JamStrCrc(TmpStr);
  End Else
  If Copy(Str,1,4) = 'INTL' Then Begin
  End Else
  If Copy(Str,1,4) = 'TOPT' Then Begin
  End Else
  If Copy(Str,1,4) = 'FMPT' Then Begin
  End Else
  If Copy(Str,1,5) = 'REPLY' Then Begin
    TmpStr := strStripL(Copy(Str,8,255),':');
    TmpStr := Copy(strStripB(TmpStr,' '),1,100);
    AddSubField(5, TmpStr);
    MsgHdr^.JamHdr.ReplyCrc := JamStrCrc(TmpStr);
  End Else
  If Copy(Str,1,4) = 'PATH' Then Begin
    TmpStr := strStripL(Copy(Str,5,255),':');
    TmpStr := strStripB(TmpStr,' ');
    AddSubField(2002, TmpStr);
  End Else Begin
    AddSubField(2000, strStripB(Str,' '));
  End;
End;

{ Append a JAM header subfield. }
Procedure TMsgBaseJAM.AddSubField(id: Word; Data: String);
Type
  SubFieldPTR  = ^SubFieldType;
  SubFieldType = Record
    LoID    : Word;  { Subfield identifier }
    HiID    : Word;  { Subfield identifier }
    DataLen : LongInt;  { Data length }
    Data    : Array[1..256] of Char;  { Payload bytes }
  End;

  Var
    SubField: SubFieldPTR;  { Result of SubFieldPTR }

  Begin
  SubField := SubFieldPTR(@MsgHdr^.SubBuf[MsgHdr^.JamHdr.SubFieldLen + 1]);
  If (MsgHdr^.JamHdr.SubFieldLen + 8 + Length(Data) < JamSubBufSize) Then
    Begin
    Inc(MsgHdr^.JamHdr.SubFieldLen, 8 + Length(Data));
    SubField^.LoId := Id;
    SubField^.HiId := 0;
    SubField^.DataLen := Length(Data);
    Move(Data[1], SubField^.Data[1], Length(Data));
    End;
  End;

{ Prepare the message for editing. }
Procedure TMsgBaseJAM.EditMsgInit;
Begin
  JM^.TxtBufStart := 0;
  JM^.TxtPos      := 0;

  MsgHdr^.JamHdr.SubFieldLen := 0;
  FillChar(MsgHdr^.SubBuf, SizeOf(MsgHdr^.SubBuf), #0);
End;

{ Store the edited message. }
Procedure TMsgBaseJAM.EditMsgSave;
Var
  iPos: Word;  { Block transfer data }
  TmpIdx : JamIdxType; { Original stack slot. }
  IdxLoc : LongInt;  { Index lookup data }
Begin
  MsgHdr^.JamHdr.TextOfs := FileSize(JM^.TxtFile);
  MsgHdr^.JamHdr.TextLen := JM^.TxtPos;

  If JM^.TxtBufStart > 0 Then Begin
    iPos := JM^.TxtPos - JM^.TxtBufStart;

    BlockWrite(JM^.BufFile, TxtBuf^, iPos);

    Seek (JM^.BufFile, 0);
    Seek (JM^.TxtFile, FileSize(JM^.TxtFile));

    While Not Eof(JM^.BufFile) Do Begin
      BlockRead (JM^.BufFile, TxtBuf^, SizeOf(TxtBuf^), iPos);

      JM^.TxtBufStart := FilePos(JM^.TxtFile);
      JM^.TxtRead     := iPos;

      BlockWrite(JM^.TxtFile, TxtBuf^, iPos);
    End;

    Close(JM^.BufFile);
    Erase(JM^.BufFile);
  End Else Begin                      {Write text using TxtBuf only}
    Seek (JM^.Txtfile, FileSize(JM^.TxtFile));
    BlockWrite (JM^.TxtFile, TxtBuf^, JM^.TxtPos);
    JM^.TxtRead := JM^.TxtPos;
  End;

  If Length(JM^.MsgTo)   > 0 Then AddSubField(3, JM^.MsgTo);
  If Length(JM^.MsgFrom) > 0 Then AddSubField(2, JM^.MsgFrom);
  If Length(JM^.MsgSubj) > 0 Then Begin
    If IsFileReq Then
      AddSubField(11, JM^.MsgSubj)
    Else
      AddSubField(6, JM^.MsgSubj);
  End;

  If ((JM^.Dest.Zone <> 0) or (JM^.Dest.Net <> 0) or
    (JM^.Dest.Node <> 0) or (JM^.Dest.Point <> 0)) Then
    AddSubField(1, strAddr2Str(JM^.Dest));

  If ((JM^.Orig.Zone <> 0) or (JM^.Orig.Net <> 0) or
    (JM^.Orig.Node <> 0) or (JM^.Orig.Point <> 0)) Then
    AddSubField(0, strAddr2Str(JM^.Orig));

  If ReReadIdx(IdxLoc) = 0 Then;
  JamIdx^[IdxLoc - JM^.IdxStart].HdrLoc := FileSize(JM^.HdrFile);
  JamIdx^[IdxLoc - JM^.IdxStart].MsgToCrc := JamStrCrc(JM^.MsgTo);

  Seek (JM^.HdrFile, FileSize(JM^.HdrFile));
  BlockWrite (JM^.HdrFile, MsgHdr^, SizeOf(MsgHdr^.JamHdr) + MsgHdr^.JamHdr.SubFieldLen);

  If WriteIdx = 0  Then;
  If UnLockMsgBase Then;
End;

{ Store the message in the base. }
Function  TMsgBaseJAM.WriteMsg: Word;
  Var
    DT: DateTime;  { Date and time stamp }
    WriteError: Word;  { I/O status }
    i: Word;
    TmpIdx: JamIdxType;

Begin
  WriteError := 0;

  If LastSoft Then Begin
    DoChar(#13);
    DoChar(#10);
  End;

  If WriteError = 0 Then Begin
    MsgHdr^.JamHdr.Signature[1] := 'J';{Set signature}
    MsgHdr^.JamHdr.Signature[2] := 'A';
    MsgHdr^.JamHdr.Signature[3] := 'M';
    MsgHdr^.JamHdr.Signature[4] := #0;

    Case JM^.MailType of
      mmtNormal   : SetAttr1 (Jam_TypeLocal, True);
      mmtEchoMail : SetAttr1 (Jam_TypeEcho,  True);
      mmtNetMail  : SetAttr1 (Jam_TypeNet,   True);
    End;

    MsgHdr^.JamHdr.Rev := 1;
    MsgHdr^.JamHdr.DateArrived := DosToUnix(CurDateDos);

    DT.Year  := strS2I(Copy(JM^.MsgDate, 7, 2));
    DT.Month := strS2I(Copy(JM^.MsgDate, 1, 2));
    DT.Day   := strS2I(Copy(JM^.MsgDate, 4, 2));

    If DT.Year < 80 Then
      Inc(DT.Year, 2000)
    Else
      Inc(DT.Year, 1900);

    DT.Sec  := 0;
    DT.Hour := strS2I(Copy(JM^.MsgTime, 1, 2));
    DT.Min  := strS2I(Copy(JM^.MsgTime, 4, 2));

    MsgHdr^.JamHdr.DateWritten := DateTimeToUnix(DT);
  End;

  If WriteError = 0 Then Begin
    If Not LockMsgBase Then
      WriteError := 5;
  End;

  If WriteError = 0 Then Begin
    MsgHdr^.JamHdr.TextOfs := FileSize(JM^.TxtFile);
    MsgHdr^.JamHdr.MsgNum := GetHighMsgNum + 1;
    MsgHdr^.Jamhdr.TextLen := JM^.TxtPos;

    If JM^.TxtBufStart > 0 Then Begin
      i := JM^.TxtPos - JM^.TxtBufStart;
      BlockWrite(JM^.BufFile, TxtBuf^, i);
      WriteError := IoResult;
      If WriteError = 0 Then Begin
        Seek(JM^.BufFile, 0);
        WriteError := IoResult;
      End;
      If WriteError = 0 Then Begin
        Seek(JM^.TxtFile, FileSize(JM^.TxtFile));
        WriteError := IoResult;
      End;
      While ((Not Eof(JM^.BufFile)) and (WriteError = 0)) Do Begin
        BlockRead(JM^.BufFile, TxtBuf^, SizeOf(TxtBuf^), i);
        WriteError := IoResult;
        If WriteError = 0 Then Begin
          JM^.TxtBufStart := FilePos(JM^.TxtFile);
          JM^.TxtRead := i;
          BlockWrite(JM^.TxtFile, TxtBuf^, i);
          Error := IoResult;
        End;
      End;
      Close(JM^.BufFile);
      Error := IoResult;
      Erase(JM^.BufFile);
      Error := IoResult;
    End Else Begin
      Seek(JM^.Txtfile, FileSize(JM^.TxtFile));
      WriteError := IoResult;
      If WriteError = 0 Then
        Begin
        BlockWrite(JM^.TxtFile, TxtBuf^, JM^.TxtPos);
        WriteError := IoResult;
        JM^.TxtRead := JM^.TxtPos;
        End;
      End;
    If WriteError = 0 Then
      Begin
      TmpIdx.HdrLoc := FileSize(JM^.HdrFile);
      TmpIdx.MsgToCrc := JamStrCrc(JM^.MsgTo);
      Seek(JM^.IdxFile, FileSize(JM^.IdxFile));
      WriteError := IoResult;
      End;
    If WriteError = 0 Then
      Begin
      BlockWrite(JM^.IdxFile, TmpIdx, 1);
      WriteError := IoResult;
      End;
    If WriteError = 0 Then Begin
      If Length(JM^.MsgTo)   > 0 Then AddSubField(3, JM^.MsgTo);
      If Length(JM^.MsgFrom) > 0 Then AddSubField(2, JM^.MsgFrom);
      If Length(JM^.MsgSubj) > 0 Then Begin
        If IsFileReq Then
          AddSubField(11, JM^.MsgSubj)
        Else
          AddSubField(6, JM^.MsgSubj);
      End;
      If ((JM^.Dest.Zone <> 0) or (JM^.Dest.Net <> 0) or
        (JM^.Dest.Node <> 0) or (JM^.Dest.Point <> 0)) Then
        AddSubField(1, strAddr2Str(JM^.Dest));
      If ((JM^.Orig.Zone <> 0) or (JM^.Orig.Net <> 0) or
        (JM^.Orig.Node <> 0) or (JM^.Orig.Point <> 0)) Then
        AddSubField(0, strAddr2Str(JM^.Orig));
      Seek(JM^.HdrFile, FileSize(JM^.HdrFile));
      WriteError := IoResult;
      End;
    If WriteError = 0 Then Begin
      BlockWrite(JM^.HdrFile, MsgHdr^, SizeOf(MsgHdr^.JamHdr) +
        MsgHdr^.JamHdr.SubFieldLen);
      WriteError := IoResult;
      End;
    If WriteError = 0 Then Begin
      Inc(JM^.BaseHdr.ActiveMsgs);
      Inc(JM^.BaseHdr.ModCounter);
    End;
    If UnLockMsgBase Then;
    End;
  WriteMsg := WriteError;
  End;

{ Read the next character. }
Function TMsgBaseJAM.GetChar: Char;
Begin
  If JM^.TxtPos < 0 Then Begin
    GetChar := JM^.TxtSubBuf[JM^.TxtSubChars + JM^.TxtPos];
    Inc(JM^.TxtPos);
    If JM^.TxtPos >= 0 Then
      JM^.TxtPos := MsgHdr^.JamHdr.TextOfs;
  End Else Begin
    If ((JM^.TxtPos < JM^.TxtBufStart) Or
    (JM^.TxtPos >= JM^.TxtBufStart + JM^.TxtRead)) Then Begin
      JM^.TxtBufStart := JM^.TxtPos - 80;
      If JM^.TxtBufStart < 0 Then JM^.TxtBufStart := 0;
      Seek(JM^.TxtFile, JM^.TxtBufStart);
      Error := IoResult;
      If Error = 0 Then Begin
        BlockRead(JM^.TxtFile, TxtBuf^, SizeOf(TxtBuf^), JM^.TxtRead);
        Error := IoResult;
      End;
    End;
    GetChar := TxtBuf^[JM^.TxtPos - JM^.TxtBufStart];
    Inc(JM^.TxtPos);
  End;
End;

{ Initialize the message reader. }
Procedure TMsgBaseJAM.MsgStartUp;
  Var
    SubCtr: LongInt;  { Argument to SubFieldPTR }
    SubPtr: SubFieldPTR;  { Result of SubFieldPTR }
    NumRead: Word;  { Bytes or records read }
    DT: DateTime;  { Date and time stamp }
    IdxLoc: LongInt;  { Index lookup data }
    TmpStr: String;
{    TmpAddr: AddrType;}

  Begin
  Error := 0;
  LastSoft := False;
  JM^.MsgFrom := '';
  JM^.MsgTo := '';
  JM^.MsgSubj := '';
  JM^.TxtSubChars := 0;
  If SeekFound Then Begin
    Error := ReReadIdx(IdxLoc);
    If Error = 0 Then Begin
      Seek(JM^.HdrFile, JamIdx^[IdxLoc - JM^.IdxStart].HdrLoc);
      Error := IoResult;
    End;
    If Error = 0 Then Begin
      BlockRead(JM^.HdrFile, MsgHdr^, SizeOf(MsgHdr^), NumRead);
      Error := IoResult;
    End;
    If Error = 0 Then Begin
      UnixToDateTime(MsgHdr^.JamHdr.DateWritten, DT);

      JM^.MsgDate := FormatDateTime(DT, 'MM-DD-YY');
      JM^.MsgTime := FormatDateTime(DT, 'HH:II');

      SubCtr := 1;
      While ((SubCtr <= MsgHdr^.JamHdr.SubFieldLen) and
      (SubCtr < JamSubBufSize)) Do
        Begin
        SubPtr := SubFieldPTR(@MsgHdr^.SubBuf[SubCtr]);
        Inc(SubCtr, SubPtr^.DataLen + 8);
        Case(SubPtr^.LoId) Of
          0: Begin
             FillChar(JM^.Orig, SizeOf(JM^.Orig), #0);
             TmpStr[0] := Chr(SubPtr^.DataLen and $ff);
             If Ord(TmpStr[0]) > 128 Then TmpStr[0] := #128;
             Move(SubPtr^.Data, TmpStr[1], Ord(TmpStr[0]));
             If strStr2Addr(TmpStr, JM^.Orig) Then;
             End;
          1: Begin
             FillChar(JM^.Dest, SizeOf(JM^.Dest), #0);
             TmpStr[0] := Chr(SubPtr^.DataLen and $ff);
             If Ord(TmpStr[0]) > 128 Then
               TmpStr[0] := #128;
             Move(SubPtr^.Data, TmpStr[1], Ord(TmpStr[0]));
            If strStr2Addr(TmpStr, JM^.Dest) Then;
             End;
          2: Begin
             JM^.MsgFrom[0] := Chr(SubPtr^.DataLen and $ff);
             If Ord(JM^.MsgFrom[0]) > 65 Then
               JM^.MsgFrom[0] := #65;
             Move(SubPtr^.Data, JM^.MsgFrom[1], Ord(JM^.MsgFrom[0]));
             End;
          3: Begin
             JM^.MsgTo[0] := Chr(SubPtr^.DataLen and $ff);
             If Ord(JM^.MsgTo[0]) > 65 Then JM^.MsgTo[0] := #65;
             Move(SubPtr^.Data, JM^.MsgTo[1], Ord(JM^.MsgTo[0]));
             End;

          6: Begin
             JM^.MsgSubj[0] := Chr(SubPtr^.DataLen and $ff);
             If Ord(JM^.MsgSubj[0]) > 100 Then
               JM^.MsgSubj[0] := #100;
             Move(SubPtr^.Data, JM^.MsgSubj[1], Ord(JM^.MsgSubj[0]));
             End;

          9: Begin
               If IsFAttach Then Begin
                 JM^.MsgSubj[0] := Chr(SubPtr^.DataLen and $ff);
                 If Ord(JM^.MsgSubj[0]) > 100 Then
                   JM^.MsgSubj[0] := #100;
                 Move(SubPtr^.Data, JM^.MsgSubj[1], Ord(JM^.MsgSubj[0]));
               End
             End;
          11: Begin
             If IsFileReq Then
               Begin
               JM^.MsgSubj[0] := Chr(SubPtr^.DataLen and $ff);
               If Ord(JM^.MsgSubj[0]) > 100 Then
                 JM^.MsgSubj[0] := #100;
               Move(SubPtr^.Data, JM^.MsgSubj[1], Ord(JM^.MsgSubj[0]));
               End
             End;

          End;
        End;
      End;
    End;
  End;

{ Position the reader at the start of the text. }
Procedure TMsgBaseJAM.MsgTxtStartUp;
Begin
  LastSoft   := False;
  JM^.TxtEnd := MsgHdr^.JamHdr.TextOfs + MsgHdr^.JamHdr.TextLen - 1;

  If JM^.TxtSubChars > 0 Then
    JM^.TxtPos := - JM^.TxtSubChars
  Else
    JM^.TxtPos := MsgHdr^.JamHdr.TextOfs;
End;

{ Read a line of message text. }
Function TMsgBaseJAM.GetString(MaxLen: Word): String;
  Var
    WPos: LongInt;  { Write position }
    WLen: Byte;  { Result of CurrLen }
    StrDone: Boolean;  { Line complete }

    ReservedWrap: Boolean;  { Space held for wrapping }
    StartSoft: Boolean;  { Result of LastSoft }
    CurrLen: Word;  { Current line length }
    StartPos: LongInt;  { Range in the input stream }

    TmpCh: Char;

  Begin
  StrDone := False;
  CurrLen := 0;
  StartPos := JM^.TxtPos;

  WPos := 0;
  WLen := 0;
  StartSoft := LastSoft;
  LastSoft := True;
  TmpCh := GetChar;
  While ((Not StrDone) And (CurrLen < MaxLen) And (Not EOM)) Do Begin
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
              WPos := JM^.TxtPos;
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
      TmpCh := GetChar;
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
        Dec(JM^.TxtPos);
        End
      Else
        Begin
        GetString[0] := Chr(WLen);
        JM^.TxtPos := WPos;
        End;
      End;
  End;

{ Test whether the message text is exhausted. }
Function TMsgBaseJAM.EOM: Boolean;
  Begin
  EOM := (((JM^.TxtPos < MsgHdr^.JamHdr.TextOfs) Or
    (JM^.TxtPos > JM^.TxtEnd)) And (JM^.TxtPos >= 0));
  End;

{ Return the sender name. }
Function TMsgBaseJAM.GetFrom: String;
  Begin
  GetFrom := JM^.MsgFrom;
  End;

{ Return the recipient name. }
Function TMsgBaseJAM.GetTo: String;
  Begin
  GetTo := JM^.MsgTo;
  End;

{ Return the subject line. }
Function TMsgBaseJAM.GetSubj: String;
  Begin
  GetSubj := JM^.MsgSubj;
  End;

{ Return the delivery cost. }
Function TMsgBaseJAM.GetCost: Word;
  Begin
  GetCost := MsgHdr^.JamHdr.Cost;
  End;

{ Return the message date. }
Function TMsgBaseJAM.GetDate: String;
  Begin
  GetDate := JM^.MsgDate;
  End;

{ Return the message time. }
Function TMsgBaseJAM.GetTime: String;
  Begin
  GetTime := JM^.MsgTime;
  End;

{ Return the parent message number. }
Function TMsgBaseJAM.GetRefer: LongInt;
  Begin
  GetRefer := MsgHdr^.JamHdr.ReplyTo;
  End;

{ Return the related message number. }
Function TMsgBaseJAM.GetSeeAlso: LongInt;
  Begin
  GetSeeAlso := MsgHdr^.JamHdr.ReplyFirst;
  End;

{ Return the message number. }
Function TMsgBaseJAM.GetMsgNum: LongInt;
  Begin
  GetMsgNum := MsgHdr^.JamHdr.MsgNum;
  End;

{ Return the origin address. }
Procedure TMsgBaseJAM.GetOrig(Var Addr: EchoAddrRec);
  Begin
  Addr := JM^.Orig;
  End;

{ Return the destination address. }
Procedure TMsgBaseJAM.GetDest(Var Addr: EchoAddrRec);
  Begin
  Addr := JM^.Dest;
  End;

{ Return the message length. }
Function TMsgBaseJAM.GetTextLen : LongInt;
Begin
  GetTextLen := MsgHdr^.JamHdr.TextLen;
End;

{ Test the local message flag. }
Function TMsgBaseJAM.IsLocal: Boolean;
  Begin
  IsLocal := (MsgHdr^.JamHdr.Attr1 and Jam_Local) <> 0;
  End;

{ Test the crash mail flag. }
Function TMsgBaseJAM.IsCrash: Boolean;
  Begin
  IsCrash := (MsgHdr^.JamHdr.Attr1 and Jam_Crash) <> 0;
  End;

{ Test the delete-after-send flag. }
Function TMsgBaseJAM.IsKillSent: Boolean;
  Begin
  IsKillSent := (MsgHdr^.JamHdr.Attr1 and Jam_KillSent) <> 0;
  End;

{ Test the sent flag. }
Function TMsgBaseJAM.IsSent: Boolean;
  Begin
  IsSent := (MsgHdr^.JamHdr.Attr1 and Jam_Sent) <> 0;
  End;

{ Test the file attachment flag. }
Function TMsgBaseJAM.IsFAttach: Boolean;
  Begin
  IsFAttach := (MsgHdr^.JamHdr.Attr1 and Jam_FAttch) <> 0;
  End;

{ Test the receipt request flag. }
Function TMsgBaseJAM.IsReqRct: Boolean;
  Begin
  IsReqRct := (MsgHdr^.JamHdr.Attr1 and Jam_RcptReq) <> 0;
  End;

{ Test the audit request flag. }
Function TMsgBaseJAM.IsReqAud: Boolean;
  Begin
  IsReqAud := (MsgHdr^.JamHdr.Attr1 and Jam_ConfmReq) <> 0;
  End;

{ Test the return receipt flag. }
Function TMsgBaseJAM.IsRetRct: Boolean;
  Begin
  IsRetRct := False;
  End;

{ Test the file request flag. }
Function TMsgBaseJAM.IsFileReq: Boolean;
  Begin
  IsFileReq := (MsgHdr^.JamHdr.Attr1 and Jam_Freq) <> 0;
  End;

{ Test the received flag. }
Function TMsgBaseJAM.IsRcvd: Boolean;
  Begin
  IsRcvd := (MsgHdr^.JamHdr.Attr1 and Jam_Rcvd) <> 0;
  End;

{ Test the private message flag. }
Function TMsgBaseJAM.IsPriv: Boolean;
  Begin
  IsPriv := (MsgHdr^.JamHdr.Attr1 and Jam_Priv) <> 0;
  End;

{ Test the deletion flag. }
Function TMsgBaseJAM.IsDeleted: Boolean;
  Begin
  IsDeleted := (MsgHdr^.JamHdr.Attr1 and Jam_Deleted) <> 0;
  End;

{ Test the echo status. }
Function TMsgBaseJAM.IsEchoed: Boolean;
  Begin
  IsEchoed := True;
  End;

{ Position at the first matching message. }
Procedure TMsgBaseJAM.SeekFirst(MsgNum: LongInt);
  Begin
  JM^.CurrMsgNum := MsgNum - 1;
  If JM^.CurrMsgNum < (JM^.BaseHdr.BaseMsgNum - 1) Then
    JM^.CurrMsgNum := JM^.BaseHdr.BaseMsgNum - 1;
  SeekNext;
  End;

{ Advance to the next matching message. }
Procedure TMsgBaseJAM.SeekNext;
Var
  IdxLoc: LongInt;  { Index lookup data }
Begin
  If JM^.CurrMsgNum <= GetHighMsgNum Then
    Inc(JM^.CurrMsgNum);

  Error := ReReadIdx(IdxLoc);

  While (((JamIdx^[IdxLoc - JM^.IdxStart].HdrLoc < 0) or (JamIdx^[IdxLoc - JM^.IdxStart].MsgToCrc = -1)) And
    (JM^.CurrMsgNum <= GetHighMsgNum)) Do Begin
    Inc(JM^.CurrMsgNum);
    Error := ReReadIdx(IdxLoc);
  End;
End;

{ Move to the preceding message. }
Procedure TMsgBaseJAM.SeekPrior;
Var
  IdxLoc: LongInt;  { Index lookup data }
Begin
  If JM^.CurrMsgNum >= JM^.BaseHdr.BaseMsgNum Then
    Dec(JM^.CurrMsgNum);

  Error := ReReadIdx(IdxLoc);

  If JM^.CurrMsgNum >= JM^.BaseHdr.BaseMsgNum Then
    While (((JamIdx^[IdxLoc - JM^.IdxStart].HdrLoc < 0) or (JamIdx^[IdxLoc - JM^.IdxStart].MsgToCrc =
    -1)) And (JM^.CurrMsgNum >= JM^.BaseHdr.BaseMsgNum)) Do Begin
      Dec(JM^.CurrMsgNum);
      Error := ReReadIdx(IdxLoc);
    End;
End;

{ Report whether the message search succeeded. }
Function TMsgBaseJAM.SeekFound: Boolean;
Begin
  SeekFound := ((JM^.CurrMsgNum >= JM^.BaseHdr.BaseMsgNum) and (JM^.CurrMsgNum <= GetHighMsgNum));
End;

{ Return the message location. }
Function TMsgBaseJAM.GetMsgLoc: LongInt;
Begin
  GetMsgLoc := GetMsgNum;
End;

{ Set the message location. }
Procedure TMsgBaseJAM.SetMsgLoc(ML: LongInt);
  Begin
  JM^.CurrMsgNum := ML;
  End;

{ Find the first message addressed to the reader. }
Procedure TMsgBaseJAM.YoursFirst(Name: String; Handle: String);
Begin
  JM^.YourName   := Name;
  JM^.YourHdl    := Handle;
  JM^.NameCrc    := JamStrCrc(Name);
  JM^.HdlCrc     := JamStrCrc(Handle);
  JM^.CurrMsgNum := JM^.BaseHdr.BaseMsgNum - 1;
  YoursNext;
End;

{ Find the next message addressed to the reader. }
Procedure TMsgBaseJAM.YoursNext;
Var
  Found   : Boolean;  { Match located }
  IdxLoc  : LongInt;  { Index lookup data }
  NumRead: Word;  { Bytes or records read }
  SubCtr  : LongInt;  { Argument to SubFieldPTR }
  SubPtr  : SubFieldPTR;  { Result of SubFieldPTR }
Begin
  Error := 0;
  Found := False;

  Inc(JM^.CurrMsgNum);
  While ((Not Found) and (JM^.CurrMsgNum <= GetHighMsgNum) And (Error = 0)) Do Begin
    Error := ReReadIdx(IdxLoc);
    If Error = 0 Then Begin
      If ((JamIdx^[IdxLoc - JM^.IdxStart].MsgToCrc = JM^.NameCrc) or
      (JamIdx^[IdxLoc - JM^.IdxStart].MsgToCrc = JM^.HdlCrc)) Then Begin
        Seek(JM^.HdrFile, JamIdx^[IdxLoc - JM^.IdxStart].HdrLoc);
        Error := IoResult;
        If Error = 0 Then
          Begin
          BlockRead(JM^.HdrFile, MsgHdr^, SizeOf(MsgHdr^), NumRead);
          Error := IoResult;
          End;
        If ((Error = 0) and (Not IsRcvd)) Then Begin
          SubCtr := 1;
          While ((SubCtr <= MsgHdr^.JamHdr.SubFieldLen) and
          (SubCtr < JamSubBufSize)) Do Begin
            SubPtr := SubFieldPTR(@MsgHdr^.SubBuf[SubCtr]);
            Inc(SubCtr, SubPtr^.DataLen + 8);
            Case(SubPtr^.LoId) Of
              3: Begin
                 JM^.MsgTo[0] := Chr(SubPtr^.DataLen and $ff);
                 If Ord(JM^.MsgTo[0]) > 65 Then
                   JM^.MsgTo[0] := #65;
                 Move(SubPtr^.Data, JM^.MsgTo[1], Ord(JM^.MsgTo[0]));
                 If ((strUpper(JM^.MsgTo) = strUpper(JM^.YourName)) Or
                 (strUpper(JM^.MsgTo) = strUpper(JM^.YourHdl))) Then
                   Found := True;
                 End;
              End;
            End;
          End;
        End;
      End;
    If (Not Found) Then
      Inc(JM^.CurrMsgNum);
    End;
  End;

{ Report whether a personal message was found. }
Function TMsgBaseJAM.YoursFound: Boolean;
  Begin
  YoursFound := ((JM^.CurrMsgNum >= JM^.BaseHdr.BaseMsgNum) and
    (JM^.CurrMsgNum <= GetHighMsgNum));
  End;

{ Prepare a fresh message buffer. }
Procedure TMsgBaseJAM.StartNewMsg;
  Begin
  JM^.TxtBufStart := 0;
  JM^.TxtPos := 0;
  FillChar(MsgHdr^, SizeOf(MsgHdr^), #0);
  MsgHdr^.JamHdr.SubFieldLen := 0;
  MsgHdr^.JamHdr.MsgIdCrc := -1;
  MsgHdr^.JamHdr.ReplyCrc := -1;
  MsgHdr^.JamHdr.PwdCrc := -1;
  JM^.MsgTo := '';
  JM^.MsgFrom := '';
  JM^.MsgSubj := '';
  FillChar(JM^.Orig, SizeOf(JM^.Orig), #0);
  FillChar(JM^.Dest, SizeOf(JM^.Dest), #0);
  JM^.MsgDate := DateDos2Str(CurDateDos, 0);
  JM^.MsgTime := TimeDos2Str(CurDateDos, False);

  End;

{ Check for an existing message base. }
Function TMsgBaseJAM.MsgBaseExists: Boolean;
  Begin
  MsgBaseExists := (FileExist(JM^.MsgPath + '.JHR'));
  End;

{ Read an index entry. }
Function TMsgBaseJAM.ReadIdx: Word;
  Begin
  If JM^.IdxStart < 0 Then JM^.IdxStart := 0;
  Seek(JM^.IdxFile, JM^.IdxStart);
  BlockRead(JM^.IdxFile, JamIdx^, JamIdxBufSize, JM^.IdxRead);
  ReadIdx := IoResult;
  End;

{ Store an index entry. }
Function TMsgBaseJAM.WriteIdx: Word;
  Begin
  Seek(JM^.IdxFile, JM^.IdxStart);
  BlockWrite(JM^.IdxFile, JamIdx^, JM^.IdxRead);
  WriteIdx := IoResult;
  End;

{ Open the message base files. }
Function TMsgBaseJAM.OpenMsgBase: Boolean;
Var
  OpenError : Word;  { I/O status }
Begin
  OpenError     := 0;
  JM^.LockCount := 0;

  Assign(JM^.HdrFile, JM^.MsgPath + '.JHR');
  Assign(JM^.TxtFile, JM^.MsgPath + '.JDT');
  Assign(JM^.IdxFile, JM^.MsgPath + '.JDX');

  FileMode := $42;

  Reset(JM^.HdrFile, 1);

  OpenError := IoResult;

  If OpenError = 0 Then Begin
    Seek(JM^.HdrFile, 1);
    BlockRead(JM^.HdrFile, JM^.BaseHdr.Signature[2] , SizeOf(JM^.BaseHdr) - 1);
    OpenError := IoResult;
  End;

  If OpenError = 0 Then Begin
    FileMode := $42;
    Reset(JM^.TxtFile, 1);
    OpenError := IoResult;
  End;

  If OpenError = 0 Then Begin
    FileMode := $42;
    Reset(JM^.IdxFile, SizeOf(JamIdxType));
    OpenError := IoResult;
  End;

  JM^.IdxStart    := -10;
  JM^.IdxRead     := 0;
  JM^.TxtBufStart := - 10;
  JM^.TxtRead     := 0;
  OpenMsgBase     := (OpenError = 0);
End;

{ Close the message base files. }
Procedure TMsgBaseJAM.CloseMsgBase;
Begin
  Close(JM^.HdrFile);
  Close(JM^.TxtFile);
  Close(JM^.IdxFile);
End;

{ Create an empty message base. }
Function TMsgBaseJAM.CreateMsgBase(MaxMsg: Word; MaxDays: Word): Boolean;
Var
  TmpHdr: ^JamHdrType;
  CreateError: Word;  { Result of WriteFile }
  ReservedWord: Word; { Original stack slot. }

Begin
  CreateError := 0;

  New(TmpHdr);
  If TmpHdr = Nil Then
    CreateError := 500
  Else Begin;
    FillChar(TmpHdr^, SizeOf(TmpHdr^), #0);
    TmpHdr^.Signature[1] :=  'J';
    TmpHdr^.Signature[2] :=  'A';
    TmpHdr^.Signature[3] :=  'M';
    TmpHdr^.BaseMsgNum := 1;
    TmpHdr^.Created := DosToUnix(CurDateDos);
    TmpHdr^.PwdCrc := -1;
    CreateError := WriteFile(JM^.MsgPath + '.JHR', TmpHdr^, SizeOf(TmpHdr^));
    Dispose(TmpHdr);
    If CreateError = 0 Then
      CreateError := WriteFile(JM^.MsgPath + '.JLR', CreateError, 0);
    If CreateError = 0 Then
      CreateError := WriteFile(JM^.MsgPath + '.JDT', CreateError, 0);
    If CreateError = 0 Then
      CreateError := WriteFile(JM^.MsgPath + '.JDX', CreateError , 0);
    If IoResult <> 0 Then;
  End;
  CreateMsgBase := CreateError = 0;
End;

{ Set the mail category. }
Procedure TMsgBaseJAM.SetMailType(MT: MsgMailType);
  Begin
  JM^.MailType := MT;
  End;

{ Return the subarea number. }
Function TMsgBaseJAM.GetSubArea: Word;
  Begin
  GetSubArea := 0;
  End;

{ Update the stored message header. }
Procedure TMsgBaseJAM.ReWriteHdr;
Var
  IdxLoc: LongInt;  { Index lookup data }

Begin
  If LockMsgBase Then
    Error := 0
  Else
    Error := 5;
  Error := ReReadIdx(IdxLoc);
  If Error = 0 Then Begin
    Seek(JM^.HdrFile, JamIdx^[IdxLoc - JM^.IdxStart].HdrLoc);
    Error := IoResult;
  End;
  If Error = 0 Then Begin
    BlockWrite(JM^.HdrFile, MsgHdr^.JamHdr, SizeOf(MsgHdr^.JamHdr));
    Error := IoResult;
  End;
  If UnLockMsgBase Then;
End;

{ Mark the message for deletion. }
Procedure TMsgBaseJAM.DeleteMsg;
Var
  DelError : Word;  { Result of ReReadIdx }
  IdxLoc   : LongInt;  { Index lookup data }
Begin
  If Not IsDeleted Then Begin
    If LockMsgBase Then
      DelError := 0
    Else
      DelError := 5;
    If DelError = 0 Then Begin
      SetAttr1(Jam_Deleted, True);
      Dec(JM^.BaseHdr.ActiveMsgs);
      DelError := ReReadIdx(IdxLoc);
    End;
    If DelError = 0 Then ReWriteHdr;
    If DelError = 0 Then Begin
      Inc(JM^.BaseHdr.ModCounter);
{these three were commented out for some reason }
      JamIdx^[IdxLoc - JM^.IdxStart].MsgToCrc := -1;
      JamIdx^[IdxLoc - JM^.IdxStart].HdrLoc := -1;
      If WriteIdx = 0 Then;
    End;
    If UnLockMsgBase Then;
  End;
End;

{ Return the message count. }
Function TMsgBaseJAM.NumberOfMsgs: LongInt;
Begin
  NumberOfMsgs := JM^.BaseHdr.ActiveMsgs;
End;

{ Find the reader position record. }
Function TMsgBaseJAM.FindLastRead(Var LastFile: File; UNum: LongInt): LongInt;
  Const
    LastSize = 100;

  Type LastArray = Array[1..LastSize] of JamLastType;

  Var
    LastBuf: ^LastArray;  { Block transfer data }
    LastError: Word;  { I/O status }
    NumRead: Word;  { Bytes or records read }
    Found: Boolean;  { Match located }
    i: Word;
    LastStart: LongInt;  { File position }

  Begin
  FindLastRead := -1;
  Found := False;
  New(LastBuf);
  Seek(LastFile, 0);
  LastError := IoResult;
  While ((Not Eof(LastFile)) and (LastError = 0) And (Not Found)) Do
    Begin
    LastStart := FilePos(LastFile);
    BlockRead(LastFile, LastBuf^, LastSize, NumRead);
    LastError := IoResult;
    For i := 1 to NumRead Do Begin
      If LastBuf^[i].UserNum = UNum Then
        Begin
        Found := True;
        FindLastRead := LastStart + i - 1;
        End;
      End;
    End;
  Dispose(LastBuf);
  End;

{ Return the last-read message number. }
Function TMsgBaseJAM.GetLastRead(UNum: LongInt): LongInt;
Var
  RecNum: LongInt;  { Result of FindLastRead }
  LastFile: File;  { Input binary file }
  TmpLast: JamLastType;
Begin
  Assign(LastFile, JM^.MsgPath + '.JLR');
  FileMode := $42;
  Reset(LastFile, SizeOf(JamLastType));
  Error := IoResult;
  RecNum := FindLastRead(LastFile, UNum);
  If RecNum >= 0 Then Begin
    Seek(LastFile, RecNum);
    If Error = 0 Then Begin
      BlockRead(LastFile, TmpLast, 1);
      Error := IoResult;
      GetLastRead := TmpLast.HighRead;
    End;
  End Else
    GetLastRead := 0;

  Close(LastFile);
  Error := IoResult;
End;

{ Set the last-read message number. }
Procedure TMsgBaseJAM.SetLastRead(UNum: LongInt; LR: LongInt);
  Var
    RecNum: LongInt;  { Result of FindLastRead }
    LastFile: File;  { Working binary file }
    TmpLast: JamLastType;

  Begin
  Assign(LastFile, JM^.MsgPath + '.JLR');
  FileMode := $42;
  Reset(LastFile, SizeOf(JamLastType));
  Error := IoResult;
  RecNum := FindLastRead(LastFile, UNum);
  If RecNum >= 0 Then Begin
    Seek(LastFile, RecNum);
    If Error = 0 Then Begin
      BlockRead(LastFile, TmpLast, 1);
      Error := IoResult;
      TmpLast.HighRead := LR;
      TmpLast.LastRead := LR;
      If Error = 0 Then Begin
        Seek(LastFile, RecNum);
        Error := IoResult;
      End;
      If Error = 0 Then Begin
        BlockWrite(LastFile, TmpLast, 1);
        Error := IoResult;
      End;
    End;
  End Else Begin
    TmpLast.UserNum := UNum;
    TmpLast.HighRead := Lr;
    TmpLast.NameCrc := UNum;
    TmpLast.LastRead := Lr;
    Seek(LastFile, FileSize(LastFile));
    Error := IoResult;
    If Error = 0 Then Begin
      BlockWrite(LastFile, TmpLast, 1);
      Error := IoResult;
    End;
  End;
  Close(LastFile);
  Error := IoResult;
End;

{ Return the message text position. }
Function TMsgBaseJAM.GetTxtPos: LongInt;
Begin
  GetTxtPos := JM^.TxtPos;
End;

{ Set the position in the message text. }
Procedure TMsgBaseJAM.SetTxtPos(TP: LongInt);
Begin
  JM^.TxtPos := TP;
End;

{ Lock the base for updates. }
Function TMsgBaseJAM.LockMsgBase: Boolean;
Var
  LockError: Word;  { Result of LockFileRegion }
Begin
  LockError := 0;
  If JM^.LockCount = 0 Then Begin
    If LockError = 0 Then
      LockError := LockFileRegion(JM^.HdrFile, 0, 1);
    If LockError = 0 Then Begin
      Seek(JM^.HdrFile, 0);
      LockError := IoResult;
    End;
    If LockError = 0 Then Begin
      BlockRead(JM^.HdrFile, JM^.BaseHdr , SizeOf(JM^.BaseHdr));
      LockError := IoResult;
    End;
  End;
  Inc(JM^.LockCount);
  LockMsgBase := (LockError = 0);
End;

{ Release the message base lock. }
Function TMsgBaseJAM.UnLockMsgBase: Boolean;
Var
  LockError: Word;  { Result of UnlockFileRegion }
Begin
  LockError := 0;
  If JM^.LockCount > 0 Then Dec(JM^.LockCount);
  If JM^.LockCount = 0 Then Begin
    If LockError = 0 Then
      LockError := UnlockFileRegion(JM^.HdrFile, 0, 1);
    If LockError = 0 Then Begin
      Seek(JM^.HdrFile, 0);
      LockError := IoResult;
    End;
    If LockError = 0 Then Begin
      BlockWrite(JM^.HdrFile, JM^.BaseHdr, SizeOf(JM^.BaseHdr));
      LockError := IoResult;
    End;
  End;
  UnLockMsgBase := (LockError = 0);
End;

{SetSeeAlso/GetSeeAlso provided by 2:201/623@FidoNet Jonas@iis.bbs.bad.se}

{ Set the next reply reference. }
Procedure TMsgBaseJAM.SetNextSeeAlso(SAlso: LongInt);
Begin
  MsgHdr^.JamHdr.ReplyNext := SAlso;
End;

{ Return the next reply reference. }
Function TMsgBaseJAM.GetNextSeeAlso: LongInt;
Begin
  GetNextSeeAlso := MsgHdr^.JamHdr.ReplyNext;
End;

{ Refresh the cached index entry. }
Function TMsgBaseJAM.ReReadIdx(Var IdxLoc : LongInt) : Word;
Begin
  ReReadIdx := 0;
  IdxLoc := JM^.CurrMsgNum - JM^.BaseHdr.BaseMsgNum;
  If ((IdxLoc < JM^.IdxStart) OR (IdxLoc >= (JM^.IdxStart+JM^.IdxRead))) Then Begin
    JM^.IdxStart := IdxLoc - 30;
    If JM^.IdxStart < 0 Then JM^.IdxStart := 0;
    ReReadIdx := ReadIdx;
  End;
End;

End.
