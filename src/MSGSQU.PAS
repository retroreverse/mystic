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
    Len        : Word;
    Rsvd1      : Word;
    NumMsg     : LongInt;
    HighMsg    : LongInt;
    SkipMsg    : LongInt;
    HighWater  : LongInt;
    Uid        : LongInt;
    Base       : String[79];
    BeginFrame : LongInt;
    LastFrame  : LongInt;
    FirstFree  : LongInt;
    LastFree   : LongInt;
    EndFrame   : LongInt;
    MaxMsg     : LongInt;
    KeepDays   : Word;
    SqHdrSize  : Word;
    Rsvd2      : Array[1..124] of Byte;
  End;

  SqFrameHdrType = Record
    Id            : LongInt;
    NextFrame     : LongInt;
    PrevFrame     : LongInt;
    FrameLength   : LongInt;
    MsgLength     : LongInt;
    ControlLength : LongInt;
    FrameType     : Word;
    Rsvd          : Word;
  End;

  SqMsgHdrType = Record
    Attr        : LongInt;
    MsgFrom     : String[SqFromSize - 1];
    MsgTo       : String[SqToSize - 1];
    Subj        : String[SqSubjSize - 1];
    Orig        : EchoAddrRec;
    Dest        : EchoAddrRec;
    DateWritten : LongInt;
    DateArrived : LongInt;
    UtcOffset   : Word;
    ReplyTo     : LongInt;
    Replies     : Array[1..SqMaxReply] of LongInt;
    AzDate      : String[19];
  End;

  SqIdxType = Record
    Ofs    : LongInt;
    UMsgId : LongInt;
    Hash   : LongInt;
  End;

Const
  SqIdxArraySize = 5200;

Type
  SqIdxArrayType = Array[1..SqIdxArraySize] of SqIdxType;
  SqIdxPtrType   = ^SqIdxArrayType;

  FreeListType = Record
    FreePos  : LongInt;
    FreeSize : LongInt;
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
    FN              : String[80];
    MsgChars        : Array[1..SqTxtBufferSize] of Char;
    Error           : Word;
    SqdFile         : File;
    SqIFile         : File;
    SqBase          : SqBaseType;
    SqBaseExtra     : Array[1..100] of Char;
    SqdOpened       : Boolean;
    SqiOpened       : Boolean;
    SqiAlloc        : Word;
    Locked          : Boolean;
    FreeLoaded      : Boolean;
    HighestFree     : Word;
    Frame           : SqFrameHdrType;
    MsgHdr          : SqMsgHdrType;
    Extra           : Array[1..100] of Char;
    TxtCtr          : Word;
    MsgDone         : Boolean;
    CurrIdx         : Word;
    StrDate         : String[8];
    StrTime         : String[8];
    CurrentFramePos : LongInt;
    CurrentUID      : LongInt;
    SName           : String[35];
    SHandle         : String[35];
    HName           : LongInt;
    HHandle         : LongInt;
  End;

Type

  PMsgBaseSquish = ^TMsgBaseSquish;
  TMsgBaseSquish = Object(TMsgBaseAbs)
    SqInfo    : ^SqInfoType;
    SqIdx     : ^SqIdxArrayType;
    FreeArray : ^FreeArrayType;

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

Procedure TMsgBaseSquish.SetMsgPath(FN: String);
Begin
        SqInfo^.FN := FExpand(FN);
        If Pos('.', SqInfo^.FN) > 0 Then
                SqInfo^.FN := Copy(SqInfo^.FN,1,Pos('.', SqInfo^.FN) - 1);
End;

Function TMsgBaseSquish.OpenMsgBase: Boolean;
Begin
        If SqiOpen Then Begin
                OpenMsgBase := SqdOpen;
                ReadIdx;
        End Else
                OpenMsgBase := False;
End;

Function TMsgBaseSquish.SqdOpen: Boolean;
Var
        NumRead: Word;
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

Procedure TMsgBaseSquish.CloseMsgBase;
Begin
  SqdClose;
  SqiClose;
  FileMode := $42;
End;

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

