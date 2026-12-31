{ ARJ headers and member enumeration. }
Unit AViewARJ;

{$F+,O+,G+,A+,S-,I-}

Interface

Uses
  Dos,
  AView;

Const
  flag_DIR = $10;

Type
  AFHeader = Packed Record
    HeadId  : Word;  { +0x00 Format identifier }
    BHdrSz  : Word;  { +0x02 Basic header length }
    HdrSz   : Byte;  { +0x04 Header size in bytes }
    AVNo    : Byte;  { +0x05 Archive format version }
    MAVX    : Byte;  { +0x06 Minimum extractor version }
    HostOS  : Byte;  { +0x07 Originating operating system }
    Flags   : Byte;  { +0x08 Attribute flags }
    SVer    : Byte;  { +0x09 Header version }
    FType   : Byte;  { +0x0A Member type }
    Res1    : Byte;  { +0x0B Reserved space }
    DOS_DT  : LongInt;  { +0x0C Packed DOS timestamp }
    CSize   : LongInt;  { +0x10 Compressed byte count }
    OSize   : LongInt;  { +0x14 Uncompressed byte count }
    SEFP    : LongInt;  { +0x18 Stored file checksum }
    FSFPos  : Word;  { +0x1C File specification offset }
    SEDLgn  : Word;  { +0x1E Extended header field }
    Res2    : Word;  { +0x20 Reserved space }
    NameDat : Array[1..120] of Char;  { +0x22 Member name bytes }
    Res3    : Array[1..10] of Char;  { +0x9A Reserved space }
  End;

Type
  PArjArchive = ^TArjArchive;
  TArjArchive = Object(TGeneralArchive)
    Constructor Init;
    Procedure   FindFirst (Var SR : ArcSearchRec); Virtual;
    Procedure   FindNext  (Var SR : ArcSearchRec); Virtual;
  Private
    _FHdr : AFHeader;  { Current member header }
    _SL   : LongInt;  { Archive search position }
    Procedure GetHeader (Var SR : ArcSearchRec);
  End;

Const
  BSize = 4096;

Var
  BUFF : Array[1..BSize] of Byte;  { I/O buffer }

Implementation

{ Initialize the archive reader. }
Constructor TArjArchive.Init;
Begin
  FillChar (_FHdr, SizeOf(_FHdr), 0);
End;

{ Read the next archive member header. }
Procedure TArjArchive.GetHeader(var sr:ArcSearchRec);
Var
  {$IFDEF MSDOS}
  BC : Word;  { Block transfer data }
  {$ELSE}
  BC : LongInt;  { Block transfer data }
  {$ENDIF}
  B  : Byte;
Begin
  FillChar (_FHdr, SizeOf(_FHdr), #0);
  FillChar (Buff, BSize, #0);
  Seek (ArcFile, _SL);
  BlockRead (ArcFile, BUFF, BSIZE, BC);
  Move(BUFF[1], _FHdr, SizeOf(_FHdr));
  With _FHdr Do Begin
    If BHdrSz > 0 Then Begin
      B       := 1;
      SR.Name := '';
      While NameDat[B] <> #0 Do Begin
        If NameDat[B] = '/' Then
          SR.Name := ''
        Else
          SR.Name := SR.Name + NameDat[B];
        Inc(B);
      End;
      SR.Size := BHdrSz + CSize;
      If FType = 2 Then SR.Size := BHdrSz;
      If BHdrSz = 0 Then SR.Size := 0;
      Inc(_SL, SR.Size + 10);
      SR.Time := DOS_DT;
{      If Flags and flag_DIR > 0 Then SR.Attr := 16 Else SR.Attr := 0;}
{		If (SR.Name[Length(SR.Name)] = '/') and (SR.Size = 0) Then SR.Attr := 16;}

    End;
  End;
End;

{ Start enumerating archive members. }
Procedure TArjArchive.FindFirst (Var SR : ArcSearchRec);
Begin
  _SL := 0;
  GetHeader (SR);
  GetHeader (SR);
End;

{ Advance to the next archive member. }
Procedure TArjArchive.FindNext (Var SR : ArcSearchRec);
Begin
  GetHeader(SR);
End;

End.
