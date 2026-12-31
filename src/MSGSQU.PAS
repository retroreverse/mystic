{ Squish message frames and indexes. }
Unit MSGSQU;

{$A+,F+,G+,S-,I-,B-,R-}

Interface

Uses
  MSGABS,
  MCommon, Records,
  DOS;

Const
  SqHdrId     = $AFAE4453;
  SqLinkNext  = 0;
  SqLinkPrev  = 1;
  SqNullFrame = 0;
  SqFrameMsg  = 0;
  SqFrameFree = 1;
  SqFrameRLE  = 2;
  SqFrameLZW  = 3;
  SqFromSize  = 36;
  SqToSize    = 36;
  SqSubjSize  = 72;
  SqMaxReply  = 10;

Type
  SqBaseType = Record
    Len        : Word;  { +0x00 Data length }
    Rsvd1      : Word;  { +0x02 Reserved space }
    NumMsg     : LongInt;  { +0x04 Message count }
    HighMsg    : LongInt;  { +0x08 Highest message number }
    SkipMsg    : LongInt;  { +0x0C Messages protected from expiry }
    HighWater  : LongInt;  { +0x10 High-water mark }
    Uid        : LongInt;  { +0x14 Unique message identifier }
    Base       : String[79];  { +0x18 Message base name }
    BeginFrame : LongInt;  { +0x68 Message chain boundary }
    LastFrame  : LongInt;  { +0x6C Message chain boundary }
    FirstFree  : LongInt;  { +0x70 Free chain boundary }
    LastFree   : LongInt;  { +0x74 Free chain boundary }
    EndFrame   : LongInt;  { +0x78 End of allocated frames }
    MaxMsg     : LongInt;  { +0x7C Message retention limit }
    KeepDays   : Word;  { +0x80 Retention period in days }
    SqHdrSize  : Word;  { +0x82 Squish header size }
    Rsvd2      : Array[1..124] of Byte;  { +0x84 Reserved space }
  End;

  SqFrameHdrType = Record
    Id            : LongInt;  { +0x00 Format identifier }
    NextFrame     : LongInt;  { +0x04 Linked frame offset }
    PrevFrame     : LongInt;  { +0x08 Linked frame offset }
    FrameLength   : LongInt;  { +0x0C Allocated frame size }
    MsgLength     : LongInt;  { +0x10 Stored message length }
    ControlLength : LongInt;  { +0x14 Control data length }
    FrameType     : Word;  { +0x18 Frame allocation state }
    Rsvd          : Word;  { +0x1A Reserved space }
  End;

  SqMsgHdrType = Record
    Attr        : LongInt;  { Display or file attributes }
    MsgFrom     : String[SqFromSize - 1];  { Author name }
    MsgTo       : String[SqToSize - 1];  { Recipient name }
    Subj        : String[SqSubjSize - 1];  { Message subject }
    Orig        : EchoAddrRec;  { Origin address }
    Dest        : EchoAddrRec;  { Destination address }
    DateWritten : LongInt;  { Creation timestamp }
    DateArrived : LongInt;  { Arrival timestamp }
    UtcOffset   : Word;  { Local time adjustment }
    ReplyTo     : LongInt;  { Parent message number }
    Replies     : Array[1..SqMaxReply] of LongInt;  { Reply message identifiers }
    AzDate      : String[19];  { Text form of date }
  End;

  SqIdxType = Record
    Ofs    : LongInt;  { +0x00 Byte offset }
    UMsgId : LongInt;  { +0x04 Unique message identifier }
    Hash   : LongInt;  { +0x08 Recipient name hash }
  End;

Const
  SqIdxArraySize = 5200;

Type
  SqIdxArrayType = Array[1..SqIdxArraySize] of SqIdxType;
  SqIdxPtrType   = ^SqIdxArrayType;

  FreeListType = Record
    FreePos  : LongInt;  { Free frame offset }
    FreeSize : LongInt;  { Available frame bytes }
  End;

Const
  MaxFree = 500;

Type
  FreeArrayType = Array[1..MaxFree] of FreeListType;

Const
  SqBSize : Word = SizeOf(SqBaseType);
  SqFSize : Word = SizeOf(SqFrameHdrType);
  SqMSize : Word = SizeOf(SqMsgHdrType);
  SqISize : Word = SizeOf(SqIdxType);

Const
  SqTxtBufferSize = 16000;

Type
  SqInfoType = Record
    FN              : String[80];  { File name }
    MsgChars        : Array[1..SqTxtBufferSize] of Char;  { Message character data }
    Error           : Word;  { I/O or processing error }
    SqdFile         : File;  { Squish data stream }
    SqIFile         : File;  { Squish index stream }
    SqBase          : SqBaseType;  { Cached Squish base header }
    SqBaseExtra     : Array[1..100] of Char;  { Extended base header data }
    SqdOpened       : Boolean;  { Data file open }
    SqiOpened       : Boolean;  { Index file open }
    SqiAlloc        : Word;  { Allocated index space }
    Locked          : Boolean;  { Exclusive lock held }
    FreeLoaded      : Boolean;  { Free list available }
    HighestFree     : Word;  { Upper free list limit }
    Frame           : SqFrameHdrType;  { Current frame header }
    MsgHdr          : SqMsgHdrType;  { Message header }
    Extra           : Array[1..100] of Char;  { Reserved extension bytes }
    TxtCtr          : Word;  { Text cursor }
    MsgDone         : Boolean;  { Message exhausted }
    CurrIdx         : Word;  { Current index position }
    StrDate         : String[8];  { Formatted timestamp }
    StrTime         : String[8];  { Formatted timestamp }
    CurrentFramePos : LongInt;  { Current frame offset }
    CurrentUID      : LongInt;  { Unique message identifier }
    SName           : String[35];  { Search name }
    SHandle         : String[35];  { Alias search key }
    HName           : LongInt;  { Recipient search hashes }
    HHandle         : LongInt;  { Recipient search hashes }
  End;

