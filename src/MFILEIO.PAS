{ Random file access and DOS record locking. }
unit MFileIO;

{$F+,G+,S-,I+,B-,R-}

interface

const
  ioRetries: Word = 150;
  ioLockWait: Word = 100;

var
  ioCode: Word;  { Last file operation status }

function ioReset(var F: File; RecSize: Word): Boolean;
function ioBlockRead(var F: File; var Rec; Count: Word; var ReadCount: Word): Boolean;
function ioBlockWrite(var F: File; var Rec; Count: Word): Boolean;
function LockFileRegion(var F: File; Start, Count: LongInt): Word;
function DosLockRegion(var F: File; Start, Count: LongInt): Word;
function UnlockFileRegion(var F: File; Start, Count: LongInt): Word;
function LowWord(Value: LongInt): Word;
function HighWord(Value: LongInt): Word;
function FileLength(Name: String): LongInt;
function ReadFile(Name: String; var Rec; Count: Word): Word;
function ReadFileAt(Name: String; var Rec; Count: Word; Position: LongInt): Word;
function WriteFile(Name: String; var Rec; Count: Word): Word;
function WriteFileAt(Name: String; var Rec; Count: Word; Position: LongInt): Word;
function ExtendFile(Name: String; NewSize: LongInt): Word;
function TempFileName(Path: String): String;

implementation

uses Dos, Crt, MCommon;

{ Open an existing file with I/O checking. }
function ioReset(var F: File; RecSize: Word): Boolean;
var
  Retries, Code: Word;  { Attempt count, Result code }
begin
  Retries := ioRetries;
  Code := 5;
  while (Retries > 0) and (Code = 5) do begin
    {$I-}Reset(F, RecSize);{$I+}
    Code := IOResult;
    Dec(Retries);
  end;
  ioCode := Code;
  ioReset := Code = 0;
end;

{ Read a block and track the transfer count. }
function ioBlockRead(var F: File; var Rec; Count: Word; var ReadCount: Word): Boolean;
var
  Retries, Code: Word;  { Attempt count, Result code }
begin
  Retries := ioRetries;
  Code := 5;
  while (Retries > 0) and (Code = 5) do begin
    {$I-}BlockRead(F, Rec, Count, ReadCount);{$I+}
    Code := IOResult;
    Dec(Retries);
  end;
  ioCode := Code;
  ioBlockRead := Code = 0;
end;

{ Write a block and track the transfer count. }
function ioBlockWrite(var F: File; var Rec; Count: Word): Boolean;
var
  Retries, Code: Word;  { Attempt count, Result code }
begin
  Retries := ioRetries;
  Code := 5;
  while (Retries > 0) and (Code = 5) do begin
    {$I-}BlockWrite(F, Rec, Count);{$I+}
    Code := IOResult;
    Dec(Retries);
  end;
  ioCode := Code;
  ioBlockWrite := Code = 0;
end;

{ Lock a byte range for exclusive access. }
function LockFileRegion(var F: File; Start, Count: LongInt): Word;
var
  Retries, Code: Word;  { Attempt count, Result code }
begin
  Retries := ioRetries;
  Code := 33;
  while (Retries > 0) and (Code = 33) do begin
    Code := DosLockRegion(F, Start, Count);
    Dec(Retries);
    if Code = 33 then Delay(ioLockWait);
  end;
  if Code = 1 then Code := 0;
  LockFileRegion := Code;
end;

{ Issue the DOS region locking request. }
function DosLockRegion(var F: File; Start, Count: LongInt): Word;
var
  Handle, StartHigh, StartLow, CountHigh, CountLow: Word;  { Caller alias, Result of HighWord, Result of LowWord }
  Regs: Registers;  { Interrupt register values }
begin
  Handle := FileRec(F).Handle;
  StartHigh := HighWord(Start);
  StartLow := LowWord(Start);
  CountHigh := HighWord(Count);
  CountLow := LowWord(Count);
  Regs.AH := $5C;
  Regs.AL := 0;
  Regs.BX := Handle;
  Regs.CX := StartHigh;
  Regs.DX := StartLow;
  Regs.SI := CountHigh;
  Regs.DI := CountLow;
  MsDos(Regs);
  if Regs.Flags and FCarry = 0 then Regs.AX := 0;
  Handle := Regs.AX;
  if Handle = 1 then Handle := 0;
  DosLockRegion := Handle;
end;

{ Release a locked byte range. }
function UnlockFileRegion(var F: File; Start, Count: LongInt): Word;
var
  Handle, StartHigh, StartLow, CountHigh, CountLow: Word;  { Caller alias, Result of HighWord, Result of LowWord }
  Regs: Registers;  { Interrupt register values }
begin
  Handle := FileRec(F).Handle;
  StartHigh := HighWord(Start);
  StartLow := LowWord(Start);
  CountHigh := HighWord(Count);
  CountLow := LowWord(Count);
  Regs.AH := $5C;
  Regs.AL := 1;
  Regs.BX := Handle;
  Regs.CX := StartHigh;
  Regs.DX := StartLow;
  Regs.SI := CountHigh;
  Regs.DI := CountLow;
  MsDos(Regs);
  if Regs.Flags and FCarry = 0 then Regs.AX := 0;
  Handle := Regs.AX;
  if Handle = 1 then Handle := 0;
  UnlockFileRegion := Handle;