Function TMsgBaseSquish.MsgBaseExists: Boolean;
Begin
  MsgBaseExists := FileExist(SqInfo^.FN + '.SQD');
End;

Procedure TMsgBaseSquish.SqdClose;
Begin
  If SqInfo^.SqdOpened Then Close(SqInfo^.SqdFile);
  If IOResult <> 0 Then;
  SqInfo^.SqdOpened := False;
End;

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

Function TMsgBaseSquish.UnLockMsgBase: Boolean;
Begin
  If SqInfo^.Locked Then Begin
    WriteBase;
    WriteIdx;
    SqInfo^.Locked := not UnlockFileRegion(SqInfo^.SqdFile, 0, 1) < 2;

    UnLockMsgBase  := Not SqInfo^.Locked;
  End;
End;

Procedure TMsgBaseSquish.SqiClose;
Begin
  If SqInfo^.SqiOpened Then Close(SqInfo^.SqiFile);
  If IoResult <> 0 Then;
  SqInfo^.SqiOpened := False;
End;

Procedure TMsgBaseSquish.ReadBase;
Var
  NumRead: Word;
Begin
  Seek (SqInfo^.SqdFile, 0);
  If Not ioBlockRead(SqInfo^.SqdFile, SqInfo^.SqBase, SqBSize, NumRead) Then
    SqInfo^.Error := ioCode;

  If SqInfo^.SqBase.SqHdrSize = 0 Then
    SQInfo^.SqBase.SqHdrSize := SqFSize;

  SqFSize := SqInfo^.SqBase.SqHdrSize;
End;

Procedure TMsgBaseSquish.WriteBase;
Begin
  Seek (SqInfo^.SqdFile, 0);

  If Not ioBlockWrite(SqInfo^.SqdFile, SqInfo^.SqBase, SQBSize) Then
    SqInfo^.Error := ioCode;
End;

Procedure TMsgBaseSquish.StartNewMsg;
Begin
  FillChar (SqInfo^.MsgHdr, SizeOf(SqInfo^.MsgHdr), 0);
  FillChar (SqInfo^.Frame, SizeOf(SqInfo^.Frame),   0);

  SqInfo^.TxtCtr  := 0;
  SqInfo^.StrDate := '';
  SqInfo^.StrTime := '';
End;

Function TMsgBaseSquish.GetFrom: String;
Begin
        GetFrom := BufToStr(SqInfo^.MsgHdr.MsgFrom, 35);
End;

Function TMsgBaseSquish.GetTo: String;
Begin
        GetTo := BufToStr(SqInfo^.MsgHdr.MsgTo, 35);
End;

Function TMsgBaseSquish.GetSubj: String;
Begin
        GetSubj := BufToStr(SqInfo^.MsgHdr.Subj, 72);
End;

Function TMsgBaseSquish.GetTextLen: LongInt;
Begin
        GetTextLen := SqInfo^.TxtCtr;
End;

Procedure TMsgBaseSquish.SetFrom(Str: String);
Begin
        StrToBuf(Str, 35, SqInfo^.MsgHdr.MsgFrom);
End;

Procedure TMsgBaseSquish.SetTo(Str: String);
Begin
        StrToBuf(Str,35, SqInfo^.MsgHdr.MsgTo);
End;

Procedure TMsgBaseSquish.SetSubj(Str: String);
Begin
        StrToBuf(Str,72, SqInfo^.MSgHdr.Subj);
End;

Function TMsgBaseSquish.GetDate: String;
Var
        TmpDate: LongInt;
Begin
        TmpDate := (SqInfo^.MsgHdr.DateWritten shr 16) +
         ((SqInfo^.MsgHdr.DateWritten and $ffff) shl 16);
        GetDate := DateDos2Str(TmpDate, 0);
End;

Function TMsgBaseSquish.GetTime: String;
Var
        TmpDate: LongInt;
Begin
        TmpDate := (SqInfo^.MsgHdr.DateWritten shr 16) +
         ((SqInfo^.MsgHdr.DateWritten and $ffff) shl 16);
        GetTime := TimeDos2Str(TmpDate, False);
End;