Type

  PMsgBaseSquish = ^TMsgBaseSquish;
  TMsgBaseSquish = Object(TMsgBaseAbs)
    SqInfo    : ^SqInfoType;  { Pointer to sq info }
    SqIdx     : ^SqIdxArrayType;  { Pointer to sq idx }
    FreeArray : ^FreeArrayType;  { Pointer to free array }

    Procedure EditMsgInit; Virtual;
    Procedure EditMsgSave; Virtual;

        Constructor Init;
        Destructor Done; Virtual;
        Function        OpenMsgBase: Boolean; Virtual;
        Procedure CloseMsgBase; Virtual;
        Function        CreateMsgBase(MaxMsg: Word; MaxDays: Word): Boolean; Virtual;
        Function        MsgBaseExists: Boolean; Virtual;
        Procedure SetMsgPath(FN: String); Virtual;
        Function        SqdOpen: Boolean; Virtual;
        Function        SqiOpen: Boolean; Virtual;
        Procedure SqdClose; Virtual;
        Procedure SqiClose; Virtual;
        Function        LockMsgBase: Boolean; Virtual;
        Function        UnLockMsgBase: Boolean; Virtual;
        Procedure ReadBase; Virtual;
        Procedure WriteBase; Virtual;
        Function        GetBeginFrame: LongInt; Virtual;
        Function        GetHighWater: LongInt; Virtual;
        Function        GetHighMsgNum: LongInt; Virtual;
        Procedure ReadFrame(FPos: LongInt); Virtual;
        Procedure ReadVarFrame(Var Frame: SqFrameHdrType; FPos: LongInt); Virtual;
        Procedure WriteFrame(FPos: LongInt); Virtual;
        Procedure WriteVarFrame(Var Frame: SqFrameHdrType; FPos: LongInt); Virtual;
        Procedure UnlinkFrame(Var Frame: SqFrameHdrType); Virtual;
        Procedure LinkFrameNext(Var Frame: SqFrameHdrType; OtherFrame: LongInt;
                FramePos: LongInt); Virtual;
        Procedure KillMsg(MsgNum: LongInt);
        Procedure KillExcess;
        Procedure FindFrame(Var FL: LongInt; Var FramePos: LongInt); Virtual;
        Function        GetNextFrame: LongInt; Virtual;
        Procedure ReadMsgHdr(FPos: LongInt); Virtual;
        Procedure WriteMsgHdr(FPos: LongInt); Virtual;
        Procedure WriteText(FPos: LongInt); Virtual;
        Function        SqHashName(Name: String): LongInt; Virtual;
        Procedure StartNewMsg; Virtual;
        Function        GetFrom: String; Virtual;
        Function        GetTo: String; Virtual;
        Function        GetSubj: String; Virtual;
        Function        GetTextLen: LongInt; Virtual;
        Procedure SetFrom(Str: String); Virtual;
        Procedure SetTo(Str: String); Virtual;
        Procedure SetSubj(Str: String); Virtual;
        Procedure SetDate(Str: String); Virtual;
        Procedure SetTime(Str: String); Virtual;
        Function        GetDate: String; Virtual;
        Function        GetTime: String; Virtual;
        Function        GetRefer: LongInt; Virtual;
        Procedure SetRefer(Num: LongInt); Virtual;
        Function        GetSeeAlso: LongInt; Virtual;
        Procedure SetSeeAlso(Num: LongInt); Virtual;
        Procedure ReadText(FPos: LongInt); Virtual;
        Function        GetChar: Char; Virtual;
        Function        GetString(MaxLen: Word): String; Virtual;
        Procedure GetOrig(Var Addr: EchoAddrRec); Virtual;
        Procedure SetOrig(Var Addr: EchoAddrRec); Virtual;
        Procedure GetDest(Var Addr: EchoAddrRec); Virtual;
        Procedure SetDest(Var Addr: EchoAddrRec); Virtual;
        Function        EOM: Boolean; Virtual;

        Procedure InitText; Virtual;
        Procedure DoString(Str: String); Virtual;
        Procedure DoChar(Ch: Char); Virtual;
        Procedure DoStringLn(Str: String); Virtual;
        Function  WriteMsg: Word; Virtual;
        Procedure ReadIdx; Virtual;
        Procedure WriteIdx; Virtual;
        Procedure SeekFirst(MsgNum: LongInt); Virtual;
        Function        GetMsgNum: LongInt; Virtual;
        Procedure SeekNext; Virtual;
        Procedure SeekPrior; Virtual;
        Function        SeekFound: Boolean; Virtual;
        Function        GetIdxFramePos: LongInt; Virtual;
        Function        GetIdxHash: LongInt; Virtual;
        Function        IsLocal: Boolean; Virtual;
        Function        IsCrash: Boolean; Virtual;
        Function        IsKillSent: Boolean; Virtual;
        Function        IsSent: Boolean; Virtual;
        Function        IsFAttach: Boolean; Virtual;

        Function IsReqRct: Boolean; Virtual;
        Function IsReqAud: Boolean; Virtual;
        Function IsRetRct: Boolean; Virtual;
        Function IsFileReq: Boolean; Virtual;
        Function        IsRcvd: Boolean; Virtual;
        Function        IsPriv: Boolean; Virtual;
        Function        IsDeleted: Boolean; Virtual;
        Procedure SetAttr(St: Boolean; Mask: LongInt); Virtual;
        Procedure SetLocal(St: Boolean); Virtual;
        Procedure SetRcvd(St: Boolean); Virtual;
        Procedure SetPriv(St: Boolean); Virtual;
        Procedure SetCrash(St: Boolean); Virtual;
        Procedure SetHold (ST: Boolean); Virtual;
        Procedure SetKillSent(St: Boolean); Virtual;
        Procedure SetSent(St: Boolean); Virtual;
        Procedure SetFAttach(St: Boolean); Virtual;
        Procedure SetReqRct(St: Boolean); Virtual;
        Procedure SetReqAud(St: Boolean); Virtual;
        Procedure SetRetRct(St: Boolean); Virtual;
        Procedure SetFileReq(St: Boolean); Virtual;
        Procedure MsgStartUp; Virtual;
        Procedure MsgTxtStartUp; Virtual;
        Procedure SetMailType(MT: MsgMailType); Virtual;
        Function        GetSubArea: Word; Virtual;
        Procedure ReWriteHdr; Virtual;
        Procedure DeleteMsg; Virtual;
        Procedure LoadFree; Virtual;
        Function        NumberOfMsgs: LongInt; Virtual;
        Procedure SetEcho(ES: Boolean); Virtual;
        Function        IsEchoed: Boolean; Virtual;
        Function        GetLastRead(UNum: LongInt): LongInt; Virtual;
        Procedure SetLastRead(UNum: LongInt; LR: LongInt); Virtual;
        Function        GetMsgLoc: LongInt; Virtual;
        Procedure SetMsgLoc(ML: LongInt); Virtual;
        Function        IdxHighest: LongInt; Virtual;
        Procedure YoursFirst(Name: String; Handle: String); Virtual;
        Procedure YoursNext; Virtual;
        Function        YoursFound: Boolean; Virtual;
        Function        GetMsgDisplayNum: LongInt; Virtual;
        Function        GetTxtPos: LongInt; Virtual;
        Procedure SetTxtPos(TP: LongInt); Virtual;
        End;

Implementation

Uses MStrings, MFileIO;

Const
  SqMsgPriv    = $00001;
  SqMsgCrash   = $00002;
  SqMsgRcvd    = $00004;
  SqMsgSent    = $00008;
  SqMsgFile    = $00010;
  SqMsgFwd     = $00020;
  SqMsgOrphan  = $00040;
  SqMsgKill    = $00080;
  SqMsgLocal   = $00100;
  SqMsgHold    = $00200;
  SqMsgXX2     = $00400;
  SqMsgFreq    = $00800;
  SqMsgRrq     = $01000;
  SqMsgCpt     = $02000;
  SqMsgArq     = $04000;
  SqMsgUrg     = $08000;
  SqMsgScanned = $10000;

{ Initialize the Squish message base. }
Constructor TMsgBaseSquish.Init;
Begin
  New (SqInfo);
  New (FreeArray);

  If ((SqInfo = nil) or (FreeArray = nil)) Then Begin
    If SqInfo <> Nil Then Dispose(SqInfo);
    If FreeArray <> Nil Then Dispose(FreeArray);
    Fail;
    Exit;
  End;

  SqInfo^.SqdOpened  := False;
  SqInfo^.SqiOpened  := False;
  SqInfo^.FN         := '';
  SqInfo^.Error      := 0;
  SqInfo^.Locked     := False;
  SqInfo^.FreeLoaded := False;
  SqInfo^.SqiAlloc   := 0;
End;

{ Release resources for the Squish message base. }
Destructor TMsgBaseSquish.Done;
Begin
  If SqInfo^.SqdOpened Then SqdClose;
  If SqInfo^.SqiOpened Then SqiClose;
  If SqInfo^.SqIAlloc > 0 Then
    If SqIdx <> Nil Then
      FreeMem(SqIdx, SqInfo^.SqiAlloc * SizeOf(SqIdxType));

  Dispose(FreeArray);
  Dispose(SqInfo);
End;

{ Set the message base path. }
Procedure TMsgBaseSquish.SetMsgPath(FN: String);
Begin
        SqInfo^.FN := FExpand(FN);
        If Pos('.', SqInfo^.FN) > 0 Then
                SqInfo^.FN := Copy(SqInfo^.FN,1,Pos('.', SqInfo^.FN) - 1);
End;

{ Open the message base files. }
Function TMsgBaseSquish.OpenMsgBase: Boolean;
Begin
        If SqiOpen Then Begin
                OpenMsgBase := SqdOpen;
                ReadIdx;
        End Else
                OpenMsgBase := False;
End;

{ Open the Squish data file. }
Function TMsgBaseSquish.SqdOpen: Boolean;
Var
        NumRead: Word;  { Bytes or records read }
