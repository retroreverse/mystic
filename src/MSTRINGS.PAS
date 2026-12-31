{ String formatting and date conversion. }
unit MStrings;

{$A+,F+,G+,S-,B-,R-,N-}

interface

uses Dos;

function strStripLow(S: String): String;
function strStripMCI(S: String): String;
function strMCILen(S: String): Byte;
function strRep(Value: Char; Len: Byte): String;
function strPadC(S: String; Len: Byte; Value: Char): String;
function LoCase(Value: Char): Char;
function strS2I(S: String): LongInt;
function strZero(Num: Word): String;
function DateJulian2Str(Stamp: LongInt; Format: Byte): String;
function DateDos2Str(Stamp: LongInt; Format: Byte): String;
function TimeDos2Str(Stamp: LongInt; Twelve: Boolean): String;
function strI2S(Num: LongInt): String;
function strComma(Num: LongInt): String;
function strTitle(S: String): String;
function strPadL(S: String; Len: Byte; Value: Char): String;
function strPadR(S: String; Len: Byte; Value: Char): String;
function strUpper(S: String): String;
function strLower(S: String): String;
function strStripL(S: String; Value: Char): String;
function strStripR(S: String; Value: Char): String;
function strStripB(S: String; Value: Char): String;
function FormatDateTime(DT: DateTime; Format: String): String;
function MonthName(Month: Word): String;
function BufToStr(var Buf; Len: Byte): String;
procedure StrToBuf(S: String; Len: Byte; var Buf);
function DateStr2Julian(S: String): LongInt;
function DateStr2Dos(S: String): LongInt;

implementation

uses MCommon;

{ Strip control characters. }
function strStripLow(S: String): String;
assembler;
asm
    push ds
    cld
    lds si, [bp+6]
    xor ax, ax
    lodsb
    xchg ax, cx
    les di, [bp+10]
    inc di
    jcxz @@length
  @@next:
    lodsb
    cmp al, ' '
    jb @@skip
    stosb
  @@skip:
    loop @@next
  @@length:
    xchg ax, di
    mov di, [bp+10]
    sub ax, di
    dec ax
    stosb
    pop ds
end;

{ Remove MCI display codes. }
function strStripMCI(S: String): String;
begin
  while Pos('|', S) > 0 do Delete(S, Pos('|', S), 3);
  strStripMCI := S;
end;

{ Measure text without MCI codes. }
function strMCILen(S: String): Byte;
var
  P: Byte;
begin
  repeat
    P := Pos('|', S);
    if (P > 0) and (P < Length(S) - 1) then
      Delete(S, P, 3)
    else
      Break;
  until False;
  strMCILen := Length(S);
end;

{ Build a repeated string. }
function strRep(Value: Char; Len: Byte): String;
assembler;
asm
    xor cx, cx
    mov al, Value
    mov cl, Len
    les di, [bp+10]
    mov es:[di], cl
    inc di
    cld
    rep stosb
end;

{ Center text in a padded field. }
function strPadC(S: String; Len: Byte; Value: Char): String;
var
  Space, Extra: Byte;  { Argument to strRep, Reserved extension bytes }
begin
  Space := (Len - Length(S)) div 2;
  Extra := Len - ((Space * 2) + Length(S));
  strPadC := strRep(Value, Space) + S + strRep(Value, Space + Extra);
end;

{ Lowercase a character. }
function LoCase(Value: Char): Char;
assembler;
asm
  mov al, Value
  cmp al, 'A'
  jb @@done
  cmp al, 'Z'
  ja @@done
  add al, 32
@@done:
end;

{ Convert decimal text to an integer. }
function strS2I(S: String): LongInt;
var
  Error: Integer;  { I/O or processing error }
  Num: LongInt;  { Entry number }
begin
  S := strStripB(S, ' ');
  Val(S, Num, Error);
  if Error = 0 then strS2I := Num else strS2I := 0;
end;

{ Pad with leading zeroes. }
function strZero(Num: Word): String;
begin
  if Length(strI2S(Num)) = 1 then
    strZero := '0' + strI2S(Num)
  else
    strZero := strI2S(Num);
end;

{ Format a Julian date. }
function DateJulian2Str(Stamp: LongInt; Format: Byte): String;
var
  M, D, Y: String[2];
  Temp1, Temp2, Temp3, Temp4, Temp5: Real;
begin
  Temp1 := Stamp + 68569.0;
  Temp2 := Int(4 * Temp1 / 146097.0);
  Temp1 := Temp1 - Int((146097.0 * Temp2 + 3) / 4);
  Temp3 := Int(4000.0 * (Temp1 + 1) / 1461001.0);
  Temp1 := Temp1 - Int(1461.0 * Temp3 / 4.0) + 31.0;
  Temp4 := Int(80 * Temp1 / 2447.0);
  Temp5 := Temp1 - Int(2447.0 * Temp4 / 80.0);
  Temp1 := Int(Temp4 / 11);
  Temp4 := Temp4 + 2 - 12 * Temp1;
  Temp3 := 100 * (Temp2 - 49) + Temp3 + Temp1;
  Y := Copy(strI2S(Trunc(Temp3)), 3, 2);
  M := strZero(Trunc(Temp4));
  D := strZero(Trunc(Temp5));

  if Format = 0 then Format := CurrentUser.DateOrder;
  case Format of
    1: DateJulian2Str := M + '/' + D + '/' + Y;
    2: DateJulian2Str := D + '/' + M + '/' + Y;
    3: DateJulian2Str := Y + '/' + D + '/' + M;
  end;