Procedure TMsgBaseSquish.SetDate(Str: String);
Begin
        SqInfo^.StrDate := Copy(Str,1,8);
End;

Procedure TMsgBaseSquish.SetTime(Str: String);
Begin
        SqInfo^.StrTime := Copy(Str,1,8);
End;

Procedure TMsgBaseSquish.GetOrig(Var Addr: EchoAddrRec);
Begin
        Addr := SqInfo^.MsgHdr.Orig;
End;

Procedure TMsgBaseSquish.SetOrig(Var Addr: EchoAddrRec);
Begin
        SqInfo^.MsgHdr.Orig := Addr;
End;

Procedure TMsgBaseSquish.GetDest(Var Addr: EchoAddrRec);
Begin
        Addr := SqInfo^.MsgHdr.Dest;
End;

Procedure TMsgBaseSquish.SetDest(Var Addr: EchoAddrRec);
Begin
        SqInfo^.MsgHdr.Dest := Addr;
End;

Function TMsgBaseSquish.SqHashName(Name: String): LongInt;
Var
        Hash            : LongInt;
        Tmp             : LongInt;
        Counter : Word;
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

Procedure TMsgBaseSquish.ReadFrame(FPos: LongInt);
Begin
        ReadVarFrame(SqInfo^.Frame, FPos);
End;

Procedure TMsgBaseSquish.ReadVarFrame(Var Frame: SqFrameHdrType; FPos: LongInt);
Var
        NumRead: Word;
Begin
        Seek(SqInfo^.SqdFile, FPos);
        SqInfo^.Error := IoResult;
        If SqInfo^.Error = 0 Then Begin
                If Not ioBlockRead(SqInfo^.SqdFile, Frame, SizeOf(SqFrameHdrType), NumRead) Then
                        SqInfo^.Error := ioCode;
        End;
End;

Procedure TMsgBaseSquish.WriteFrame(FPos: LongInt);
Begin
        WriteVarFrame(SqInfo^.Frame, FPos);
End;

Procedure TMsgBaseSquish.WriteVarFrame(Var Frame: SqFrameHdrType; FPos: LongInt);
Begin
        Seek(SqInfo^.SqdFile, FPos);
        SqInfo^.Error := IoResult;
        If SqInfo^.Error = 0 Then Begin
                If Not ioBlockWrite(SqInfo^.SqdFile, Frame, SizeOf(SqFrameHdrType)) Then
                        SqInfo^.Error := ioCode;
        End;
End;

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

Procedure TMsgBaseSquish.FindFrame(Var FL: LongInt; Var FramePos: LongInt);
Var
        TmpFrame                        : SqFrameHdrType;
        BestFoundPos    : LongInt;
        BestFoundSize : LongInt;
        BestIdx                         : Word;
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

Procedure TMsgBaseSquish.KillMsg(MsgNum: LongInt);
Var
        i: Word;
        KillPos: LongInt;
        IndexPos: LongInt;
        KillFrame: SqFrameHdrType;
        TmpFrame: SqFrameHdrType;
        CurrMove: LongInt;
        AlreadyLocked: Boolean;
        FreeCtr: Word;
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

Procedure TMsgBaseSquish.ReadMsgHdr(FPos: LongInt);
Var
  NumRead: Word;
Begin
  Seek(SqInfo^.SqdFile, FPos + SqFSize);
  SqInfo^.Error := IoResult;
  If SqInfo^.Error = 0 Then Begin
    If Not ioBlockRead(SqInfo^.SqdFile, SqInfo^.MsgHdr, SizeOf(SqMsgHdrType), NumRead) Then
    SqInfo^.Error := ioCode;
  End;
End;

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

Procedure TMsgBaseSquish.WriteText(FPos: LongInt);
Begin
  Seek(SqInfo^.SqdFile, FPos + SqFSize + SqMSize);
  SqInfo^.Error := IoResult;
  If SqInfo^.Error = 0 Then Begin
    If Not ioBlockWrite(SqInfo^.SqdFile, SqInfo^.MsgChars, SqInfo^.TxtCtr) Then
    SqInfo^.Error := ioCode;
  End;
End;

