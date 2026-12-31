{ ZIP headers and member enumeration. }
Unit AViewZip;

{$F+,O+,G+,A-,S-,I-}

Interface

Uses
  DOS,
  AView;

Type
  ZFLocalHeader = Record
    Signature  : LongInt;  { Identification signature }
    Version,
    GPBFlag,
    Compress,
    Date,
    Time       : Word;  { File time stamp }
    CRC32,
    CSize,
    USize      : LongInt;  { Uncompressed byte count }
    FNameLen,
    ExtraField : Word;  { Extra header bytes }
  End;

  ZFCentralHeader = Record
    Signature  : LongInt;  { Identification signature }
    Version    : Word;  { Format version }
    Needed     : Word;  { Minimum reader version }
    Flags      : Word;  { Attribute flags }
    Compress   : Word;  { Compression method }
    Date       : Word;  { Calendar date }
    Time       : Word;  { File time stamp }
    Crc32      : LongInt;  { Uncompressed data checksum }
    CSize      : LongInt;  { Compressed byte count }
    USize      : LongInt;  { Uncompressed byte count }
    FNameLen   : Word;  { Length of stored name }
    ExtraField : Word;  { Extra header bytes }
    CommentLen : Word;  { Archive comment length }
    DiskStart  : Word;  { First disk containing this entry }
    iFileAttr  : Word;  { Internal member attributes }
    eFileAttr  : LongInt;  { External member attributes }
    Offset     : LongInt;  { Byte offset }
  End;

Type
  PZipArchive = ^TZipArchive;

  TZipArchive = Object(TGeneralArchive)
    Constructor Init;
    Procedure   FindFirst (Var SR : ArcSearchRec); Virtual;
    Procedure   FindNext  (Var SR : ArcSearchRec); Virtual;

    Private
                Hdr     : ZFLocalHeader;  { Local file header }
                cHdr    : ZFCentralHeader;  { Central directory header }
                cFile : Word;  { Archive data stream }
                tFile : Word;  { Archive data stream }
                Procedure GetHeader (Var SR : ArcSearchRec);
  End;

Implementation

Const
  LocalSig   = $04034B50;
  CentralSig = $02014b50;

{ Initialize the archive reader. }
Constructor TZipArchive.Init;
Begin
  tFile  := 0;
  cFile  := 0;
End;

{ Read the next archive member header. }
Procedure TZipArchive.GetHeader (Var SR : ArcSearchRec);
Var
  S : String;
Begin
  FillChar (SR, SizeOf(SR), 0);
  S := '';

  If Eof(ArcFile) or (cFile = tFile) Then Exit;

  BlockRead (ArcFile, cHdr, SizeOf(cHdr));
  BlockRead (ArcFile, S[1], cHdr.FNameLen);

  S[0] := Chr(cHdr.FNameLen);

  If cHdr.Signature = CentralSig Then Begin
    Inc (cFile);

    If (S[Length(S)] = '/') and (cHdr.uSize = 0) Then SR.Attr := 16;

    SR.Name := S;
    SR.Size := cHdr.uSize;
    SR.Time := cHdr.Date + cHdr.Time * LongInt(256 * 256);
  End;

  Seek (ArcFile, FilePos(ArcFile) + cHdr.ExtraField + cHdr.CommentLen);
End;

{ Start enumerating archive members. }
Procedure TZipArchive.FindFirst (Var SR : ArcSearchRec);
Var
  CurPos : LongInt;  { Current position }
  bRead  : Word;  { Bytes read }
Begin
  BlockRead (ArcFile, Hdr, SizeOf(Hdr));

  While Hdr.Signature = LocalSig Do Begin
    Inc (tFile);
    CurPos := FilePos(ArcFile) + Hdr.FNameLen + Hdr.ExtraField + Hdr.cSize;
    Seek (ArcFile, CurPos);
    BlockRead (ArcFile, Hdr, SizeOf(Hdr), bRead);
    If bRead = 0 Then Exit;
  End;

  Seek (ArcFile, CurPos);

  GetHeader(SR);
End;

{ Advance to the next archive member. }
Procedure TZipArchive.FindNext (Var SR : ArcSearchRec);
Begin
  GetHeader(SR);
End;

End.