Begin
        If Not SqInfo^.SqdOpened Then Begin
                Assign(SqInfo^.SqdFile, SqInfo^.FN + '.SQD');
                FileMode := 66;
                If Not ioReset(SqInfo^.SqdFile, 1) Then
                        SqdOpen := False
                Else Begin
                        SqInfo^.SqdOpened := True;
                        SqdOpen := True;
                        If Not ioBlockRead(SqInfo^.SqdFile, SqInfo^.SqBase, 2, NumRead) Then
                                SqdOpen := False
                        Else Begin
                                If SqInfo^.SqBase.Len = 0 Then
                                        SqInfo^.SqBase.Len := SqBSize;
                                If SqInfo^.SqBase.Len > (SizeOf(SqBaseType) + 100) Then
                                        SqdOpen := False
                                Else Begin
                                        SqBSize := SqInfo^.SqBase.Len;
                                        ReadBase;
                                End;
                        End;
                End;
        End Else
                SqdOpen := True;
        End;

{ Open the Squish index file. }
Function TMsgBaseSquish.SqiOpen: Boolean;
Begin
        If Not SqInfo^.SqiOpened Then Begin
                Assign(SqInfo^.SqiFile, SqInfo^.FN + '.SQI');
                FileMode := $42;

                If Not ioReset(SqInfo^.SqiFile, SizeOf(SqIdxType)) Then
                        SqiOpen := False
                Else Begin
                        SqInfo^.SqiOpened := True;
                        SqiOpen := True;
                End;
        End Else
                SqiOpen := True;
        End;

{ Close the message base files. }
Procedure TMsgBaseSquish.CloseMsgBase;
Begin
  SqdClose;
  SqiClose;
  FileMode := $42;
End;

{ Create an empty message base. }
Function TMsgBaseSquish.CreateMsgBase(MaxMsg: Word; MaxDays: Word): Boolean;
Begin
  If Not SqInfo^.SqdOpened Then Begin
    FillChar(SqInfo^.SqBase, SizeOf(SqInfo^.SqBase), 0);
    SqInfo^.SqBase.Len       := 256;
    SqInfo^.SqBase.SqHdrSize := SqFSize;
    SqInfo^.SqBase.UID       := 1;
    SqInfo^.SqBase.NumMsg    := 0;
    SqInfo^.SqBase.Base      := SqInfo^.FN;
    StrToBuf(SqInfo^.FN, 78, SqInfo^.SqBase.Base);

    SqInfo^.SqBase.MaxMsg   := MaxMsg;
    SqInfo^.SqBase.KeepDays := MaxDays;
    SqInfo^.SqBase.EndFrame := SqInfo^.SqBase.Len;

    CreateMsgBase := (WriteFile(SqInfo^.FN + '.SQD', SqInfo^.SqBase, SqInfo^.SqBase.Len) = 0);
    If WriteFile(SqInfo^.FN + '.SQI', SqInfo^.SqBase, 0) = 0 Then;
    If WriteFile(SqInfo^.FN + '.SQL', SqInfo^.SqBase, 0) = 0 Then;
  End Else
    CreateMsgBase := False;
End;

{ Check for an existing message base. }
Function TMsgBaseSquish.MsgBaseExists: Boolean;
Begin
  MsgBaseExists := FileExist(SqInfo^.FN + '.SQD');
End;

{ Close the Squish data file. }
Procedure TMsgBaseSquish.SqdClose;
Begin
  If SqInfo^.SqdOpened Then Close(SqInfo^.SqdFile);
  If IOResult <> 0 Then;
  SqInfo^.SqdOpened := False;
End;

{ Lock the base for updates. }
Function TMsgBaseSquish.LockMsgBase: Boolean;
Begin
  If Not SqInfo^.Locked Then Begin
    SqInfo^.Locked := LockFileRegion(SqInfo^.SqdFile, 0, 1) = 0;
    LockMsgBase := SqInfo^.Locked;
    ReadBase;
    ReadIdx;
    SqInfo^.FreeLoaded := False;
  End;
End;

{ Release the message base lock. }
Function TMsgBaseSquish.UnLockMsgBase: Boolean;
Begin
  If SqInfo^.Locked Then Begin
    WriteBase;
    WriteIdx;
    SqInfo^.Locked := not UnlockFileRegion(SqInfo^.SqdFile, 0, 1) < 2;

    UnLockMsgBase  := Not SqInfo^.Locked;
  End;
End;

{ Close the Squish index file. }
Procedure TMsgBaseSquish.SqiClose;
Begin
  If SqInfo^.SqiOpened Then Close(SqInfo^.SqiFile);
  If IoResult <> 0 Then;
  SqInfo^.SqiOpened := False;
End;

{ Read the base header. }
Procedure TMsgBaseSquish.ReadBase;
Var
  NumRead: Word;  { Bytes or records read }
Begin
  Seek (SqInfo^.SqdFile, 0);
  If Not ioBlockRead(SqInfo^.SqdFile, SqInfo^.SqBase, SqBSize, NumRead) Then
    SqInfo^.Error := ioCode;

  If SqInfo^.SqBase.SqHdrSize = 0 Then
    SQInfo^.SqBase.SqHdrSize := SqFSize;

  SqFSize := SqInfo^.SqBase.SqHdrSize;
End;

{ Store the base header. }
Procedure TMsgBaseSquish.WriteBase;
Begin
  Seek (SqInfo^.SqdFile, 0);

  If Not ioBlockWrite(SqInfo^.SqdFile, SqInfo^.SqBase, SQBSize) Then
    SqInfo^.Error := ioCode;
End;

{ Prepare a fresh message buffer. }
Procedure TMsgBaseSquish.StartNewMsg;
Begin
  FillChar (SqInfo^.MsgHdr, SizeOf(SqInfo^.MsgHdr), 0);
  FillChar (SqInfo^.Frame, SizeOf(SqInfo^.Frame),   0);

  SqInfo^.TxtCtr  := 0;
  SqInfo^.StrDate := '';
  SqInfo^.StrTime := '';
End;

{ Return the sender name. }
Function TMsgBaseSquish.GetFrom: String;
Begin
        GetFrom := BufToStr(SqInfo^.MsgHdr.MsgFrom, 35);
End;

{ Return the recipient name. }
Function TMsgBaseSquish.GetTo: String;
Begin
        GetTo := BufToStr(SqInfo^.MsgHdr.MsgTo, 35);
End;

{ Return the subject line. }
Function TMsgBaseSquish.GetSubj: String;
Begin
        GetSubj := BufToStr(SqInfo^.MsgHdr.Subj, 72);
End;

{ Return the message length. }
Function TMsgBaseSquish.GetTextLen: LongInt;
Begin
        GetTextLen := SqInfo^.TxtCtr;
End;

{ Set the sender name. }
Procedure TMsgBaseSquish.SetFrom(Str: String);
Begin
        StrToBuf(Str, 35, SqInfo^.MsgHdr.MsgFrom);
End;

{ Set the recipient name. }
Procedure TMsgBaseSquish.SetTo(Str: String);
Begin
        StrToBuf(Str,35, SqInfo^.MsgHdr.MsgTo);
End;

{ Set the subject line. }
Procedure TMsgBaseSquish.SetSubj(Str: String);
Begin
        StrToBuf(Str,72, SqInfo^.MSgHdr.Subj);
End;

{ Return the message date. }
Function TMsgBaseSquish.GetDate: String;
Var
        TmpDate: LongInt;
Begin
        TmpDate := (SqInfo^.MsgHdr.DateWritten shr 16) +
         ((SqInfo^.MsgHdr.DateWritten and $ffff) shl 16);
        GetDate := DateDos2Str(TmpDate, 0);
End;

{ Return the message time. }
Function TMsgBaseSquish.GetTime: String;
Var
        TmpDate: LongInt;
Begin
        TmpDate := (SqInfo^.MsgHdr.DateWritten shr 16) +
         ((SqInfo^.MsgHdr.DateWritten and $ffff) shl 16);
        GetTime := TimeDos2Str(TmpDate, False);