end;

{ Extract the lower 16 bits. }
function LowWord(Value: LongInt): Word;
begin
  LowWord := Value and $FFFF;
end;

{ Extract the upper 16 bits. }
function HighWord(Value: LongInt): Word;
begin
  HighWord := Value shr 16;
end;

{ Determine the file size. }
function FileLength(Name: String): LongInt;
var
  Info: SearchRec;  { Entry details }
begin
  FindFirst(Name, AnyFile, Info);
  if DosError = 0 then FileLength := Info.Size else FileLength := -1;
end;

{ Read from the current position. }
function ReadFile(Name: String; var Rec; Count: Word): Word;
begin
  ReadFile := ReadFileAt(Name, Rec, Count, 0);
end;

{ Read at a specified offset. }
function ReadFileAt(Name: String; var Rec; Count: Word; Position: LongInt): Word;
var
  F: File;  { Stream for Name }
  Code, ReadCount: Word;  { Result code, Argument to ioBlockRead }
begin
  Code := 0;
  if not FileExist(Name) then Code := 8888;
  if Code = 0 then Assign(F, Name);
  FileMode := 66;
  {$I-}Reset(F, 1);{$I+}
  Code := IOResult;
  if Code = 0 then begin
    Seek(F, Position);
    Code := IOResult;
  end;
  if Code = 0 then
    if not ioBlockRead(F, Rec, Count, ReadCount) then Code := ioCode;
  if Code = 0 then begin
    Close(F);
    Code := IOResult;
  end;
  ReadFileAt := Code;
end;

{ Write at the current position. }
function WriteFile(Name: String; var Rec; Count: Word): Word;
begin
  WriteFile := WriteFileAt(Name, Rec, Count, 0);
end;

{ Write at a specified offset. }
function WriteFileAt(Name: String; var Rec; Count: Word; Position: LongInt): Word;
var
  F: File;  { Stream for Name }
  Code: Word;  { Result code }
begin
  Code := 0;

  Assign(F, Name);
  FileMode := 66;
  if FileExist(Name) then begin
    {$I-}Reset(F, 1);{$I+}
    if IOResult <> 0 then Code := IOResult;
  end else begin
    Rewrite(F, 1);
    Code := IOResult;
  end;

  if Code = 0 then begin
    Seek(F, Position);
    Code := IOResult;
  end;
  if (Code = 0) and (Count > 0) then
    if not ioBlockWrite(F, Rec, Count) then Code := ioCode;
  if Code = 0 then begin
    Close(F);
    Code := IOResult;
  end;
  WriteFileAt := Code;
end;

{ Grow the file to the requested length. }
function ExtendFile(Name: String; NewSize: LongInt): Word;
const
  BufferSize = 8000;
var
  F: File;  { Stream for Name }
  Code: Word;  { Result code }
  Buffer: Pointer;  { I/O buffer }
begin
  Code := 0;
  GetMem(Buffer, BufferSize);
  if Buffer = nil then Code := 10;
  if Code = 0 then begin
    FillChar(Buffer^, BufferSize, 0);

  Assign(F, Name);
  FileMode := 66;
  if FileExist(Name) then begin
    {$I-}Reset(F, 1);{$I+}
    if IOResult <> 0 then Code := IOResult;
  end else begin
    Rewrite(F, 1);
    Code := IOResult;
  end;

  end;
  if Code = 0 then begin
    Seek(F, FileSize(F));
    Code := IOResult;
  end;
  if Code = 0 then
    while (NewSize - BufferSize > FileSize(F)) and (Code = 0) do
      if not ioBlockWrite(F, Buffer^, BufferSize) then Code := ioCode;
  if (Code = 0) and (FileSize(F) < NewSize) then
    if not ioBlockWrite(F, Buffer^, NewSize - FileSize(F)) then Code := ioCode;
  if Code = 0 then begin
    Close(F);
    Code := IOResult;
  end;
  FreeMem(Buffer, BufferSize);
  ExtendFile := Code;
end;

{ Choose a temporary file name. }
function TempFileName(Path: String): String;
var
  PathOfs, PathSeg, Handle, Status: Word;  { Address of DOS path string, Caller alias, Account state }
  Work: String;  { Result of Path }
begin
  PathSeg := Seg(Work[1]);
  PathOfs := Ofs(Work[1]);
  if (Length(Path) > 0) and (Path[Length(Path)] <> '\') then
    Work := Path + '\'
  else
    Work := Path;
  for Status := 1 to 16 do Work[Length(Work) + Status] := #0;
  Status := 0;
  asm
    push ds
    mov ah, $5a
    mov ch, 0
    mov dx, PathSeg
    mov ds, dx
    mov dx, PathOfs
    mov cl, 0
    int $21
    mov Handle, ax
    mov ax, 1
    jc @@error
    mov bx, Handle
    mov ah, $3e
    int $21
    mov ax, 2
    jc @@error
    mov ah, $41
    mov dx, PathSeg
    mov ds, dx
    mov dx, PathOfs
    int $21
    mov ax, 3
    jc @@error
    jmp @@done
  @@error:
    mov Status, ax
  @@done:
    pop ds
  end;
  Work[0] := #255;
  Work[0] := Chr(Pos(#0, Work) - 1);
  if Status = 0 then TempFileName := Work else TempFileName := '';
end;

end.