end;

{ Format a DOS date. }
function DateDos2Str(Stamp: LongInt; Format: Byte): String;
var
  DT: DateTime;  { Date and time stamp }
  M, D, Y: String[2];
begin
  UnpackTime(Stamp, DT);
  M := strZero(DT.Month);
  D := strZero(DT.Day);
  Y := Copy(strI2S(DT.Year), 3, 2);

  if Format = 0 then Format := CurrentUser.DateOrder;
  case Format of
    1: DateDos2Str := M + '/' + D + '/' + Y;
    2: DateDos2Str := D + '/' + M + '/' + Y;
    3: DateDos2Str := Y + '/' + D + '/' + M;
  end;
end;

{ Format a DOS time. }
function TimeDos2Str(Stamp: LongInt; Twelve: Boolean): String;
var
  DT: DateTime;  { Date and time stamp }
begin
  UnpackTime(Stamp, DT);
  if Twelve then begin
    if DT.Hour > 12 then
      TimeDos2Str := strZero(DT.Hour - 12) + ':' + strZero(DT.Min) + 'p'
    else begin
      if DT.Hour = 0 then Inc(DT.Hour, 12);
      TimeDos2Str := strZero(DT.Hour) + ':' + strZero(DT.Min) + 'a';
    end;
  end else
    TimeDos2Str := strZero(DT.Hour) + ':' + strZero(DT.Min) + ':' + strZero(DT.Sec);
end;

{ Convert a number to text. }
function strI2S(Num: LongInt): String;
var
  Work: String;  { Work text }
begin
  Str(Num, Work);
  strI2S := Work;
end;

{ Insert thousands separators. }
function strComma(Num: LongInt): String;
var
  Work: String;  { Work text }
  Index: Integer;  { Current entry number }
begin
  Str(Num, Work);
  Index := Length(Work) - 2;
  while Index > 1 do begin
    Insert(',', Work, Index);
    Dec(Index, 3);
  end;
  strComma := Work;
end;

{ Capitalize the words in a string. }
function strTitle(S: String): String;
var
  I: Byte;
begin
  for I := 1 to Length(S) do
    if (I = 1) or (S[I - 1] = ' ') then
      S[I] := UpCase(S[I])
    else
      S[I] := LoCase(S[I]);
  strTitle := S;
end;

{ Pad text to the requested width. }
function strPadL(S: String; Len: Byte; Value: Char): String;
assembler;
asm
    push ds
    cld
    les di, [bp+14]
    mov al, Len
    xor ah, ah
    mov cx, ax
    stosb
    lds si, [bp+10]
    lodsb
    mov bl, al
    sub cx, ax
    jle @@copy
    mov al, Value
    rep stosb
  @@copy:
    mov cl, bl
    rep movsb
    pop ds
end;

{ Pad text to the requested width. }
function strPadR(S: String; Len: Byte; Value: Char): String;
assembler;
asm
    push ds
    lds si, [bp+10]
    les di, [bp+14]
    lodsb
    xor ah, ah
    mov cx, ax
    mov al, Len
    stosb
    mov bx, cx
    rep movsb
    xor ch, ch
    mov cl, Len
    sub cx, bx
    jle @@done
    mov al, Value
    rep stosb
  @@done:
    pop ds
end;

{ Convert text to uppercase. }
function strUpper(S: String): String;
assembler;
asm
    push ds
    lds si, [bp+6]
    les di, [bp+10]
    cld
    lodsb
    stosb
    xor ch, ch
    mov cl, al
    jcxz @@done
  @@next:
    lodsb
    cmp al, 'a'
    jb @@copy
    cmp al, 'z'
    ja @@copy
    sub al, 32
  @@copy:
    stosb
    loop @@next
  @@done:
    pop ds
end;

{ Convert text to lowercase. }
function strLower(S: String): String;
var
  I: Byte;
begin
  for I := 1 to Length(S) do S[I] := LoCase(S[I]);
  strLower := S;
end;

{ Trim the left edge. }
function strStripL(S: String; Value: Char): String;
begin
  while (S[1] = Value) and (Length(S) > 0) do S := Copy(S, 2, Length(S));
  strStripL := S;
end;

{ Trim the right edge. }
function strStripR(S: String; Value: Char): String;
begin
  while S[Length(S)] = Value do Dec(S[0]);
  strStripR := S;
end;

{ Trim both edges. }
function strStripB(S: String; Value: Char): String;
begin
  strStripB := strStripR(strStripL(S, Value), Value);