End;

{ Set the message date. }
Procedure TMsgBaseSquish.SetDate(Str: String);
Begin
        SqInfo^.StrDate := Copy(Str,1,8);
End;

{ Set the message time. }
Procedure TMsgBaseSquish.SetTime(Str: String);
Begin
        SqInfo^.StrTime := Copy(Str,1,8);
End;

{ Return the origin address. }
Procedure TMsgBaseSquish.GetOrig(Var Addr: EchoAddrRec);
Begin
        Addr := SqInfo^.MsgHdr.Orig;
End;

{ Set the origin address. }
Procedure TMsgBaseSquish.SetOrig(Var Addr: EchoAddrRec);
Begin
        SqInfo^.MsgHdr.Orig := Addr;
End;

{ Return the destination address. }
Procedure TMsgBaseSquish.GetDest(Var Addr: EchoAddrRec);
Begin
        Addr := SqInfo^.MsgHdr.Dest;
End;

{ Set the destination address. }
Procedure TMsgBaseSquish.SetDest(Var Addr: EchoAddrRec);
Begin
        SqInfo^.MsgHdr.Dest := Addr;
End;

{ Compute the Squish name hash. }
Function TMsgBaseSquish.SqHashName(Name: String): LongInt;
Var
        Hash            : LongInt;  { Recipient name hash }
        Tmp             : LongInt;
        Counter : Word;  { Running count }
Begin
        Hash            := 0;
        Counter := 1;
        While Counter <= Length(Name) Do Begin
                Hash := (Hash shl 4) + Ord(LoCase(Name[Counter]));
                Tmp := Hash and $F0000000;
                If (Tmp <> 0) Then Hash := (Hash or (Tmp shr 24)) or Tmp;
                Inc(Counter);
        End;
        SqHashName := Hash and $7fffffff;
End;

{ Read a message frame. }
Procedure TMsgBaseSquish.ReadFrame(FPos: LongInt);
Begin
        ReadVarFrame(SqInfo^.Frame, FPos);
End;

{ Read variable frame data. }
Procedure TMsgBaseSquish.ReadVarFrame(Var Frame: SqFrameHdrType; FPos: LongInt);
Var
        NumRead: Word;  { Bytes or records read }
Begin
        Seek(SqInfo^.SqdFile, FPos);
        SqInfo^.Error := IoResult;
        If SqInfo^.Error = 0 Then Begin
                If Not ioBlockRead(SqInfo^.SqdFile, Frame, SizeOf(SqFrameHdrType), NumRead) Then
                        SqInfo^.Error := ioCode;
        End;
End;

{ Store a message frame. }
Procedure TMsgBaseSquish.WriteFrame(FPos: LongInt);
Begin
        WriteVarFrame(SqInfo^.Frame, FPos);
End;

{ Store variable frame data. }
Procedure TMsgBaseSquish.WriteVarFrame(Var Frame: SqFrameHdrType; FPos: LongInt);
Begin
        Seek(SqInfo^.SqdFile, FPos);
        SqInfo^.Error := IoResult;
        If SqInfo^.Error = 0 Then Begin
                If Not ioBlockWrite(SqInfo^.SqdFile, Frame, SizeOf(SqFrameHdrType)) Then
                        SqInfo^.Error := ioCode;
        End;
End;

{ Detach a frame from the chain. }
Procedure TMsgBaseSquish.UnlinkFrame(Var Frame: SqFrameHdrType);
Var
        TmpFrame: SqFrameHdrType;
Begin
        If Frame.PrevFrame <> 0 Then Begin
                ReadVarFrame(TmpFrame, Frame.PrevFrame);
                TmpFrame.NextFrame := Frame.NextFrame;
                WriteVarFrame(TmpFrame, Frame.PrevFrame);
        End;
        If Frame.NextFrame <> 0 Then Begin
                ReadVarFrame(TmpFrame, Frame.NextFrame);
                TmpFrame.PrevFrame := Frame.PrevFrame;
                WriteVarFrame(TmpFrame, Frame.NextFrame);
        End;
End;

{ Load the free frame information. }
Procedure TMsgBaseSquish.LoadFree;
Var
  i        : Word;
  TmpFrame : SqFrameHdrType;
  TmpPos   : LongInt;
Begin
        For i := 1 to MaxFree Do Begin
                FreeArray^[i].FreePos  := 0;
                FreeArray^[i].FreeSize := 0;
        End;
        SqInfo^.FreeLoaded := True;
        i := 0;
        TmpPos := SqInfo^.SqBase.FirstFree;
        While ((TmpPos <> 0) and (i < MaxFree)) Do Begin
                ReadVarFrame(TmpFrame, TmpPos);
                Inc(i);
                FreeArray^[i].FreeSize := TmpFrame.FrameLength;
                FreeArray^[i].FreePos  := TmpPos;
                TmpPos                                                           := TmpFrame.NextFrame;
        End;
        SqInfo^.HighestFree := i;
End;

{ Locate a suitable frame. }
Procedure TMsgBaseSquish.FindFrame(Var FL: LongInt; Var FramePos: LongInt);
Var
        TmpFrame                        : SqFrameHdrType;
        BestFoundPos    : LongInt;  { Best fitting free block }
        BestFoundSize : LongInt;  { Best fitting free block }
        BestIdx                         : Word;  { Selected free list entry }
        i                                               : Word;
Begin
        If Not SqInfo^.FreeLoaded Then LoadFree;

        BestFoundPos    := 0;
        BestFoundSize := 0;

        For i := 1 to SqInfo^.HighestFree Do Begin
                If (FreeArray^[i].FreeSize > FL) Then Begin
                        If ((BestFoundSize = 0) or (FreeArray^[i].FreeSize < BestFoundSize)) Then Begin
                                BestFoundSize := FreeArray^[i].FreeSize;
                                BestFoundPos    := FreeArray^[i].FreePos;
                                BestIdx                         := i;
                        End;
                End
        End;

        FramePos := BestFoundPos;

        If FramePos <> 0 Then Begin
                ReadVarFrame(TmpFrame, FramePos);
                FreeArray^[BestIdx].FreePos  := 0;
                FreeArray^[BestIdx].FreeSize := 0;
        End;

        If FramePos = 0 Then Begin
                FL       := 0;
                FramePos := SqInfo^.SqBase.EndFrame;
        End Else Begin
                UnLinkFrame(TmpFrame);

                If TmpFrame.PrevFrame = 0 Then SqInfo^.SqBase.FirstFree := TmpFrame.NextFrame;
                If TmpFrame.NextFrame = 0 Then SqInfo^.SqBase.LastFree  := TmpFrame.PrevFrame;

                FL := TmpFrame.FrameLength;
        End;
End;

{ Link the following frame. }
Procedure TMsgBaseSquish.LinkFrameNext(Var Frame: SqFrameHdrType; OtherFrame: LongInt; FramePos: LongInt);
Var
        TmpFrame: SqFrameHdrType;
Begin
        If OtherFrame <> 0 Then Begin
                ReadVarFrame(TmpFrame, OtherFrame);

                TmpFrame.NextFrame := FramePos;
                Frame.PrevFrame          := OtherFrame;

                WriteVarFrame(TmpFrame, OtherFrame);
        End;
End;

{ Remove a message from the base. }
Procedure TMsgBaseSquish.KillMsg(MsgNum: LongInt);
Var
        i: Word;
        KillPos: LongInt;  { Frame data }
        IndexPos: LongInt;  { Index file position }
        KillFrame: SqFrameHdrType;  { Frame data }
        TmpFrame: SqFrameHdrType;
        CurrMove: LongInt;  { Result of IndexPos }
        AlreadyLocked: Boolean;  { Preserve an existing lock }
        FreeCtr: Word;  { Free block count }