Function TMsgBaseSquish.GetBeginFrame: LongInt;
Begin
        GetBeginFrame := SqInfo^.SqBase.BeginFrame;
End;

Function TMsgBaseSquish.GetNextFrame: LongInt;
Begin
        GetNextFrame := SqInfo^.Frame.NextFrame;
End;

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

Procedure TMsgBaseSquish.InitText;
Begin
        SqInfo^.TxtCtr := 0;
End;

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

Procedure TMsgBaseSquish.DoChar (Ch: Char);
Begin
        If SqInfo^.TxtCtr < SqTxtBufferSize Then Begin
                Inc(SqInfo^.TxtCtr);
                SqInfo^.MsgChars[SqInfo^.TxtCtr] := Ch;
        End;
End;

Procedure TMsgBaseSquish.DoStringLn(Str: String);
Begin
        DoString(Str);
        DoChar(#13);
End;

Procedure TMsgBaseSquish.KillExcess;
Var
        AlreadyLocked: Boolean;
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

Function TMsgBaseSquish.WriteMsg: Word;
Var
        MsgSize                         : LongInt;
        FrameSize               : LongInt;
        FramePos                        : LongInt;
        TmpFrame                        : SqFrameHdrType;
        TmpDate                         : LongInt;
        TmpDT                           : DateTime;
        TmpStr                          : String;
        AlreadyLocked : Boolean;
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

Function TMsgBaseSquish.GetString(MaxLen: Word): String;
Var
        WPos                    : Word;
        WLen                    : Byte;
        StrDone         : Boolean;

        ReservedWrap : Boolean;
        StartSoft : Boolean;
        CurrLen         : Word;
        StartPos        : Word;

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

Function TMsgBaseSquish.EOM: Boolean;
Begin
  EOM := (SqInfo^.TxtCtr >= SqInfo^.Frame.MsgLength) or (SqInfo^.MsgChars[SqInfo^.TxtCtr] = #0);
End;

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

Function TMsgBaseSquish.GetHighWater: LongInt;
Begin
        GetHighWater := LongInt(SqInfo^.SqBase.HighWater);
End;

Function TMsgBaseSquish.GetHighMsgNum: LongInt;
Begin
        GetHighMsgNum := LongInt(SqInfo^.SqBase.Uid) - 1;
End;

Procedure TMsgBaseSquish.ReadIdx;
Var
        NumRead: Word;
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

Procedure TMsgBaseSquish.SeekFirst(MsgNum: LongInt);
Begin
        SqInfo^.CurrIdx := 1;
        ReadIdx;
        While ((SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg) and
        (MsgNum > LongInt(SqIdx^[SqInfo^.CurrIdx].UMsgId))) Do
                SeekNext;
End;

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

Function TMsgBaseSquish.GetMsgNum: LongInt;
Begin
        If ((SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg) and
        (SqInfo^.CurrIdx > 0)) Then
                GetMsgNum := LongInt(SqIdx^[SqInfo^.CurrIdx].UMsgId)
        Else
                GetMsgNum := -1;
End;

Procedure TMsgBaseSquish.SeekNext;
Begin
        Inc(SqInfo^.CurrIdx);
End;

Procedure TMsgBaseSquish.SeekPrior;
        Begin
        If SqInfo^.CurrIdx > 1 Then
                Dec(SqInfo^.CurrIdx)
        Else
                SqInfo^.CurrIdx := 0;
        End;

Function TMsgBaseSquish.SeekFound: Boolean;
        Begin
        SeekFound := GetMsgNum >= 0;
        End;

Function TMsgBaseSquish.GetIdxFramePos: LongInt;
        Begin
        If SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg Then
                GetIdxFramePos := SqIdx^[SqInfo^.CurrIdx].Ofs
        Else
                GetIdxFramePos := -1;
        End;

Function TMsgBaseSquish.GetIdxHash: LongInt;
        Begin
        If SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg Then
                GetIdxHash := SqIdx^[SqInfo^.CurrIdx].Hash
        Else
                GetIdxHash := 0;
        End;

Function TMsgBaseSquish.IsLocal: Boolean;
Begin
        IsLocal := ((SqInfo^.MsgHdr.Attr and SqMsgLocal) <> 0);
End;

Function TMsgBaseSquish.IsCrash: Boolean;
Begin
        IsCrash := ((SqInfo^.MsgHdr.Attr and SqMsgCrash) <> 0);
End;

Function TMsgBaseSquish.IsKillSent: Boolean;
Begin
        IsKillSent := ((SqInfo^.MsgHdr.Attr and SqMsgKill) <> 0);
End;

Function TMsgBaseSquish.IsSent: Boolean;
Begin
        IsSent := ((SqInfo^.MsgHdr.Attr and SqMsgSent) <> 0);
End;

Function TMsgBaseSquish.IsFAttach: Boolean;
Begin
        IsFAttach := ((SqInfo^.MsgHdr.Attr and SqMsgFile) <> 0);
End;

Function TMsgBaseSquish.IsReqRct: Boolean;
Begin
        IsReqRct := ((SqInfo^.MsgHdr.Attr and SqMsgRRQ) <> 0);
End;

Function TMsgBaseSquish.IsReqAud: Boolean;
Begin
        IsReqAud := ((SqInfo^.MsgHdr.Attr and SqMsgArq) <> 0);
End;

Function TMsgBaseSquish.IsRetRct: Boolean;
Begin
        IsRetRct := ((SqInfo^.MsgHdr.Attr and SqMsgCpt) <> 0);
End;

Function TMsgBaseSquish.IsFileReq: Boolean;
Begin
        IsFileReq := ((SqInfo^.MsgHdr.Attr and SqMsgFreq) <> 0);
End;

Function TMsgBaseSquish.IsRcvd: Boolean;
Begin
        IsRcvd := ((SqInfo^.MsgHdr.Attr and SqMsgRcvd) <> 0);
End;

Function TMsgBaseSquish.IsPriv: Boolean;
Begin
        IsPriv := ((SqInfo^.MsgHdr.Attr and SqMsgPriv) <> 0);
End;

Function TMsgBaseSquish.IsEchoed: Boolean;
Begin
        IsEchoed := ((SqInfo^.MsgHdr.Attr and SqMsgScanned) = 0);
End;

Function TMsgBaseSquish.IsDeleted: Boolean;
Begin
        IsDeleted := False;
End;

Function TMsgBaseSquish.GetRefer: LongInt;
Begin
        GetRefer := LongInt(SqInfo^.MsgHdr.ReplyTo);
End;

Procedure TMsgBaseSquish.SetRefer(Num: LongInt);
Begin
        SqInfo^.MsgHdr.ReplyTo := LongInt(Num);
End;

Function TMsgBaseSquish.GetSeeAlso: LongInt;
Begin
        GetSeeAlso := LongInt(SqInfo^.MsgHdr.Replies[1]);
End;

Procedure TMsgBaseSquish.SetSeeAlso(Num: LongInt);
Begin
        SqInfo^.MsgHdr.Replies[1] := LongInt(Num);
End;

Procedure TMsgBaseSquish.SetAttr(St: Boolean; Mask: LongInt);
Begin
        If St Then
                SqInfo^.MsgHdr.Attr := SqInfo^.MsgHdr.Attr or Mask
        Else
                SqInfo^.MsgHdr.Attr := SqInfo^.MsgHdr.Attr and (Not Mask);
End;

Procedure TMsgBaseSquish.SetLocal(St: Boolean);
Begin
        SetAttr(St, SqMsgLocal);
End;

Procedure TMsgBaseSquish.SetRcvd(St: Boolean);
Begin
        SetAttr(St, SqMsgRcvd);
End;

Procedure TMsgBaseSquish.SetPriv(St: Boolean);
Begin
        SetAttr(St, SqMsgPriv);
End;

Procedure TMsgBaseSquish.SetEcho(ES: Boolean);
Begin
        SetAttr(Not ES, SqMsgScanned);
End;

Procedure TMsgBaseSquish.SetCrash(St: Boolean);
Begin
        SetAttr(St, SqMsgCrash);
End;

Procedure TMsgBaseSquish.SetHold (ST: Boolean);
Begin
        SetAttr (ST, SqMsgHold);
End;

Procedure TMsgBaseSquish.SetKillSent(St: Boolean);
Begin
        SetAttr(St, SqMsgKill);
End;

Procedure TMsgBaseSquish.SetSent(St: Boolean);
Begin
        SetAttr(St, SqMsgSent);
End;

Procedure TMsgBaseSquish.SetFAttach(St: Boolean);
Begin
        SetAttr(St, SqMsgFile);
End;

Procedure TMsgBaseSquish.SetReqRct(St: Boolean);
Begin
        SetAttr(St, SqMsgRrq);
End;

Procedure TMsgBaseSquish.SetReqAud(St: Boolean);
Begin
        SetAttr(St, SqMsgarq);
End;

Procedure TMsgBaseSquish.SetRetRct(St: Boolean);
Begin
        SetAttr(St, SqMsgCpt);
End;

Procedure TMsgBaseSquish.SetFileReq(St: Boolean);
Begin
        SetAttr(St, SqMsgFreq);
End;

Procedure TMsgBaseSquish.MsgStartUp;
Begin
        SqInfo^.CurrentFramePos := GetIdxFramePos;
        SqInfo^.CurrentUID := SqIdx^[SqInfo^.CurrIdx].UMsgId;
        ReadFrame(SqInfo^.CurrentFramePos);
        ReadMsgHdr(SqInfo^.CurrentFramePos);
End;

Procedure TMsgBaseSquish.MsgTxtStartUp;
Var
  ReservedPosition: LongInt; { Original stack slot. }
Begin
        ReadText(SqInfo^.CurrentFramePos);
End;

Procedure TMsgBaseSquish.SetMailType(MT: MsgMailType);
Begin
End;

Function TMsgBaseSquish.GetSubArea: Word;
Begin
        GetSubArea := 0;
End;

Procedure TMsgBaseSquish.ReWriteHdr;
Var
        AlreadyLocked : Boolean;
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

Procedure TMsgBaseSquish.DeleteMsg;
Begin
        KillMsg(SqInfo^.CurrentUID);
End;

Function TMsgBaseSquish.NumberOfMsgs: LongInt;
Var
        TmpBase: SqBaseType;
Begin
        If ReadFile(SqInfo^.FN + '.SQD', TmpBase, SizeOf(TmpBase)) = 0 Then
                NumberOfMsgs := TmpBase.NumMsg
        Else
                NumberOfMsgs := 0;
End;

Function TMsgBaseSquish.GetLastRead(UNum: LongInt): LongInt;
Var
        LRec: LongInt;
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

Procedure TMsgBaseSquish.SetLastRead(UNum: LongInt; LR: LongInt);
Var
        LRec     : LongInt;
        Status : Word;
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

Function TMsgBaseSquish.GetMsgLoc: LongInt;
Begin
        GetMsgLoc := GetMsgNum;
End;

Procedure TMsgBaseSquish.SetMsgLoc(ML: LongInt);
Begin
        SeekFirst(ML);
End;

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

Procedure TMsgBaseSquish.YoursNext;
Var
        WasFound: Boolean;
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

Function TMsgBaseSquish.YoursFound: Boolean;
Begin
        YoursFound := SqInfo^.CurrIdx <= SqInfo^.SqBase.NumMsg;
End;

Function TMsgBaseSquish.GetMsgDisplayNum: LongInt;
Begin
        GetMsgDisplayNum := SqInfo^.CurrIdx;
End;

Function TMsgBaseSquish.GetTxtPos: LongInt;
Begin
        GetTxtPos := SqInfo^.TxtCtr;
End;

Procedure TMsgBaseSquish.SetTxtPos(TP: LongInt);
Begin
        SqInfo^.TxtCtr := TP;
End;

Procedure TMsgBaseSquish.EditMsgInit;
Begin
        SqInfo^.TxtCtr := 0;
End;

Procedure TMsgBaseSquish.EditMsgSave;
Var
  ReservedFrame: array[1..12] of Byte; { Original stack slot. }
Begin
  ReWriteHdr;
End;

End.