end;

{ Format date and time fields. }
function FormatDateTime(DT: DateTime; Format: String): String;
var
  D, M: String[2];
  Mon: String[3];  { Result of MonthName }
  Y: String[4];
  H, Min, Sec: String[2];  { Argument to strI2S }
  Work: String;  { Result of Format }
  P, I: Word;
begin
  Work := Format;
  Format := strUpper(Format);
  D := Copy(strPadL(strI2S(DT.Day), 2, '0'), 1, 2);
  M := Copy(strPadL(strI2S(DT.Month), 2, '0'), 1, 2);
  Y := Copy(strPadL(strI2S(DT.Year), 4, '0'), 1, 4);
  H := Copy(strPadL(strI2S(DT.Hour), 2, ' '), 1, 2);
  Min := Copy(strPadL(strI2S(DT.Min), 2, '0'), 1, 2);
  Sec := Copy(strPadL(strI2S(DT.Sec), 2, '0'), 1, 2);
  Mon := MonthName(DT.Month);
  if Pos('YYYY', Format) = 0 then Y := Copy(Y, 3, 2);
  P := Pos('DD', Format);
  if P > 0 then
    for I := 1 to Length(D) do Work[P + I - 1] := D[I];
  P := Pos('YY', Format);
  if P > 0 then
    for I := 1 to Length(Y) do Work[P + I - 1] := Y[I];
  P := Pos('MM', Format);
  if P > 0 then
    for I := 1 to Length(M) do Work[P + I - 1] := M[I];
  P := Pos('HH', Format);
  if P > 0 then
    for I := 1 to Length(H) do Work[P + I - 1] := H[I];
  P := Pos('SS', Format);
  if P > 0 then
    for I := 1 to Length(Sec) do Work[P + I - 1] := Sec[I];
  P := Pos('II', Format);
  if P > 0 then
    for I := 1 to Length(Min) do Work[P + I - 1] := Min[I];
  P := Pos('NNN', Format);
  if P > 0 then
    for I := 1 to Length(Mon) do Work[P + I - 1] := Mon[I];
  FormatDateTime := Work;
end;

{ Look up a month name. }
function MonthName(Month: Word): String;
begin
  case Month of
    1: MonthName := 'Jan';
    2: MonthName := 'Feb';
    3: MonthName := 'Mar';
    4: MonthName := 'Apr';
    5: MonthName := 'May';
    6: MonthName := 'Jun';
    7: MonthName := 'Jul';
    8: MonthName := 'Aug';
    9: MonthName := 'Sep';
    10: MonthName := 'Oct';
    11: MonthName := 'Nov';
    12: MonthName := 'Dec';
  else
    MonthName := '???';
  end;
end;

{ Convert a buffer to a Pascal string. }
function BufToStr(var Buf; Len: Byte): String;
var
  P: Word;
  Work: String;  { Data to copy }
begin
  Move(Buf, Work[1], Len);
  Work[0] := Chr(Len);
  P := Pos(#0, Work);
  if P > 0 then Work[0] := Chr(P - 1);
  BufToStr := Work;
end;

{ Copy a Pascal string to a buffer. }
procedure StrToBuf(S: String; Len: Byte; var Buf);
begin
  if Length(S) >= Len then begin
    S[Len] := #0;
    Move(S[1], Buf, Len);
  end else begin
    S[Length(S) + 1] := #0;
    Move(S[1], Buf, Length(S) + 1);
  end;
end;

{ Parse text into a Julian date. }
function DateStr2Julian(S: String): LongInt;
var
  Month, Day, Year: Integer;  { Calendar fields }
  Temp, Temp2: Real;
begin
  Month := strS2I(Copy(S, 1, 2));
  Day := strS2I(Copy(S, 4, 2));
  Year := strS2I(Copy(S, 7, 2));
  if Year < 20 then Inc(Year, 2000) else Inc(Year, 1900);
  Temp2 := Int((Month - 14) / 12);
  Temp := Day - 32075 + Int((Year + 4800 + Temp2) * 1461 / 4);
  Temp := Int((Month - 2 - Temp2 * 12) * 367 / 12) + Temp;
  Temp := Temp - Int(3 * Int((Year + 4900 + Temp2) / 100) / 4);
  DateStr2Julian := Trunc(Temp);
end;

{ Parse text into a DOS date. }
function DateStr2Dos(S: String): LongInt;
var
  DT: DateTime;  { Date and time stamp }
  Stamp: LongInt;  { Argument to PackTime }
begin
  DT.Year := strS2I(Copy(S, 7, 2));
  if DT.Year < 80 then Inc(DT.Year, 2000) else Inc(DT.Year, 1900);
  DT.Month := strS2I(Copy(S, 1, 2));
  DT.Day := strS2I(Copy(S, 4, 2));
  DT.Hour := 0;
  DT.Min := 0;
  DT.Sec := 0;
  PackTime(DT, Stamp);
  DateStr2Dos := Stamp;
end;

end.