Begin
        AlreadyLocked := SqInfo^.Locked;
        If Not AlreadyLocked Then
                If LockMsgBase Then;
        If SqIdx = Nil Then
                SqInfo^.Error := 999
        Else Begin
                i := 1;
                While ((i <= SqInfo^.SqBase.NumMsg) and (MsgNum <> SqIdx^[i].UMsgId)) Do
                        Inc(i);
                If MsgNum = SqIdx^[i].UMsgId Then Begin
                        IndexPos := i;
                        KillPos := SqIdx^[i].Ofs;
                        ReadVarFrame(KillFrame, KillPos);
                        If KillFrame.PrevFrame = 0 Then
                                SqInfo^.SqBase.BeginFrame := KillFrame.NextFrame;
                        If KillFrame.NextFrame = 0 Then
                                SqInfo^.SqBase.LastFrame := KillFrame.PrevFrame;
                        KillFrame.FrameType := sqFrameFree;
                        UnLinkFrame(KillFrame);
                        If ((SqInfo^.SqBase.FirstFree = 0) or (SqInfo^.SqBase.LastFree = 0)) Then Begin
                                SqInfo^.SqBase.FirstFree := KillPos;
                                SqInfo^.SqBase.LastFree := KillPos;
                                KillFrame.PrevFrame := 0;
                                KillFrame.NextFrame := 0;
                        End Else Begin
                                KillFrame.NextFrame := 0;
                                KillFrame.PrevFrame := SqInfo^.SqBase.LastFree;
                                ReadVarFrame(TmpFrame, SqInfo^.SqBase.LastFree);
                                TmpFrame.NextFrame := KillPos;
                                WriteVarFrame(TmpFrame, SqInfo^.SqBase.LastFree);
                                SqInfo^.SqBase.LastFree := KillPos;
                        End;
                        WriteVarFrame(KillFrame, KillPos);
                        FreeCtr := 1;
                        While ((FreeCtr < MaxFree) and (FreeArray^[FreeCtr].FreePos <> 0)) Do
                                Inc(FreeCtr);
                        If FreeArray^[FreeCtr].FreePos = 0 Then Begin
                                FreeArray^[FreeCtr].FreePos := KillPos;
                                FreeArray^[FreeCtr].FreeSize := KillFrame.FrameLength;
                        End;
                        If FreeCtr > SqInfo^.HighestFree Then
                                SqInfo^.HighestFree := FreeCtr;
                        Dec(SqInfo^.SqBase.NumMsg);
                        Dec(SqInfo^.SqBase.HighMsg);
                        CurrMove := IndexPos;
                        While CurrMove <= SqInfo^.SqBase.NumMsg Do Begin
                                SqIdx^[CurrMove] := SqIdx^[CurrMove + 1];
                                Inc(CurrMove);
                        End;
                End;
        End;
        If Not AlreadyLocked Then
        If UnlockMsgBase Then;
End;

{ Read the message header. }
Procedure TMsgBaseSquish.ReadMsgHdr(FPos: LongInt);
Var
  NumRead: Word;  { Bytes or records read }
Begin
  Seek(SqInfo^.SqdFile, FPos + SqFSize);
  SqInfo^.Error := IoResult;
  If SqInfo^.Error = 0 Then Begin
    If Not ioBlockRead(SqInfo^.SqdFile, SqInfo^.MsgHdr, SizeOf(SqMsgHdrType), NumRead) Then
    SqInfo^.Error := ioCode;
  End;
End;

{ Store the message header. }
Procedure TMsgBaseSquish.WriteMsgHdr(FPos: LongInt);
Var
  Res : Word; { Original stack slot. }
Begin
  Seek(SqInfo^.SqdFile, FPos + SqFSize);
  SqInfo^.Error := IoResult;
  If SqInfo^.Error = 0 Then Begin
    If Not ioBlockWrite(SqInfo^.SqdFile, SqInfo^.MsgHdr, SizeOf(SqMsgHdrType)) Then
    SqInfo^.Error := ioCode;
  End;
End;

{ Write the message body. }
Procedure TMsgBaseSquish.WriteText(FPos: LongInt);
Begin
  Seek(SqInfo^.SqdFile, FPos + SqFSize + SqMSize);
  SqInfo^.Error := IoResult;
  If SqInfo^.Error = 0 Then Begin
    If Not ioBlockWrite(SqInfo^.SqdFile, SqInfo^.MsgChars, SqInfo^.TxtCtr) Then
    SqInfo^.Error := ioCode;
  End;
End;

{ Return the initial frame. }
Function TMsgBaseSquish.GetBeginFrame: LongInt;
Begin
        GetBeginFrame := SqInfo^.SqBase.BeginFrame;
End;

{ Return the following frame. }
Function TMsgBaseSquish.GetNextFrame: LongInt;
Begin
        GetNextFrame := SqInfo^.Frame.NextFrame;
End;

{ Read the message body. }
Procedure TMsgBaseSquish.ReadText(FPos: LongInt);
Begin
        Seek(SqInfo^.SqdFile, FPos + SqFSize + SqMSize);
        SqInfo^.Error := IoResult;
        If SqInfo^.Error = 0 Then Begin
                If SqInfo^.Frame.MsgLength > SqTxtBufferSize Then
                        BlockRead(SqInfo^.SqdFile, SqInfo^.MsgChars, SqTxtBufferSize)
                Else
                        BlockRead(SqInfo^.SqdFile, SqInfo^.MsgChars, SqInfo^.Frame.MsgLength);
                SqInfo^.Error := IoResult;
        End;
        SqInfo^.TxtCtr  := 1 + SqInfo^.Frame.ControlLength;
        SqInfo^.MsgDone := False;
        LastSoft                                := False;
End;

{ Initialize text buffering. }
Procedure TMsgBaseSquish.InitText;
Begin
        SqInfo^.TxtCtr := 0;
End;

{ Append text to the message. }
Procedure TMsgBaseSquish.DoString (Str: String);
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
Procedure TMsgBaseSquish.DoChar (Ch: Char);
Begin
        If SqInfo^.TxtCtr < SqTxtBufferSize Then Begin
                Inc(SqInfo^.TxtCtr);
                SqInfo^.MsgChars[SqInfo^.TxtCtr] := Ch;
        End;
End;

