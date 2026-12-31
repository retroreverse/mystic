{ Archive format detection and member enumeration. }
Unit AView;

{$F+,O+,G+,A+,S-,I+}

Interface

Uses Dos;

Type
  ArcSearchRec = Record
    Name : String[50];  { Archive member name }
    Size : LongInt;  { File size in bytes }
    Time : LongInt;  { File time stamp }
    Attr : Byte;  { Member attributes }
  End;

Type
  PGeneralArchive = ^TGeneralArchive;
  TGeneralArchive = Object
    ArcFile : File;  { Open archive stream }
    Constructor Init;
    Destructor  Done; Virtual;
    Procedure   FindFirst (Var SR: ArcSearchRec); Virtual;
    Procedure   FindNext  (Var SR: ArcSearchRec); Virtual;
  End;

Type
  PArchive = ^TArchive;
  TArchive = Object
    Constructor Init;
    Destructor  Done;
    Function    Name      (n:string) : Boolean;
    Procedure   FindFirst (Var SR: ArcSearchRec);
    Procedure   FindNext  (Var SR: ArcSearchRec);
  Private
    _Name    : String;  { Archive path }
    _Archive : PGeneralArchive;  { Reader selected for this format }
  End;

Function Get_Arc_Type (Name: String) : Char;

Implementation

Uses
  AViewZIP,
  AViewARJ,
  AViewLZH,
  AViewRAR;

{ Identify the archive format. }
Function Get_Arc_Type (Name: String) : Char;
Var
  ArcFile : File;  { Open archive stream }
  Buf     : Array[1..3] of Char;  { I/O buffer }
Begin
  Get_Arc_Type := '?';
  If Name = '' Then Exit;

  Assign (ArcFile, Name);
  {$I-} Reset (ArcFile, 1); {$I+}
  If IoResult <> 0 Then Exit;

  BlockRead (ArcFile, Buf, SizeOf(Buf));
  Close (ArcFile);

  If (Buf[1] = 'R') and (Buf[2] = 'a') and (Buf[3] = 'r') Then
    Get_Arc_Type := 'R'
  Else

  If (Buf[1] = #$60) And (Buf[2] = #$EA) Then
    Get_Arc_Type := 'A'
  Else

  If (Buf[1] = 'P') And (Buf[2] = 'K') Then
    Get_Arc_Type := 'Z'
  Else

  If Pos('.LZH', Name) > 0 Then
    Get_Arc_Type := 'L';
End;

{ No initialization required. }
Constructor TGeneralArchive.Init;
Begin
End;

{ No cleanup required. }
Destructor TGeneralArchive.Done;
Begin
End;

{ Override to start enumerating archive members. }
Procedure TGeneralArchive.FindFirst(var sr:ArcSearchRec);
Begin
End;

{ Override to advance to the next archive member. }
Procedure TGeneralArchive.FindNext(var sr:ArcSearchRec);
Begin
End;

{ Initialize the archive reader. }
Constructor TArchive.Init;
Begin
  _Name    := '';
  _Archive := Nil;
End;

{ Release resources for the archive reader. }
Destructor TArchive.Done;
Begin
  If _Archive <> Nil Then Begin
    Close   (_Archive^.ArcFile);
    Dispose (_Archive, Done);
  End;
End;

{ Select the archive reader for the supplied filename. }
Function TArchive.Name (N: String): Boolean;
Var
  SR : SearchRec;  { Search result }
Begin
  If _Archive <> Nil Then Begin
    Close   (_Archive^.ArcFile);
    Dispose (_Archive, Done);
    _Archive := Nil;
  End;

  Name  := False;
  _Name := N;

  Dos.FindFirst(_Name, AnyFile, SR);

  If DosError <> 0 Then Exit;

  Case Get_Arc_Type(_Name) of
    '?' : Exit;
    'A' : _Archive := New(PArjArchive, Init);
    'Z' : _Archive := New(PZipArchive, Init);
    'L' : _Archive := New(PLzhArchive, Init);
    'R' : _Archive := New(PRarArchive, Init);
  End;

  Assign(_Archive^.ArcFile, N);
  {$I-} Reset(_Archive^.ArcFile, 1); {$I+}
  If IoResult <> 0 Then Begin
    Dispose (_Archive);
    Exit;
  End;

  Name := True;
End;

{ Start enumerating archive members. }
Procedure TArchive.FindFirst (Var SR : ArcSearchRec);
Begin
  FillChar(SR, SizeOf(SR), 0);
  If _Archive = Nil Then Exit;
  _Archive^.FindFirst(SR);
End;

{ Advance to the next archive member. }
Procedure TArchive.FindNext(var sr:ArcSearchRec);
Begin
  FillChar(SR, SizeOf(SR), 0);
  If _Archive = Nil Then Exit;
  _Archive^.FindNext(SR);
End;

End.