{ Append a line to the message. }
Procedure TMsgBaseSquish.DoStringLn(Str: String);
Begin
        DoString(Str);
        DoChar(#13);
End;

{ Remove messages beyond retention limits. }
Procedure TMsgBaseSquish.KillExcess;
Var
        AlreadyLocked: Boolean;  { Preserve an existing lock }
Begin
        AlreadyLocked := SqInfo^.Locked;
        If Not AlreadyLocked Then
                If LockMsgBase Then;
        If SqIdx = Nil Then
                SqInfo^.error := 999
        Else Begin
                If ((SqInfo^.SqBase.MaxMsg > 0) and
                (SqInfo^.SqBase.MaxMsg > SqInfo^.SqBase.SkipMsg)) Then Begin
                        While (SqInfo^.SqBase.NumMsg > SqInfo^.SqBase.MaxMsg) Do
                                KillMsg(SqIdx^[SqInfo^.SqBase.SkipMsg + 1].UMsgId);
                End;
        End;
        If Not AlreadyLocked Then
                If UnlockMsgBase Then;
End;

{ Store the message in the base. }
Function TMsgBaseSquish.WriteMsg: Word;
Var
        MsgSize                         : LongInt;  { Message size in bytes }
        FrameSize               : LongInt;  { Result of MsgSize }
        FramePos                        : LongInt;  { Argument to FindFrame }
        TmpFrame                        : SqFrameHdrType;
        TmpDate                         : LongInt;
        TmpDT                           : DateTime;
        TmpStr                          : String;
        AlreadyLocked : Boolean;  { Preserve an existing lock }
Begin
        DoChar(#0);
        TmpDT.Year := strS2I(Copy(SqInfo^.StrDate,7,2));
        If TmpDT.Year > 79 Then
                Inc(TmpDT.Year, 1900)
        Else
                Inc(TmpDT.Year, 2000);
        TmpDT.Month := strS2I(Copy(SqInfo^.StrDate,1,2));
        TmpDT.Day       := strS2I(Copy(SqInfo^.StrDate,4,2));
        TmpDt.Hour      := strS2I(Copy(SqInfo^.StrTime,1,2));
        TmpDt.Min       := strS2I(Copy(SqInfo^.StrTime, 4,2));
        TmpDt.Sec       := 0;
        TmpStr                  := FormatDateTime(TmpDT, 'DD NNN YY  ') + Copy(SqInfo^.StrTime, 1, 5) + ':00';
        PackTime(TmpDT, TmpDate);
        SqInfo^.MsgHdr.DateWritten := (TmpDate shr 16) + ((TmpDate and $ffff) shl 16);
        TmpDate := CurDateDos;
        SqInfo^.MsgHdr.DateArrived := (TmpDate shr 16) + ((TmpDate and $ffff) shl 16);
        StrToBuf(TmpStr, 20, SqInfo^.MsgHdr.AZDate);
        AlreadyLocked := SqInfo^.Locked;
        If Not AlreadyLocked Then
                If LockMsgBase Then;
        If SqInfo^.Locked Then Begin
                MsgSize         := SqInfo^.TxtCtr + SqMSize;
                FrameSize := MsgSize;

                FindFrame(FrameSize, FramePos);

                If SqInfo^.SqBase.LastFrame <> 0 Then Begin
                        ReadVarFrame(TmpFrame, SqInfo^.SqBase.LastFrame);
                        TmpFrame.NextFrame := FramePos;
                        WriteVarFrame(TmpFrame, SqInfo^.SqBase.LastFrame);
                        TmpFrame.PrevFrame := SqInfo^.SqBase.LastFrame;
                End Else Begin
                        SqInfo^.SqBase.BeginFrame := FramePos;
                        TmpFrame.PrevFrame := 0;
                End;

                TmpFrame.Id                                              := SqHdrId;
                TmpFrame.FrameType                       := SqFrameMsg;
                SqInfo^.SqBase.LastFrame := FramePos;
                TmpFrame.NextFrame                       := 0;
                TmpFrame.FrameLength             := FrameSize;
                TmpFrame.MsgLength                       := MsgSize;
                TmpFrame.ControlLength   := 0;

                If TmpFrame.FrameLength = 0 Then Begin
                        TmpFrame.FrameLength            := TmpFrame.MsgLength + 0;
                        SqInfo^.SqBase.EndFrame := FramePos + SqFSize + TmpFrame.FrameLength;
                End;

                If SqInfo^.SqBase.NumMsg >= SqInfo^.SqiAlloc Then Begin
                        WriteIdx;
                        ReadIdx;
                End;

                If SqIdx = Nil Then Begin
                        SqInfo^.Error := 999;
                        WriteMsg                        := 999;
                End Else Begin
                        WriteVarFrame(TmpFrame, FramePos);
                        WriteMsgHdr(FramePos);
                        WriteText(FramePos);

                        Inc(SqInfo^.SqBase.NumMsg);

                        SqIdx^[SqInfo^.SqBase.NumMsg].Ofs        := FramePos;
                        SqIdx^[SqInfo^.SqBase.NumMsg].UMsgId := SqInfo^.SqBase.UID;
                        SqIdx^[SqInfo^.SqBase.NumMsg].Hash       := SqHashName(BufToStr(SqInfo^.MsgHdr.MsgTo, 35));

                        Inc(SqInfo^.SqBase.UId);

                        SqInfo^.SqBase.HighMsg := SqInfo^.SqBase.NumMsg;

                        KillExcess;

                        SqInfo^.CurrIdx := SqInfo^.SqBase.NumMsg;

                        WriteMsg := 0;
                End;
                If Not AlreadyLocked Then
                        If UnLockMsgBase Then;
        End Else
                WriteMsg := 5;
End;

{ Read a line of message text. }
Function TMsgBaseSquish.GetString(MaxLen: Word): String;
Var
        WPos                    : Word;  { Write position }
        WLen                    : Byte;  { Result of CurrLen }
        StrDone         : Boolean;  { Line complete }

        ReservedWrap : Boolean;  { Space held for wrapping }
        StartSoft : Boolean;  { Result of LastSoft }
        CurrLen         : Word;  { Current line length }
        StartPos        : Word;  { Range in the input stream }

        TmpCh           : Char;
Begin
        StrDone         := False;
        CurrLen         := 0;
        StartPos        := SqInfo^.TxtCtr;

        WPos                    := 0;
        WLen                    := 0;
        StartSoft := LastSoft;
        LastSoft        := True;
{ TmpCh := GetChar;}
        While ((Not StrDone) And (CurrLen < MaxLen) And (Not SqInfo^.MsgDone)) Do Begin
                TmpCh := GetChar;
                Case TmpCh of
                        #00,
                        #13 : Begin
                                                        StrDone  := True;
                                                        LastSoft := False;
                                                End;
                        #10,
                        #141: ;
                        #32 : Begin
                                                        If ((CurrLen <> 0) or (Not StartSoft)) Then Begin
                                                                Inc(CurrLen);
                                                                WLen := CurrLen;
                                                                GetString[CurrLen] := TmpCh;
                                                                WPos := SqInfo^.TxtCtr;
                                                        End Else
                                                                StartSoft := False;
                                                End;
                Else
                         Inc(CurrLen);
                         GetString[CurrLen] := TmpCh;
                End;
{       If Not StrDone Then TmpCh := GetChar;}
        End;

        If StrDone Then Begin
                GetString[0] := Chr(CurrLen);
        End Else
                If SqInfo^.MsgDone Then Begin
                        GetString[0] := Chr(CurrLen);
                End Else Begin
                        If WLen = 0 Then Begin
                                GetString[0] := Chr(CurrLen);
                                Dec(SqInfo^.TxtCtr);
                        End Else Begin
                                GetString[0] := Chr(WLen);
                                SqInfo^.TxtCtr := WPos;
                        End;
                End;
End;

{ Test whether the message text is exhausted. }
Function TMsgBaseSquish.EOM: Boolean;
Begin
  EOM := (SqInfo^.TxtCtr >= SqInfo^.Frame.MsgLength) or (SqInfo^.MsgChars[SqInfo^.TxtCtr] = #0);
End;

{ Read the next character. }
Function TMsgBaseSquish.GetChar: Char;
Begin
        If (SqInfo^.TxtCtr >= SqInfo^.Frame.MsgLength) or (SqInfo^.MsgChars[SqInfo^.TxtCtr] = #0) Then Begin
                GetChar                                 := #0;
                SqInfo^.MsgDone := True;
        End Else Begin
                GetChar := SqInfo^.MsgChars[SqInfo^.TxtCtr];
                Inc(SqInfo^.TxtCtr);
        End;
End;

{ Return the high-water mark. }
Function TMsgBaseSquish.GetHighWater: LongInt;
Begin
        GetHighWater := LongInt(SqInfo^.SqBase.HighWater);
End;

{ Return the highest message number. }
Function TMsgBaseSquish.GetHighMsgNum: LongInt;
Begin
        GetHighMsgNum := LongInt(SqInfo^.SqBase.Uid) - 1;
End;

{ Read an index entry. }
Procedure TMsgBaseSquish.ReadIdx;
Var
        NumRead: Word;  { Bytes or records read }
Begin
        If SqInfo^.SqiAlloc > 0 Then
                If SqIdx <> Nil Then
                        FreeMem(SqIdx, SqInfo^.SqiAlloc * SizeOf(SqIdxType));
        SqInfo^.SqiAlloc := FileSize(SqInfo^.SqiFile) + 100;
        If SqInfo^.SqiAlloc > SqIdxArraySize Then
                SqInfo^.SqiAlloc := SqIdxArraySize ;
        GetMem(SqIdx, SqInfo^.SqiAlloc * SizeOf(SqIdxType));
        If SqIdx = nil Then
                SqInfo^.Error := 999
        Else Begin
                Seek(SqInfo^.SqiFile, 0);
                If IoResult = 0 Then Begin
                        If Not ioBlockRead(SqInfo^.SqiFile, SqIdx^, SqInfo^.SqiAlloc, NumRead) Then
                                SqInfo^.Error := ioCode;
                End Else
                        SqInfo^.Error := 300;
        End;
End;

{ Store an index entry. }
Procedure TMsgBaseSquish.WriteIdx;
Begin
        If SqIdx = nil Then
                SqInfo^.Error := 999
        Else Begin
                Seek(SqInfo^.SqiFile, 0);
                Truncate(SqInfo^.SqiFile);
                If IoResult = 0 Then Begin
                        If Not ioBlockWrite(SqInfo^.SqiFile, SqIdx^, SqInfo^.SqBase.NumMsg) Then
                                SqInfo^.Error := ioCode;
                End Else
                        SqInfo^.Error := 300;
        End;
End;

{ Position at the first matching message. }
Procedure TMsgBaseSquish.SeekFirst(MsgNum: LongInt);
Begin
        SqInfo^.CurrIdx := 1;
        ReadIdx;
        While ((SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg) and
        (MsgNum > LongInt(SqIdx^[SqInfo^.CurrIdx].UMsgId))) Do
                SeekNext;
End;

{ Locate the highest index entry. }
Function TMsgBaseSquish.IdxHighest: LongInt;
Var
        i: Word;
        Tmp: LongInt;
Begin
        Tmp := 0;
        i := 1;
        While i <= SqInfo^.SqBase.NumMsg Do Begin
                If      SqIdx^[i].UMsgId > Tmp Then Tmp := SqIdx^[i].UMsgId;
                Inc(i);
        End;
        IdxHighest := Tmp;
End;

{ Return the message number. }
Function TMsgBaseSquish.GetMsgNum: LongInt;
Begin
        If ((SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg) and
        (SqInfo^.CurrIdx > 0)) Then
                GetMsgNum := LongInt(SqIdx^[SqInfo^.CurrIdx].UMsgId)
        Else
                GetMsgNum := -1;
End;

{ Advance to the next matching message. }
Procedure TMsgBaseSquish.SeekNext;
Begin
        Inc(SqInfo^.CurrIdx);
End;

{ Move to the preceding message. }
Procedure TMsgBaseSquish.SeekPrior;
        Begin
        If SqInfo^.CurrIdx > 1 Then
                Dec(SqInfo^.CurrIdx)
        Else
                SqInfo^.CurrIdx := 0;
        End;

{ Report whether the message search succeeded. }
Function TMsgBaseSquish.SeekFound: Boolean;
        Begin
        SeekFound := GetMsgNum >= 0;
        End;

{ Return the indexed frame position. }
Function TMsgBaseSquish.GetIdxFramePos: LongInt;
        Begin
        If SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg Then
                GetIdxFramePos := SqIdx^[SqInfo^.CurrIdx].Ofs
        Else
                GetIdxFramePos := -1;
        End;

{ Return the indexed name hash. }
Function TMsgBaseSquish.GetIdxHash: LongInt;
        Begin
        If SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg Then
                GetIdxHash := SqIdx^[SqInfo^.CurrIdx].Hash
        Else
                GetIdxHash := 0;
        End;

{ Test the local message flag. }
Function TMsgBaseSquish.IsLocal: Boolean;
Begin
        IsLocal := ((SqInfo^.MsgHdr.Attr and SqMsgLocal) <> 0);
End;

{ Test the crash mail flag. }
Function TMsgBaseSquish.IsCrash: Boolean;
Begin
        IsCrash := ((SqInfo^.MsgHdr.Attr and SqMsgCrash) <> 0);
End;

{ Test the delete-after-send flag. }
Function TMsgBaseSquish.IsKillSent: Boolean;
Begin
        IsKillSent := ((SqInfo^.MsgHdr.Attr and SqMsgKill) <> 0);
End;

{ Test the sent flag. }
Function TMsgBaseSquish.IsSent: Boolean;
Begin
        IsSent := ((SqInfo^.MsgHdr.Attr and SqMsgSent) <> 0);
End;

{ Test the file attachment flag. }
Function TMsgBaseSquish.IsFAttach: Boolean;
Begin
        IsFAttach := ((SqInfo^.MsgHdr.Attr and SqMsgFile) <> 0);
End;

{ Test the receipt request flag. }
Function TMsgBaseSquish.IsReqRct: Boolean;
Begin
        IsReqRct := ((SqInfo^.MsgHdr.Attr and SqMsgRRQ) <> 0);
End;

{ Test the audit request flag. }
Function TMsgBaseSquish.IsReqAud: Boolean;
Begin
        IsReqAud := ((SqInfo^.MsgHdr.Attr and SqMsgArq) <> 0);
End;

{ Test the return receipt flag. }
Function TMsgBaseSquish.IsRetRct: Boolean;
Begin
        IsRetRct := ((SqInfo^.MsgHdr.Attr and SqMsgCpt) <> 0);
End;

{ Test the file request flag. }
Function TMsgBaseSquish.IsFileReq: Boolean;
Begin
        IsFileReq := ((SqInfo^.MsgHdr.Attr and SqMsgFreq) <> 0);
End;

{ Test the received flag. }
Function TMsgBaseSquish.IsRcvd: Boolean;
Begin
        IsRcvd := ((SqInfo^.MsgHdr.Attr and SqMsgRcvd) <> 0);
End;

{ Test the private message flag. }
Function TMsgBaseSquish.IsPriv: Boolean;
Begin
        IsPriv := ((SqInfo^.MsgHdr.Attr and SqMsgPriv) <> 0);
End;

{ Test the echo status. }
Function TMsgBaseSquish.IsEchoed: Boolean;
Begin
        IsEchoed := ((SqInfo^.MsgHdr.Attr and SqMsgScanned) = 0);
End;

{ Test the deletion flag. }
Function TMsgBaseSquish.IsDeleted: Boolean;
Begin
        IsDeleted := False;
End;

{ Return the parent message number. }
Function TMsgBaseSquish.GetRefer: LongInt;
Begin
        GetRefer := LongInt(SqInfo^.MsgHdr.ReplyTo);
End;

{ Set the parent message number. }
Procedure TMsgBaseSquish.SetRefer(Num: LongInt);
Begin
        SqInfo^.MsgHdr.ReplyTo := LongInt(Num);
End;

{ Return the related message number. }
Function TMsgBaseSquish.GetSeeAlso: LongInt;
Begin
        GetSeeAlso := LongInt(SqInfo^.MsgHdr.Replies[1]);
End;

{ Set the related message number. }
Procedure TMsgBaseSquish.SetSeeAlso(Num: LongInt);
Begin
        SqInfo^.MsgHdr.Replies[1] := LongInt(Num);
End;

{ Update a message attribute. }
Procedure TMsgBaseSquish.SetAttr(St: Boolean; Mask: LongInt);
Begin
        If St Then
                SqInfo^.MsgHdr.Attr := SqInfo^.MsgHdr.Attr or Mask
        Else
                SqInfo^.MsgHdr.Attr := SqInfo^.MsgHdr.Attr and (Not Mask);
End;

{ Set the local message flag. }
Procedure TMsgBaseSquish.SetLocal(St: Boolean);
Begin
        SetAttr(St, SqMsgLocal);
End;

{ Set the received flag. }
Procedure TMsgBaseSquish.SetRcvd(St: Boolean);
Begin
        SetAttr(St, SqMsgRcvd);
End;

{ Set the private message flag. }
Procedure TMsgBaseSquish.SetPriv(St: Boolean);
Begin
        SetAttr(St, SqMsgPriv);
End;

{ Set the echo status. }
Procedure TMsgBaseSquish.SetEcho(ES: Boolean);
Begin
        SetAttr(Not ES, SqMsgScanned);
End;

{ Set the crash mail flag. }
Procedure TMsgBaseSquish.SetCrash(St: Boolean);
Begin
        SetAttr(St, SqMsgCrash);
End;

{ Set the hold flag. }
Procedure TMsgBaseSquish.SetHold (ST: Boolean);
Begin
        SetAttr (ST, SqMsgHold);
End;

{ Set the delete-after-send flag. }
Procedure TMsgBaseSquish.SetKillSent(St: Boolean);
Begin
        SetAttr(St, SqMsgKill);
End;

{ Set the sent flag. }
Procedure TMsgBaseSquish.SetSent(St: Boolean);
Begin
        SetAttr(St, SqMsgSent);
End;

{ Set the file attachment flag. }
Procedure TMsgBaseSquish.SetFAttach(St: Boolean);
Begin
        SetAttr(St, SqMsgFile);
End;

{ Set the receipt request flag. }
Procedure TMsgBaseSquish.SetReqRct(St: Boolean);
Begin
        SetAttr(St, SqMsgRrq);
End;

{ Set the audit request flag. }
Procedure TMsgBaseSquish.SetReqAud(St: Boolean);
Begin
        SetAttr(St, SqMsgarq);
End;

{ Set the return receipt flag. }
Procedure TMsgBaseSquish.SetRetRct(St: Boolean);
Begin
        SetAttr(St, SqMsgCpt);
End;

{ Set the file request flag. }
Procedure TMsgBaseSquish.SetFileReq(St: Boolean);
Begin
        SetAttr(St, SqMsgFreq);
End;

{ Initialize the message reader. }
Procedure TMsgBaseSquish.MsgStartUp;
Begin
        SqInfo^.CurrentFramePos := GetIdxFramePos;
        SqInfo^.CurrentUID := SqIdx^[SqInfo^.CurrIdx].UMsgId;
        ReadFrame(SqInfo^.CurrentFramePos);
        ReadMsgHdr(SqInfo^.CurrentFramePos);
End;

{ Position the reader at the start of the text. }
Procedure TMsgBaseSquish.MsgTxtStartUp;
Var
  ReservedPosition: LongInt; { Original stack slot. }
Begin
        ReadText(SqInfo^.CurrentFramePos);
End;

{ No action required for this format. }
Procedure TMsgBaseSquish.SetMailType(MT: MsgMailType);
Begin
End;

{ Return the subarea number. }
Function TMsgBaseSquish.GetSubArea: Word;
Begin
        GetSubArea := 0;
End;

{ Update the stored message header. }
Procedure TMsgBaseSquish.ReWriteHdr;
Var
        AlreadyLocked : Boolean;  { Preserve an existing lock }
        I                                               : LongInt;
Begin
        AlreadyLocked := SqInfo^.Locked;

        If Not AlreadyLocked Then
                If LockMsgBase Then;

        WriteFrame(SqInfo^.CurrentFramePos);
        WriteMsgHdr(SqInfo^.CurrentFramePos);

        i := 1;

        While ((i <= SqInfo^.SqBase.NumMsg) and (SqInfo^.CurrentFramePos <> SqIdx^[i].Ofs)) Do
                Inc(i);

        If SqIdx^[i].Ofs = SqInfo^.CurrentFramePos Then Begin
                If IsRcvd Then
                        SqIdx^[i].Hash := 0
                Else
                        SqIdx^[i].Hash := SqHashName(SqInfo^.MsgHdr.MsgTo);
        End;

        If Not AlreadyLocked Then
                If UnLockMsgBase Then;
End;

{ Mark the message for deletion. }
Procedure TMsgBaseSquish.DeleteMsg;
Begin
        KillMsg(SqInfo^.CurrentUID);
End;

{ Return the message count. }
Function TMsgBaseSquish.NumberOfMsgs: LongInt;
Var
        TmpBase: SqBaseType;
Begin
        If ReadFile(SqInfo^.FN + '.SQD', TmpBase, SizeOf(TmpBase)) = 0 Then
                NumberOfMsgs := TmpBase.NumMsg
        Else
                NumberOfMsgs := 0;
End;

{ Return the last-read message number. }
Function TMsgBaseSquish.GetLastRead(UNum: LongInt): LongInt;
Var
        LRec: LongInt;  { Last-read entry }
Begin
        If ((UNum + 1) * SizeOf(LRec)) > FileLength(SqInfo^.FN + '.SQL') Then
                GetLastRead := 0
        Else Begin
                If ReadFileAt(SqInfo^.FN + '.SQL', LRec, SizeOf(LRec), UNum * SizeOf(LRec)) = 0 Then
                        GetLastRead := LRec
                Else
                        GetLastRead := 0;
        End;
End;

{ Set the last-read message number. }
Procedure TMsgBaseSquish.SetLastRead(UNum: LongInt; LR: LongInt);
Var
        LRec     : LongInt;  { Last-read entry }
        Status : Word;  { Account state }
Begin
        Status := 0;
        If ((UNum + 1) * SizeOf(LRec)) > FileLength(SqInfo^.FN + '.SQL') Then Begin
                Status := ExtendFile(SqInfo^.FN + '.SQL', (UNum + 1) * SizeOf(LRec));
        End;
        LRec := LR;
        If Status = 0 Then
                Status := WriteFileAt(SqInfo^.FN + '.SQL', LRec, SizeOf(LRec),
                        UNum * SizeOf(LRec));
End;

{ Return the message location. }
Function TMsgBaseSquish.GetMsgLoc: LongInt;
Begin
        GetMsgLoc := GetMsgNum;
End;

{ Set the message location. }
Procedure TMsgBaseSquish.SetMsgLoc(ML: LongInt);
Begin
        SeekFirst(ML);
End;

{ Find the first message addressed to the reader. }
Procedure TMsgBaseSquish.YoursFirst(Name: String; Handle: String);
Begin
        SqInfo^.CurrIdx := 0;
        ReadIdx;
        SqInfo^.SName   := strUpper(Name);
        SqInfo^.SHandle := strUpper(Handle);
        SqInfo^.HName   := SqHashName(Name);
        SqInfo^.HHandle := SqHashName(Handle);
        YoursNext;
End;

{ Find the next message addressed to the reader. }
Procedure TMsgBaseSquish.YoursNext;
Var
        WasFound: Boolean;  { Matching entry located }
Begin
        WasFound := False;
        Inc(SqInfo^.CurrIdx);
        While ((SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg) and (Not WasFound)) Do Begin
                While ((SqIdx^[SqInfo^.CurrIdx].Hash <> SqInfo^.HName) And
                (SqIdx^[SqInfo^.CurrIdx].Hash <> SqInfo^.HHandle) And
                (SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg)) Do
                        Inc(SqInfo^.CurrIdx);
                If SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg Then Begin
                        MsgStartUp;
                        If ((Not IsRcvd) and
                        ((strUpper(GetTo) = SqInfo^.SName) or (strUpper(GetTo) = SqInfo^.SHandle))) Then
                                WasFound := True
                        Else
                                Inc(SqInfo^.CurrIdx);
                End;
        End;
End;

{ Report whether a personal message was found. }
Function TMsgBaseSquish.YoursFound: Boolean;
Begin
        YoursFound := SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg;
End;

{ Return the display number. }
Function TMsgBaseSquish.GetMsgDisplayNum: LongInt;
Begin
        GetMsgDisplayNum := SqInfo^.CurrIdx;
End;

{ Return the message text position. }
Function TMsgBaseSquish.GetTxtPos: LongInt;
Begin
        GetTxtPos := SqInfo^.TxtCtr;
End;

{ Set the position in the message text. }
Procedure TMsgBaseSquish.SetTxtPos(TP: LongInt);
Begin
        SqInfo^.TxtCtr := TP;
End;

{ Prepare the message for editing. }
Procedure TMsgBaseSquish.EditMsgInit;
Begin
        SqInfo^.TxtCtr := 0;
End;

{ Store the edited message. }
Procedure TMsgBaseSquish.EditMsgSave;
Var
  ReservedFrame: array[1..12] of Byte; { Original stack slot. }
Begin
  ReWriteHdr;
End;

End.
