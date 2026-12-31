{ MPL instruction dispatch and expression evaluation. }
unit MPLEXEC;

{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

procedure ExecuteMPL(S: String);

implementation

uses Crt, Dos, Records, MStrings, MCommon, BBSMenu, BBSGen;

const
  MPEHeader: String[11] = '[MPE v003]'#26;

type
  Str80 = String[80];
  PVarRec = ^VarRec;
  VarRec = record
    ID: Byte;  { Variable identifier }
    VarType: ShortInt;  { MPL value type }
    ArrayIdx: Byte;  { Array subscript }
    case Byte of
      0: (B: Boolean);  { Storage for boolean operands }
      1: (C: Char);  { Storage for char operands }
      2: (S: String);  { Storage for string operands }
      3: (By: Byte);  { Storage for byte operands }
      4: (I: Integer);  { Storage for integer operands }
      5: (W: Word);  { Storage for word operands }
      6: (L: LongInt);  { Storage for longint operands }
  end;

  PProcRec = ^ProcRec;
  ProcRec = record
    Name: String[20];  { Display name }
    StartPos: LongInt;  { Range in the input stream }
    RetPos: LongInt;  { Return instruction position }
  end;

  PForRec = ^ForRec;
  ForRec = record
    IsTo: Boolean;  { Ascending loop direction }
    VarIdx: Byte;  { Loop variable slot }
    EndVal: LongInt;  { Final loop value }
    StartPos: LongInt;  { Range in the input stream }
    EndPos: LongInt;  { Range in the input stream }
  end;

  PLongInt = ^LongInt;

  PMPLFileRec = ^MPLFileRec;
  MPLFileRec = record
    Open: Boolean;  { File open status }
    F: File;  { Open file handle }
    Mode: Byte;  { Access mode }
  end;

{ Run the compiled MPL program. }
procedure ExecuteMPL(S: String);
var
  VarCount: Byte;  { Variables declared }
  ProcCount: Byte;  { Procedures defined }
  ForCount: Byte;  { Loop nesting depth }
  WhileCount: Byte;  { Loop nesting depth }
  RepeatCount: Byte;  { Loop nesting depth }
  VarList: array[1..255] of PVarRec;  { Variable slots }
  ProcList: array[1..100] of PProcRec;  { Procedure entry points }
  ForList: array[1..20] of PForRec;  { Active loop frames }
  WhileList: array[1..20] of PLongInt;  { Active loop frames }
  RepeatList: array[1..20] of PLongInt;  { Active loop frames }
  FileList: array[1..10] of PMPLFileRec;  { File slots }
  MPEFileSize: Word;  { Program length in bytes }
  Params: String[100];  { Actual arguments }
  Done: Boolean;  { Loop exit flag }
  HaveLast: Boolean;  { A byte is available for replay }
  LastByte: Byte;  { Previously read byte }
  FBaseVarPos: Byte;  { Variable table offset }
  MBaseVarPos: Byte;  { Variable table offset }
  CfgVarPos: Byte;  { Variable table offset }
  DirVarPos: Byte;  { Variable table offset }
  UserVarPos: Byte;  { Variable table offset }
  FuncStr: String;  { Function result }
  FuncNum: LongInt;  { Function result }
  FuncBool: Boolean;  { Function result }
  MPEFile: File;  { Working binary file }
  DirInfo: SearchRec;  { DOS directory search result }
  A: Word;
  CurByte: Byte;  { Current instruction byte }
  Ver: String[3];
  Unused9D6: Word;
  HeapPos: Pointer;  { Pointer to heap pos }

  function EvalFunction(Op: Byte): Byte; forward;

  { Extract a word by position. }
  function WordGet(Str: String; Num: Byte): String;
  var
    Count: Byte;  { Number of entries }
  begin
    Count := 0;
    while (Pos(' ', Str) > 0) and (Count < Num) do begin
      Delete(Str, 1, Pos(' ', Str));
      Inc(Count);
    end;
    if Count < Num then Str := '';
    if Pos(' ', Str) > 0 then Delete(Str, Pos(' ', Str), 255);
    WordGet := Str;
  end;

  { Count words in the string. }
  function WordCount(Str: String): Byte;
  var
    Count: Byte;  { Number of entries }
  begin
    Count := 0;
    while Pos(' ', Str) > 0 do begin
      Inc(Count);
      Delete(Str, Pos(' ', Str), 1);
    end;
    WordCount := Count;
  end;

  { Report an interpreter error. }
  procedure Error(Msg: Str80);
  begin
    if Done then Exit;
    WritePrompt('|CR|08(|15MPE|08) |07Error: ' + Msg + '|CR|CR|PA');
    Done := True;
  end;

  {$I-}
  { Read the next byte from the input stream. }
  function GetByte: Byte;
  var
    B: Byte;
    Pad: Word;  { Reserved storage }
  begin
    if HaveLast then begin
      GetByte := LastByte;
      HaveLast := False;
    end else begin
      BlockRead(MPEFile, B, 1);
      GetByte := B;
    end;
  end;

  { Read an encoded string. }
  function ReadString: String;
  var
    Str: String;
    I: Byte;
  begin
    BlockRead(MPEFile, Str[0], 1);
    BlockRead(MPEFile, Str[1], Ord(Str[0]));
    for I := 1 to Length(Str) do
      Str[I] := Chr(Ord(Str[I]) xor I);
    ReadString := Str;
  end;

  { Reposition the instruction stream. }
  procedure SeekPos(Pos: LongInt);
  begin
    Seek(MPEFile, Pos);
    HaveLast := False;
    Done := False;
  end;

  { Back up in the instruction stream. }
  procedure PutBack(B: Byte);
  begin
    LastByte := B;
    HaveLast := True;
  end;

  { Inspect the next instruction byte. }
  function NextByte: Byte;
  var
    B: Byte;
  begin
    if HaveLast then begin
      NextByte := LastByte;
      HaveLast := False;
    end else begin
      if FilePos(MPEFile) = MPEFileSize then
        Done := True
      else begin
        BlockRead(MPEFile, B, 1);
        NextByte := B;
      end;
    end;
  end;

  { Advance past a block of instructions. }
  procedure SkipBlock(EndOp, IncOp, StopOp1, StopOp2: Byte);
  var
    Level: Byte;  { Nesting depth }
    B: Byte;
  begin
    Level := 1;
    repeat
      if HaveLast then begin
        B := LastByte;
        HaveLast := False;
      end else
        BlockRead(MPEFile, B, 1);
      if (B = $11) or (B = $74) then
        BlockRead(MPEFile, B, 1)
      else
      if (B = $00) or (B = $10) then begin
        BlockRead(MPEFile, B, 1);
        Seek(MPEFile, FilePos(MPEFile) + B);
      end else
      if B = EndOp then
        Dec(Level)
      else
      if B = IncOp then
        Inc(Level)
      else
      if (B = StopOp1) or (B = StopOp2) then begin
        if Level = 1 then begin
          if B = StopOp2 then PutBack(B);
          Exit;
        end;
      end;
    until Level = 0;
  end;
  {$I+}

  { Register a variable. }
  procedure AddVar(VType, VID, VArr: Byte);
  begin
    Inc(VarCount);
    New(VarList[VarCount]);
    VarList[VarCount]^.VarType := VType;
    VarList[VarCount]^.ArrayIdx := VArr;
    VarList[VarCount]^.ID := VID;
    case VarList[VarCount]^.VarType of
      0: VarList[VarCount]^.B := True;
      3: VarList[VarCount]^.By := 0;
      4: VarList[VarCount]^.I := 0;
      5: VarList[VarCount]^.W := 0;
      6: VarList[VarCount]^.L := 0;
      1: VarList[VarCount]^.C := #0;
      2: VarList[VarCount]^.S := '';
    end;
  end;

  { Fetch a string variable. }
  function GetVarString(Idx: Byte): String;
  begin
    case VarList[Idx]^.VarType of
      1: GetVarString := VarList[Idx]^.C;
      2: GetVarString := VarList[Idx]^.S;
    end;
  end;

  { Fetch a numeric variable. }
  function GetVarNumber(Idx: Byte): LongInt;
  begin
    case VarList[Idx]^.VarType of
      3: GetVarNumber := VarList[Idx]^.By;
      4: GetVarNumber := VarList[Idx]^.I;
      5: GetVarNumber := VarList[Idx]^.W;
      6: GetVarNumber := VarList[Idx]^.L;
    end;
  end;

  { Resolve a variable index. }
  function GetVarIndex: Byte;
  var
    VID: Byte;  { Result of GetByte }
    ArrIdx: Byte;  { Result of GetByte }
    I: Byte;
  begin
    VID := GetByte;
    case NextByte of
      $11: ArrIdx := GetByte;
      $14: begin
             if NextByte <> $11 then ;
             ArrIdx := GetVarNumber(GetByte);
           end;
    end;
    for I := 1 to VarCount do
      if (VarList[I]^.ID = VID) and (VarList[I]^.ArrayIdx = ArrIdx) then begin
        GetVarIndex := I;
        Exit;
      end;
    Error('Array out of range');
  end;

  { Evaluate a string expression. }
  function EvalString: String;
  var
    Op: Byte;  { Operation code }
    Res: String;  { Reserved space }
  begin
    Res := '';
    repeat
      Op := NextByte;
      case Op of
        $11: Res := Res + GetVarString(GetVarIndex);
        $00: Res := Res + ReadString;
      else
        if EvalFunction(Op) = 1 then
          Res := Res + FuncStr;
      end;
      Op := NextByte;
      case Op of
        $0C: ;
        $0A: Break;
      end;
    until False;
    EvalString := Res;
  end;

  { Evaluate a character expression. }
  function EvalChar: Char;
  var
    Op: Byte;  { Operation code }
    Temp: String;
  begin
    Op := NextByte;
    case Op of
      $11: EvalChar := VarList[GetVarIndex]^.C;
      $00: begin
             Temp := ReadString;
             EvalChar := Temp[1];
           end;
    else
      if EvalFunction(Op) = 1 then
        EvalChar := FuncStr[1];
    end;
  end;

  { Evaluate a numeric expression. }
  function EvalNumber: LongInt;
  var
    Op: Byte;  { Operation code }
    MathOp: Byte;  { Arithmetic operator }
    Total: LongInt;  { Running total }
    Val: LongInt;  { Result of strS2I }
  begin
    MathOp := 0;
    Total := 0;
    repeat
      Op := NextByte;
      case Op of
        $10: Val := strS2I(ReadString);
        $11: Val := GetVarNumber(GetVarIndex);
      else
        if EvalFunction(Op) = 2 then
          Val := FuncNum;
      end;
      case MathOp of
        0: Total := Val;
        1: Inc(Total, Val);
        2: Dec(Total, Val);
        3: Total := Total * Val;
        4: Total := Total div Val;
        5: Total := Total mod Val;
      end;
      Op := NextByte;
      case Op of
        $04: MathOp := 4;
        $4E: MathOp := 5;
        $08: MathOp := 3;
        $0C: MathOp := 1;
        $0D: MathOp := 2;
        $0A: Break;
      end;
    until False;
    EvalNumber := Total;
  end;

  { Fetch a file area record. }
  function GetFBaseRecord: Boolean;
  var
    FB: FBaseRec;  { File area settings }
    Num: Integer;  { Entry number }
  begin
    GetFBaseRecord := False;
    Num := EvalNumber;
    {$I-}
    Reset(FBaseFile);
    Seek(FBaseFile, Num - 1);
    {$I+}
    if IOResult <> 0 then begin
      Close(FBaseFile);
      Exit;
    end;
    {$I-}
    Read(FBaseFile, FB);
    {$I+}
    if IOResult <> 0 then begin
      Close(FBaseFile);
      Exit;
    end;
    VarList[FBaseVarPos]^.S := FB.Name;
    VarList[FBaseVarPos + 1]^.S := FB.FileName;
    VarList[FBaseVarPos + 2]^.S := FB.DispFile;
    VarList[FBaseVarPos + 3]^.S := FB.ListACS;
    VarList[FBaseVarPos + 4]^.S := FB.SysopACS;
    VarList[FBaseVarPos + 5]^.S := FB.ULACS;
    VarList[FBaseVarPos + 6]^.S := FB.DLACS;
    VarList[FBaseVarPos + 7]^.S := FB.Path;
    VarList[FBaseVarPos + 8]^.S := FB.Password;
    VarList[FBaseVarPos + 9]^.B := FB.ShowUL;
    VarList[FBaseVarPos + 10]^.B := FB.DefScan;
    VarList[FBaseVarPos + 11]^.B := FB.IsCDROM;
    VarList[FBaseVarPos + 12]^.B := FB.IsFree;
    GetFBaseRecord := True;
  end;

  { Fetch a message area record. }
  function GetMBaseRecord: Boolean;
  var
    MB: MBaseRec;  { Message area settings }
    Num: Integer;  { Entry number }
  begin
    GetMBaseRecord := False;
    Num := EvalNumber;
    Reset(MBaseFile);
    {$I-}
    Seek(MBaseFile, Num - 1);
    {$I+}
    if IOResult <> 0 then begin
      Close(MBaseFile);
      Exit;
    end;
    {$I-}
    Read(MBaseFile, MB);
    {$I+}
    if IOResult <> 0 then begin
      Close(MBaseFile);
      Exit;
    end;
    VarList[MBaseVarPos]^.S := MB.Name;
    VarList[MBaseVarPos + 1]^.S := MB.QWKName;
    VarList[MBaseVarPos + 2]^.S := MB.FileName;
    VarList[MBaseVarPos + 3]^.S := MB.Path;
    VarList[MBaseVarPos + 4]^.By := MB.PostType;
    VarList[MBaseVarPos + 5]^.S := MB.ListACS;
    VarList[MBaseVarPos + 6]^.S := MB.ReadACS;
    VarList[MBaseVarPos + 7]^.S := MB.PostACS;
    VarList[MBaseVarPos + 8]^.S := MB.SysopACS;
    VarList[MBaseVarPos + 9]^.S := MB.Password;
    VarList[MBaseVarPos + 10]^.By := MB.ColQuote;
    VarList[MBaseVarPos + 11]^.By := MB.ColText;
    VarList[MBaseVarPos + 12]^.By := MB.ColTear;
    VarList[MBaseVarPos + 13]^.By := MB.ColOrigin;
    VarList[MBaseVarPos + 14]^.By := MB.NetType;
    VarList[MBaseVarPos + 15]^.By := MB.NetAddr;
    VarList[MBaseVarPos + 16]^.S := MB.Origin;
    VarList[MBaseVarPos + 17]^.B := MB.UseReal;
    VarList[MBaseVarPos + 18]^.B := MB.DefNScan;
    VarList[MBaseVarPos + 19]^.B := MB.DefQScan;
    VarList[MBaseVarPos + 20]^.S := MB.Header;
    VarList[MBaseVarPos + 21]^.I := MB.Index;
    GetMBaseRecord := True;
  end;

  { Fetch a caller record. }
  function GetUserRecord(ThisUser: Boolean): Boolean;
  var
    Dummy1120: Byte;
    Num: Integer;  { Entry number }
  begin
    GetUserRecord := False;
    if ThisUser then
      TempUser := CurrentUser
    else begin
      Num := EvalNumber;
      Reset(UserFile);
      {$I-}
      Seek(UserFile, Num - 1);
      if IOResult = 0 then begin
        Read(UserFile, TempUser);
        ThisUser := IOResult = 0;
      end;
      {$I+}
      Close(UserFile);
    end;
    if not ThisUser then Exit;
    VarList[UserVarPos]^.S := TempUser.RealName;
    VarList[UserVarPos + 1]^.S := TempUser.Handle;
    VarList[UserVarPos + 2]^.S := TempUser.Password;
    VarList[UserVarPos + 3]^.S := TempUser.Address;
    VarList[UserVarPos + 4]^.S := TempUser.City;
    VarList[UserVarPos + 5]^.S := TempUser.ZipCode;
    VarList[UserVarPos + 6]^.S := TempUser.HomePhone;
    VarList[UserVarPos + 7]^.S := TempUser.DataPhone;
    VarList[UserVarPos + 8]^.L := TempUser.Birthday;
    VarList[UserVarPos + 9]^.C := TempUser.Gender;
    VarList[UserVarPos + 10]^.By := TempUser.Security;
    VarList[UserVarPos + 11]^.S := TempUser.StartMenu;
    VarList[UserVarPos + 12]^.L := TempUser.FirstOn;
    VarList[UserVarPos + 13]^.L := TempUser.LastOn;
    VarList[UserVarPos + 14]^.L := TempUser.Calls;
    VarList[UserVarPos + 15]^.I := TempUser.CallsToday;
    VarList[UserVarPos + 16]^.I := TempUser.DLs;
    VarList[UserVarPos + 17]^.I := TempUser.DLsToday;
    VarList[UserVarPos + 18]^.B := ufDeleted in TempUser.Status;
    GetUserRecord := True;
  end;

  { Evaluate a function call. }
  function EvalFunction(Op: Byte): Byte;
  var
    Pad: array[1..$20E] of Byte;  { Reserved storage }
  begin
    case Op of
      $12: begin
             FuncBool := CheckACS(EvalString);
             EvalFunction := 3;
           end;
      $15: begin
             FuncStr := Chr(EvalNumber);
             EvalFunction := 1;
           end;
      $17: begin
             FuncStr := Copy(EvalString, EvalNumber, EvalNumber);
             EvalFunction := 1;
           end;
      $18: begin
             FuncStr := DateDos2Str(EvalNumber, EvalNumber);
             EvalFunction := 1;
           end;
      $19: begin
             FuncNum := CurDateDos;
             EvalFunction := 2;
           end;
      $1D: begin
             FuncNum := DosError;
             EvalFunction := 2;
           end;
      $25: begin
             FuncBool := FileCopy(EvalString, EvalString);
             EvalFunction := 3;
           end;
      $23: begin
             FuncBool := EOF(FileList[EvalNumber]^.F);
             EvalFunction := 3;
           end;
      $27: begin
             FuncBool := FileExist(EvalString);
             EvalFunction := 3;
           end;
      $29: begin
             FuncNum := FilePos(FileList[EvalNumber]^.F);
             EvalFunction := 2;
           end;
      $2A: begin
             FuncNum := FileSize(FileList[EvalNumber]^.F);
             EvalFunction := 2;
           end;
      $38: begin
             FuncBool := GetFBaseRecord;
             EvalFunction := 3;
           end;
      $39: begin
             FuncBool := GetMBaseRecord;
             EvalFunction := 3;
           end;
      $3A: begin
             FuncStr := GetPrompt(EvalNumber);
             EvalFunction := 1;
           end;
      $3C: begin
             FuncBool := GetUserRecord(False);
             EvalFunction := 3;
           end;
      $3E: begin
             FuncNum := Graphics;
             EvalFunction := 2;
           end;
      $42: begin
             FuncStr := ReadInput(EvalNumber, EvalNumber, EvalNumber, EvalString);
             EvalFunction := 1;
           end;
      $43: begin
             FuncBool := ReadYesNo(EvalString, False);
             EvalFunction := 3;
           end;
      $44: begin
             FuncBool := ReadYesNo(EvalString, True);
             EvalFunction := 3;
           end;
      $46: begin
             FuncStr := strI2S(EvalNumber);
             EvalFunction := 1;
           end;
      $47: begin
             FuncBool := IsArrow;
             EvalFunction := 3;
           end;
      $48: begin
             FuncBool := MenuListing;
             EvalFunction := 3;
           end;
      $49: begin
             FuncBool := KeyPressed;
             if not LocalMode then
               FuncBool := FuncBool or Com^.CharReady;
             EvalFunction := 3;
           end;
      $4A: begin
             FuncNum := Length(EvalString);
             EvalFunction := 2;
           end;
      $4B: begin
             FuncBool := LocalMode;
             EvalFunction := 3;
           end;
      $4C: begin
             FuncStr := strLower(EvalString);
             EvalFunction := 1;
           end;
      $50: begin
             FuncNum := NodeNumber;
             EvalFunction := 2;
           end;
      $53: begin
             FuncNum := Ord(EvalChar);
             EvalFunction := 2;
           end;
      $54: begin
             FuncStr := strPadC(EvalString, EvalNumber, EvalChar);
             EvalFunction := 1;
           end;
      $55: begin
             FuncStr := strPadL(EvalString, EvalNumber, EvalChar);
             EvalFunction := 1;
           end;
      $56: begin
             FuncStr := strPadR(EvalString, EvalNumber, EvalChar);
             EvalFunction := 1;
           end;
      $57: begin
             FuncNum := WordCount(Params);
             EvalFunction := 2;
           end;
      $58: begin
             FuncStr := WordGet(Params, EvalNumber);
             EvalFunction := 1;
           end;
      $5A: begin
             FuncNum := Pos(EvalString, EvalString);
             EvalFunction := 2;
           end;
      $60: begin
             FuncNum := Random(EvalNumber);
             EvalFunction := 2;
           end;
      $61: begin
             FuncStr := BBSReadKey;
             EvalFunction := 1;
           end;
      $68: begin
             FuncStr := strStripMCI(EvalString);
             EvalFunction := 1;
           end;
      $67: begin
             FuncNum := strS2I(EvalString);
             EvalFunction := 2;
           end;
      $69: begin
             FuncStr := strRep(EvalChar, EvalNumber);
             EvalFunction := 1;
           end;
      $6C: begin
             FuncNum := TimerSeconds;
             EvalFunction := 2;
           end;
      $6D: begin
             FuncStr := TimeDos2Str(EvalNumber, EvalNumber = 1);
             EvalFunction := 1;
           end;
      $71: begin
             FuncStr := strUpper(EvalString);
             EvalFunction := 1;
           end;
      $76: begin
             FuncNum := WhereX;
             EvalFunction := 2;
           end;
      $77: begin
             FuncNum := WhereY;
             EvalFunction := 2;
           end;
    else
      EvalFunction := 0;
    end;
  end;

  { Store the result of an assignment. }
  procedure AssignVar;
  var
    TempStr: String;
    VarIdx: Byte;  { Loop variable slot }
    SrcIdx: Byte;  { Result of GetVarIndex }
    Op: Byte;  { Operation code }
    MathOp: Byte;  { Arithmetic operator }
    ValStr: String;  { Result of TempStr }
    ValNum: LongInt;  { Result of strS2I }
    ValBool: Boolean;  { Boolean operand }
  begin
    VarIdx := GetByte;
    VarIdx := GetVarIndex;
    case VarList[VarIdx]^.VarType of
      0: ValBool := VarList[VarIdx]^.B;
      1: ValStr := VarList[VarIdx]^.C;
      2: ValStr := VarList[VarIdx]^.S;
      3: ValNum := VarList[VarIdx]^.By;
      4: ValNum := VarList[VarIdx]^.I;
      5: ValNum := VarList[VarIdx]^.W;
      6: ValNum := VarList[VarIdx]^.L;
    end;
    MathOp := 0;
    repeat
      Op := NextByte;
      case Op of
        $00: begin
               TempStr := ReadString;
               case MathOp of
                 0: ValStr := TempStr;
                 1: ValStr := ValStr + TempStr;
               end;
             end;
        $32, $6F: ValBool := Op = $6F;
        $10: begin
               TempStr := ReadString;
               case MathOp of
                 0: ValNum := strS2I(TempStr);
                 1: ValNum := ValNum + strS2I(TempStr);
                 2: ValNum := ValNum - strS2I(TempStr);
                 3: ValNum := ValNum * strS2I(TempStr);
                 4: ValNum := ValNum div strS2I(TempStr);
                 5: ValNum := ValNum mod strS2I(TempStr);
               end;
             end;
        $11: begin
               SrcIdx := GetVarIndex;
               case VarList[VarIdx]^.VarType of
                 0: ValBool := VarList[SrcIdx]^.B;
                 1: ValStr := VarList[SrcIdx]^.C;
                 2: case MathOp of
                      0: ValStr := VarList[SrcIdx]^.S;
                      1: ValStr := ValStr + VarList[SrcIdx]^.S;
                    end;
                 3, 4, 5, 6:
                    case MathOp of
                      0: ValNum := GetVarNumber(SrcIdx);
                      1: ValNum := ValNum + GetVarNumber(SrcIdx);
                      2: ValNum := ValNum - GetVarNumber(SrcIdx);
                      3: ValNum := ValNum * GetVarNumber(SrcIdx);
                      4: ValNum := ValNum div GetVarNumber(SrcIdx);
                      5: ValNum := ValNum mod GetVarNumber(SrcIdx);
                    end;
               end;
             end;
      else
        case EvalFunction(Op) of
          1: case MathOp of
               0: ValStr := FuncStr;
               1: ValStr := ValStr + FuncStr;
             end;
          2: case MathOp of
               0: ValNum := FuncNum;
               1: ValNum := ValNum + FuncNum;
               2: ValNum := ValNum - FuncNum;
               3: ValNum := ValNum * FuncNum;
               4: ValNum := ValNum div FuncNum;
               5: ValNum := ValNum mod FuncNum;
             end;
          3: ValBool := FuncBool;
        end;
      end;
      Op := NextByte;
      case Op of
        $04: MathOp := 4;
        $4E: MathOp := 5;
        $08: MathOp := 3;
        $0C: MathOp := 1;
        $0D: MathOp := 2;
      else
        PutBack(Op);
        Break;
      end;
    until False;
    case VarList[VarIdx]^.VarType of
      0: VarList[VarIdx]^.B := ValBool;
      1: VarList[VarIdx]^.C := ValStr[1];
      2: VarList[VarIdx]^.S := ValStr;
      3: VarList[VarIdx]^.By := ValNum;
      4: VarList[VarIdx]^.I := ValNum;
      5: VarList[VarIdx]^.W := ValNum;
      6: VarList[VarIdx]^.L := ValNum;
    end;
  end;

  { Execute an output statement. }
  procedure DoWrite(DoLn: Boolean);
  var
    Idx: Byte;  { Current entry number }
    Op: Byte;  { Operation code }
  begin
    repeat
      Op := NextByte;
      case Op of
        $0A: Break;
        $00: begin
               FuncStr := ReadString;
               WritePrompt(FuncStr);
             end;
        $11: begin
               Idx := GetVarIndex;
               case VarList[Idx]^.VarType of
                 0: WritePrompt(strI2S(ShortInt(VarList[Idx]^.B)));
                 1: WritePrompt(VarList[Idx]^.C);
                 2: WritePrompt(VarList[Idx]^.S);
                 3: WritePrompt(strI2S(VarList[Idx]^.By));
                 4: WritePrompt(strI2S(VarList[Idx]^.I));
                 5: WritePrompt(strI2S(VarList[Idx]^.W));
                 6: WritePrompt(strI2S(VarList[Idx]^.L));
               end;
             end;
      else
        case EvalFunction(Op) of
          1: WritePrompt(FuncStr);
          2: WritePrompt(strI2S(FuncNum));
          3: WritePrompt(strI2S(ShortInt(FuncBool)));
        end;
      end;
    until False;
    if DoLn then WriteLine('');
  end;

  { Record a procedure definition. }
  procedure DefineProc;
  var
    B: Byte;
  begin
    Inc(ProcCount);
    New(ProcList[ProcCount]);
    ProcList[ProcCount]^.RetPos := 0;
    ProcList[ProcCount]^.StartPos := FilePos(MPEFile);
    SkipBlock($59, $0F, $0F, $0F);
    B := GetByte;
    B := GetByte;
  end;

  { Execute a counted loop. }
  procedure DoFor;
  var
    IsTo: Boolean;  { Ascending loop direction }
    VarIdx: Byte;  { Loop variable slot }
    StartVal: LongInt;  { Result of EvalNumber }
    EndVal: LongInt;  { Final loop value }
  begin
    VarIdx := GetByte;
    VarIdx := GetVarIndex;
    StartVal := EvalNumber;
    case VarList[VarIdx]^.VarType of
      3: VarList[VarIdx]^.By := StartVal;
      4: VarList[VarIdx]^.I := StartVal;
      5: VarList[VarIdx]^.W := StartVal;
      6: VarList[VarIdx]^.L := StartVal;
    end;
    IsTo := NextByte = $6E;
    EndVal := EvalNumber;
    Inc(ForCount);
    New(ForList[ForCount]);
    ForList[ForCount]^.VarIdx := VarIdx;
    ForList[ForCount]^.EndVal := EndVal;
    ForList[ForCount]^.StartPos := FilePos(MPEFile);
    ForList[ForCount]^.IsTo := IsTo;
    SkipBlock($21, $0F, $0F, $0F);
    ForList[ForCount]^.EndPos := FilePos(MPEFile);
    SeekPos(ForList[ForCount]^.StartPos);
  end;

  { Evaluate a condition. }
  function EvalBoolean: Boolean;
  var
    IsNot: Boolean;  { Negate the test }
    CurRes: Boolean;  { Intermediate expression result }
    PrevRes: Boolean;  { Intermediate expression result }
    SingleBool: Boolean;  { Single Boolean operand }
    Op: Byte;  { Operation code }
    Idx: Byte;  { Current entry number }
    Num1: LongInt;  { Result of strS2I }
    Num2: LongInt;  { Second numeric operand }
    Bool1: Boolean;  { Boolean operands }
    Bool2: Boolean;  { Boolean operands }
    Str1: String;
    Str2: String;
    CurType: Byte;  { Operand type }
    LogicOp: Byte;  { Logical operator }
    CmpOp: Byte;  { Comparison operator }
    MathOp: Byte;  { Arithmetic operator }
  begin
    CurRes := False;
    LogicOp := 0;
    repeat
      SingleBool := False;
      IsNot := False;
      Op := NextByte;
      if Op = $51 then begin
        IsNot := True;
        Op := NextByte;
      end;
      MathOp := 0;
      repeat
        case Op of
          $00: begin
                 case MathOp of
                   0: Str1 := ReadString;
                   1: Str1 := Str1 + ReadString;
                 end;
                 CurType := 2;
               end;
          $10: begin
                 case MathOp of
                   0: Num1 := strS2I(ReadString);
                   1: Num1 := Num1 + strS2I(ReadString);
                   2: Num1 := Num1 - strS2I(ReadString);
                   3: Num1 := Num1 * strS2I(ReadString);
                   4: Num1 := Num1 div strS2I(ReadString);
                 end;
                 CurType := 6;
               end;
          $32, $6F: begin
                 Bool1 := Op = $6F;
                 CurType := 0;
               end;
          $11: begin
                 Idx := GetVarIndex;
                 CurType := VarList[Idx]^.VarType;
                 case CurType of
                   0: Bool1 := VarList[Idx]^.B;
                   1: Str1 := VarList[Idx]^.C;
                   2: case MathOp of
                        0: Str1 := VarList[Idx]^.S;
                        1: Str1 := Str1 + VarList[Idx]^.S;
                      end;
                   3..6:
                      case MathOp of
                        0: Num1 := GetVarNumber(Idx);
                        1: Num1 := Num1 + GetVarNumber(Idx);
                        2: Num1 := Num1 - GetVarNumber(Idx);
                        3: Num1 := Num1 * GetVarNumber(Idx);
                        4: Num1 := Num1 div GetVarNumber(Idx);
                      end;
                 end;
               end;
        else
          case EvalFunction(Op) of
            1: begin
                 case MathOp of
                   0: Str1 := FuncStr;
                   1: Str1 := Str1 + FuncStr;
                 end;
                 CurType := 2;
               end;
            2: begin
                 case MathOp of
                   0: Num1 := FuncNum;
                   1: Num1 := Num1 + FuncNum;
                   2: Num1 := Num1 - FuncNum;
                   3: Num1 := Num1 * FuncNum;
                   4: Num1 := Num1 div FuncNum;
                 end;
                 CurType := 6;
               end;
            3: begin
                 Bool1 := FuncBool;
                 CurType := 0;
               end;
          end;
        end;
        Op := NextByte;
        case Op of
          $0C: MathOp := 1;
          $0D: MathOp := 2;
          $08: MathOp := 3;
          $04: MathOp := 4;
        else
          PutBack(Op);
          Break;
        end;
        Op := NextByte;
      until False;

      Op := NextByte;
      case Op of
        $05: CmpOp := 0;
        $06: begin
               Op := NextByte;
               if Op = $05 then
                 CmpOp := 4
               else begin
                 CmpOp := 1;
                 PutBack(Op);
               end;
             end;
        $07: begin
               Op := NextByte;
               if Op = $06 then
                 CmpOp := 3
               else
               if Op = $05 then
                 CmpOp := 5
               else begin
                 CmpOp := 2;
                 PutBack(Op);
               end;
             end;
      else
        if CurType = 0 then begin
          SingleBool := True;
          CmpOp := 0;
          Bool2 := True;
          PutBack(Op);
        end;
      end;

      MathOp := 0;
      if not SingleBool then
        repeat
          Op := NextByte;
          case Op of
            $32, $6F: Bool2 := Op = $6F;
            $00: case MathOp of
                   0: Str2 := ReadString;
                   1: Str2 := Str2 + ReadString;
                 end;
            $10: case MathOp of
                   0: Num2 := strS2I(ReadString);
                   1: Num2 := Num2 + strS2I(ReadString);
                   2: Num2 := Num2 - strS2I(ReadString);
                   3: Num2 := Num2 * strS2I(ReadString);
                   4: Num2 := Num2 div strS2I(ReadString);
                 end;
            $11: begin
                   Idx := GetVarIndex;
                   case VarList[Idx]^.VarType of
                     0: Bool2 := VarList[Idx]^.B;
                     1: Str2 := VarList[Idx]^.C;
                     2: case MathOp of
                          0: Str2 := VarList[Idx]^.S;
                          1: Str2 := Str2 + VarList[Idx]^.S;
                        end;
                     3..6:
                        case MathOp of
                          0: Num2 := GetVarNumber(Idx);
                          1: Num2 := Num2 + GetVarNumber(Idx);
                          2: Num2 := Num2 - GetVarNumber(Idx);
                          3: Num2 := Num2 * GetVarNumber(Idx);
                          4: Num2 := Num2 div GetVarNumber(Idx);
                        end;
                   end;
                 end;
          else
            case EvalFunction(Op) of
              1: case MathOp of
                   0: Str2 := FuncStr;
                   1: Str2 := Str2 + FuncStr;
                 end;
              2: case MathOp of
                   0: Num2 := FuncNum;
                   1: Num2 := Num2 + FuncNum;
                   2: Num2 := Num2 - FuncNum;
                   3: Num2 := Num2 * FuncNum;
                   4: Num2 := Num2 div FuncNum;
                 end;
              3: Bool2 := FuncBool;
            end;
          end;
          Op := NextByte;
          case Op of
            $0C: MathOp := 1;
            $0D: MathOp := 2;
            $08: MathOp := 3;
            $04: MathOp := 4;
          else
            PutBack(Op);
            Break;
          end;
        until False;

      case CurType of
        0: case CmpOp of
             0: CurRes := Bool1 = Bool2;
             3: CurRes := Bool1 <> Bool2;
           end;
        1: case CmpOp of
             0: CurRes := Str1 = Str2;
             1: CurRes := Str1 > Str2;
             2: CurRes := Str1 < Str2;
             3: CurRes := Str1 <> Str2;
             4: CurRes := Str1 >= Str2;
             5: CurRes := Str1 <= Str2;
           end;
        2: case CmpOp of
             0: CurRes := Str1 = Str2;
             3: CurRes := Str1 <> Str2;
           end;
        3, 4, 5, 6:
           case CmpOp of
             0: CurRes := Num1 = Num2;
             1: CurRes := Num1 > Num2;
             2: CurRes := Num1 < Num2;
             3: CurRes := Num1 <> Num2;
             4: CurRes := Num1 >= Num2;
             5: CurRes := Num1 <= Num2;
           end;
      end;

      if IsNot then CurRes := not CurRes;
      case LogicOp of
        1: CurRes := PrevRes and CurRes;
        2: CurRes := PrevRes or CurRes;
      end;
      PrevRes := CurRes;
      Op := NextByte;
      case Op of
        $13: LogicOp := 1;
        $52: LogicOp := 2;
      else
        PutBack(Op);
        Break;
      end;
    until False;
    EvalBoolean := CurRes;
  end;

  { Execute a conditional loop. }
  procedure DoWhile(IsNew: Boolean);
  var
    StartPos: LongInt;  { Range in the input stream }
    Dummy3613: LongInt;
  begin
    StartPos := FilePos(MPEFile);
    if EvalBoolean then begin
      if IsNew then begin
        Inc(WhileCount);
        New(WhileList[WhileCount]);
        WhileList[WhileCount]^ := StartPos;
      end;
    end else begin
      if not IsNew then begin
        Dispose(WhileList[WhileCount]);
        Dec(WhileCount);
      end;
      SkipBlock($75, $78, $0F, $0F);
    end;
  end;

  { Write a typed record. }
  procedure DoFileWriteRec;
  var
    FNum: Byte;  { Result of EvalNumber }
    Idx: Byte;  { Current entry number }
    Len: Byte;  { Data length }
  begin
    FNum := EvalNumber;
    Idx := GetByte;
    Idx := GetVarIndex;
    {$I-}
    case VarList[Idx]^.VarType of
      0: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.B, 1);
      1: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.C, 1);
      2: begin
           Len := EvalNumber;
           if Length(VarList[Idx]^.S) > Len then
             VarList[Idx]^.S[0] := Chr(Len);
           BlockWrite(FileList[FNum]^.F, VarList[Idx]^.S[0], 1);
           BlockWrite(FileList[FNum]^.F, VarList[Idx]^.S[1], Len);
         end;
      3: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.By, 1);
      4: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.I, 2);
      5: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.W, 2);
      6: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.L, 4);
    end;
    {$I+}
    if IOResult <> 0 then Error('Unable to write to file');
  end;

  { Write a raw data block. }
  procedure DoFileWriteRaw;
  var
    FNum: Byte;  { Result of EvalNumber }
    Idx: Byte;  { Current entry number }
    Len: Byte;  { Data length }
  begin
    FNum := EvalNumber;
    Idx := GetByte;
    Idx := GetVarIndex;
    Len := EvalNumber;
    {$I-}
    case VarList[Idx]^.VarType of
      0: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.B, Len);
      1: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.C, Len);
      2: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.S, Len);
      3: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.By, Len);
      4: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.I, Len);
      5: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.W, Len);
      6: BlockWrite(FileList[FNum]^.F, VarList[Idx]^.L, Len);
    end;
    {$I+}
    if IOResult <> 0 then Error('Unable to write to file');
  end;

  { Read a typed record. }
  procedure DoFileReadRec;
  var
    FNum: Byte;  { Result of EvalNumber }
    Idx: Byte;  { Current entry number }
    Len: Byte;  { Data length }
  begin
    FNum := EvalNumber;
    Idx := GetByte;
    Idx := GetVarIndex;
    {$I-}
    case VarList[Idx]^.VarType of
      0: BlockRead(FileList[FNum]^.F, VarList[Idx]^.B, 1);
      1: BlockRead(FileList[FNum]^.F, VarList[Idx]^.C, 1);
      2: begin
           Len := EvalNumber;
           BlockRead(FileList[FNum]^.F, VarList[Idx]^.S[0], 1);
           BlockRead(FileList[FNum]^.F, VarList[Idx]^.S[1], Ord(VarList[Idx]^.S[0]));
           Seek(FileList[FNum]^.F, FilePos(FileList[FNum]^.F) + (Len - Ord(VarList[Idx]^.S[0])));
         end;
      3: BlockRead(FileList[FNum]^.F, VarList[Idx]^.By, 1);
      4: BlockRead(FileList[FNum]^.F, VarList[Idx]^.I, 2);
      5: BlockRead(FileList[FNum]^.F, VarList[Idx]^.W, 2);
      6: BlockRead(FileList[FNum]^.F, VarList[Idx]^.L, 4);
    end;
    {$I+}
    if IOResult <> 0 then Error('Unable to read file');
  end;

  { Read a raw data block. }
  procedure DoFileReadRaw;
  var
    FNum: Byte;  { Result of EvalNumber }
    Idx: Byte;  { Current entry number }
    Len: Byte;  { Data length }
  begin
    FNum := EvalNumber;
    Idx := GetByte;
    Idx := GetVarIndex;
    Len := EvalNumber;
    {$I-}
    case VarList[Idx]^.VarType of
      0: BlockRead(FileList[FNum]^.F, VarList[Idx]^.B, Len);
      1: BlockRead(FileList[FNum]^.F, VarList[Idx]^.C, Len);
      2: begin
           BlockRead(FileList[FNum]^.F, VarList[Idx]^.S[1], Len);
           VarList[Idx]^.S[0] := Chr(Len);
         end;
      3: BlockRead(FileList[FNum]^.F, VarList[Idx]^.By, Len);
      4: BlockRead(FileList[FNum]^.F, VarList[Idx]^.I, Len);
      5: BlockRead(FileList[FNum]^.F, VarList[Idx]^.W, Len);
      6: BlockRead(FileList[FNum]^.F, VarList[Idx]^.L, Len);
    end;
    {$I+}
    if IOResult <> 0 then Error('Unable to read file');
  end;

  { Write a line to a file. }
  procedure DoFileWriteLn;
  var
    FNum: Byte;  { Result of EvalNumber }
    Str: String;
    Op: Byte;  { Operation code }
  begin
    FNum := EvalNumber;
    repeat
      Str := EvalString;
      {$I-}
      BlockWrite(FileList[FNum]^.F, Str[1], Length(Str));
      {$I+}
      if IOResult <> 0 then Error('Unable to write to file');
      Op := NextByte;
      if Op = $0A then
        Break
      else
        PutBack(Op);
    until False;
    Str := #13#10;
    BlockWrite(FileList[FNum]^.F, Str[1], 2);
  end;

  { Read a line from a file. }
  procedure DoFileReadLn;
  var
    Idx: Byte;  { Current entry number }
    FNum: Byte;  { Result of EvalNumber }
    Ch: Char;  { Input character }
    Str: String;
    NumRead: Word;  { Bytes or records read }
  begin
    FNum := EvalNumber;
    Idx := GetByte;
    Idx := GetVarIndex;
    Str := '';
    repeat
      BlockRead(FileList[FNum]^.F, Ch, 1, NumRead);
      if NumRead <> 1 then Break;
      if (Ch = #13) or (Ch = #10) then begin
        BlockRead(FileList[FNum]^.F, Ch, 1);
        Break;
      end;
      Str := Str + Ch;
    until False;
    case VarList[Idx]^.VarType of
      0: VarList[Idx]^.B := Boolean(strS2I(Str));
      1: VarList[Idx]^.S[1] := Str[1];
      2: VarList[Idx]^.S := Str;
      3: VarList[Idx]^.By := strS2I(Str);
      4: VarList[Idx]^.I := strS2I(Str);
      5: VarList[Idx]^.W := strS2I(Str);
      6: VarList[Idx]^.L := strS2I(Str);
    end;
  end;

  { Open a script file handle. }
  procedure DoFileOpen;
  var
    FName: String;  { File name }
    FNum: Byte;  { Result of EvalNumber }
    OpenMode: Byte;  { Result of GetByte }
    ShareMode: Byte;  { Result of GetByte }
  begin
    FNum := EvalNumber;
    ShareMode := GetByte;
    ShareMode := GetByte;
    OpenMode := GetByte;
    OpenMode := GetByte;
    FName := EvalString;
    New(FileList[FNum]);
    Assign(FileList[FNum]^.F, FName);
    case OpenMode of
      0: begin
           {$I-} Reset(FileList[FNum]^.F, 1); {$I+}
           if IOResult <> 0 then Error('Unable to open file');
         end;
      1: begin
           {$I-} Rewrite(FileList[FNum]^.F, 1); {$I+}
           if IOResult <> 0 then Error('Unable to open file');
         end;
      2: begin
           {$I-} Reset(FileList[FNum]^.F, 1); {$I+}
           if IOResult <> 0 then Error('Unable to open file');
           Seek(FileList[FNum]^.F, FileSize(FileList[FNum]^.F));
         end;
    end;
    FileList[FNum]^.Open := True;
    FileList[FNum]^.Mode := ShareMode;
  end;

  { Store a file area record. }
  procedure PutFBaseRecord;
  var
    Num: Integer;  { Entry number }
    FB: FBaseRec;  { File area settings }
  begin
    FB.Name := VarList[FBaseVarPos]^.S;
    FB.FileName := VarList[FBaseVarPos + 1]^.S;
    FB.DispFile := VarList[FBaseVarPos + 2]^.S;
    FB.ListACS := VarList[FBaseVarPos + 3]^.S;
    FB.SysopACS := VarList[FBaseVarPos + 4]^.S;
    FB.ULACS := VarList[FBaseVarPos + 5]^.S;
    FB.DLACS := VarList[FBaseVarPos + 6]^.S;
    FB.Path := VarList[FBaseVarPos + 7]^.S;
    FB.Password := VarList[FBaseVarPos + 8]^.S;
    FB.ShowUL := VarList[FBaseVarPos + 9]^.B;
    FB.DefScan := VarList[FBaseVarPos + 10]^.B;
    FB.IsCDROM := VarList[FBaseVarPos + 11]^.B;
    FB.IsFree := VarList[FBaseVarPos + 12]^.B;
    Num := EvalNumber;
    Reset(FBaseFile);
    {$I-}
    Seek(FBaseFile, Num - 1);
    {$I+}
    if IOResult = 0 then
      Write(FBaseFile, FB);
    Close(FBaseFile);
  end;

  { Store a message area record. }
  procedure PutMBaseRecord;
  var
    Num: Integer;  { Entry number }
    MB: MBaseRec;  { Message area settings }
  begin
    MB.Name := VarList[MBaseVarPos]^.S;
    MB.QWKName := VarList[MBaseVarPos + 1]^.S;
    MB.FileName := VarList[MBaseVarPos + 2]^.S;
    MB.Path := VarList[MBaseVarPos + 3]^.S;
    MB.PostType := VarList[MBaseVarPos + 4]^.By;
    MB.ListACS := VarList[MBaseVarPos + 5]^.S;
    MB.ReadACS := VarList[MBaseVarPos + 6]^.S;
    MB.PostACS := VarList[MBaseVarPos + 7]^.S;
    MB.SysopACS := VarList[MBaseVarPos + 8]^.S;
    MB.Password := VarList[MBaseVarPos + 9]^.S;
    MB.ColQuote := VarList[MBaseVarPos + 10]^.By;
    MB.ColText := VarList[MBaseVarPos + 11]^.By;
    MB.ColTear := VarList[MBaseVarPos + 12]^.By;
    MB.ColOrigin := VarList[MBaseVarPos + 13]^.By;
    MB.NetType := VarList[MBaseVarPos + 14]^.By;
    MB.NetAddr := VarList[MBaseVarPos + 15]^.By;
    MB.Origin := VarList[MBaseVarPos + 16]^.S;
    MB.UseReal := VarList[MBaseVarPos + 17]^.B;
    MB.DefNScan := VarList[MBaseVarPos + 18]^.B;
    MB.DefQScan := VarList[MBaseVarPos + 19]^.B;
    MB.Header := VarList[MBaseVarPos + 20]^.S;
    MB.Index := VarList[MBaseVarPos + 21]^.I;
    Num := EvalNumber;
    Reset(MBaseFile);
    {$I-}
    Seek(MBaseFile, Num - 1);
    {$I+}
    if IOResult = 0 then
      Write(MBaseFile, MB);
    Close(MBaseFile);
  end;

  { Store a caller record. }
  procedure PutUserRecord(ThisUser: Boolean);
  var
    Num: Integer;  { Entry number }
  begin
    if ThisUser then
      TempUser := CurrentUser
    else begin
      Num := EvalNumber;
      Reset(UserFile);
      {$I-}
      Seek(UserFile, Num - 1);
      {$I+}
      if IOResult = 0 then begin
        Read(UserFile, TempUser);
        Close(UserFile);
      end else begin
        Close(UserFile);
        Exit;
      end;
    end;
    TempUser.RealName := VarList[UserVarPos]^.S;
    TempUser.Handle := VarList[UserVarPos + 1]^.S;
    TempUser.Password := VarList[UserVarPos + 2]^.S;
    TempUser.Address := VarList[UserVarPos + 3]^.S;
    TempUser.City := VarList[UserVarPos + 4]^.S;
    TempUser.ZipCode := VarList[UserVarPos + 5]^.S;
    TempUser.HomePhone := VarList[UserVarPos + 6]^.S;
    TempUser.DataPhone := VarList[UserVarPos + 7]^.S;
    TempUser.Birthday := VarList[UserVarPos + 8]^.L;
    TempUser.Gender := VarList[UserVarPos + 9]^.C;
    TempUser.Security := VarList[UserVarPos + 10]^.By;
    TempUser.StartMenu := VarList[UserVarPos + 11]^.S;
    TempUser.FirstOn := VarList[UserVarPos + 12]^.L;
    TempUser.LastOn := VarList[UserVarPos + 13]^.L;
    TempUser.Calls := VarList[UserVarPos + 14]^.L;
    TempUser.CallsToday := VarList[UserVarPos + 15]^.I;
    TempUser.DLs := VarList[UserVarPos + 16]^.I;
    TempUser.DLsToday := VarList[UserVarPos + 17]^.I;
    if VarList[UserVarPos + 18]^.B then
      TempUser.Status := TempUser.Status + [ufDeleted]
    else
      TempUser.Status := TempUser.Status - [ufDeleted];
    if ThisUser then
      CurrentUser := TempUser
    else begin
      Reset(UserFile);
      Seek(UserFile, Num - 1);
      Write(UserFile, TempUser);
      Close(UserFile);
    end;
  end;

  { Process a variable declaration. }
  procedure DefineVar;
  var
    VType: Byte;  { Result of GetByte }
    VID: Byte;  { Result of GetByte }
    StartIdx: Byte;  { Result of GetByte }
    EndIdx: Byte;  { Result of GetByte }
    I: Byte;
    Op: Byte;  { Operation code }
  begin
    VType := GetByte;
    VID := GetByte;
    VID := GetByte;
    StartIdx := 0;
    EndIdx := 0;
    Op := NextByte;
    if Op = $14 then begin
      StartIdx := GetByte;
      StartIdx := GetByte;
      EndIdx := GetByte;
      EndIdx := GetByte;
    end else
      PutBack(Op);
    for I := StartIdx to EndIdx do
      AddVar(VType, VID, I);
  end;

  { Dispatch the next MPL instruction. }
  procedure ExecuteOp(Op: Byte);
  var
    Dummy50E1: array[1..8] of Byte;
    Num: LongInt;  { Entry number }
    TempStr: String;
  begin
    case Op of
      $0E: begin
             Num := GetByte;
             Num := GetByte;
             ProcList[Num]^.RetPos := FilePos(MPEFile);
             SeekPos(ProcList[Num]^.StartPos);
           end;
      $16: ClearScreen;
      $01: AssignVar;
      $1A: WaitMS(EvalNumber);
      $1B: begin
             Num := GetByte;
             Num := GetVarIndex;
             Delete(VarList[Num]^.S, EvalNumber, EvalNumber);
           end;
      $1C: ShowScreen(EvalString);
      $1F, $20: SkipBlock($22, $41, $0F, $0F);
      $22: ;
      $24: begin
             Num := EvalNumber;
             FileList[Num]^.Open := False;
             Close(FileList[Num]^.F);
             Dispose(FileList[Num]);
           end;
      $26: begin
             DosError := 0;
             if not FileErase(EvalString) then DosError := 2;
           end;
      $28: DoFileOpen;
      $2B: DoFileReadRaw;
      $2C: DoFileReadLn;
      $2D: DoFileReadRec;
      $2E: Seek(FileList[EvalNumber]^.F, EvalNumber);
      $2F: DoFileWriteRaw;
      $30: DoFileWriteLn;
      $31: DoFileWriteRec;
      $21: begin
             Num := GetVarNumber(ForList[ForCount]^.VarIdx);
             if ForList[ForCount]^.EndVal = Num then begin
               Dispose(ForList[ForCount]);
               Dec(ForCount);
             end else begin
               with VarList[ForList[ForCount]^.VarIdx]^ do
                 case VarType of
                   3: if ForList[ForCount]^.IsTo then Inc(By) else Dec(By);
                   4: if ForList[ForCount]^.IsTo then Inc(I) else Dec(I);
                   5: if ForList[ForCount]^.IsTo then Inc(W) else Dec(W);
                   6: if ForList[ForCount]^.IsTo then Inc(L) else Dec(L);
                 end;
               SeekPos(ForList[ForCount]^.StartPos);
             end;
           end;
      $33: ;
      $34: begin
             TempStr := EvalString;
             Num := GetByte;
             Num := GetByte;
             FindFirst(TempStr, Num, DirInfo);
             VarList[DirVarPos]^.S := DirInfo.Name;
             VarList[DirVarPos + 1]^.L := DirInfo.Size;
             VarList[DirVarPos + 2]^.L := DirInfo.Time;
           end;
      $35: begin
             FindNext(DirInfo);
             VarList[DirVarPos]^.S := DirInfo.Name;
             VarList[DirVarPos + 1]^.L := DirInfo.Size;
             VarList[DirVarPos + 2]^.L := DirInfo.Time;
           end;
      $36: DoFor;
      $3B: if GetUserRecord(True) then ;
      $3D: AnsiGotoXY(EvalNumber, EvalNumber);
      $3F: Done := True;
      $40: Halt(0);
      $41: begin
             repeat
               if not EvalBoolean then
                 SkipBlock($22, $41, $1F, $20);
               Op := NextByte;
             until Op <> $20;
             PutBack(Op);
           end;
      $45: begin
             TempStr := EvalString;
             Num := GetByte;
             Num := GetVarIndex;
             Insert(TempStr, VarList[Num]^.S, EvalNumber);
           end;
      $37: begin
             VarList[CfgVarPos]^.S := Config.SystemPath;
             VarList[CfgVarPos + 1]^.S := Config.DataPath;
             VarList[CfgVarPos + 2]^.S := Config.MsgsPath;
             VarList[CfgVarPos + 3]^.S := Config.ProtocolPath;
             VarList[CfgVarPos + 4]^.S := Config.ArchivePath;
             VarList[CfgVarPos + 5]^.S := Config.QWKPath;
             VarList[CfgVarPos + 6]^.S := Config.ScriptPath;
             VarList[CfgVarPos + 7]^.S := Config.AttachPath;
             VarList[CfgVarPos + 8]^.S := Config.LogsPath;
             VarList[CfgVarPos + 9]^.S := Language.TextPath;
             VarList[CfgVarPos + 10]^.S := Language.MenuPath;
           end;
      $4D: if ExecuteCommand(EvalString, EvalString) then ;
      $4F: begin
             Num := EvalNumber;
             AnsiGotoX(Num);
           end;
      $59: begin
             Num := GetByte;
             SeekPos(ProcList[GetByte]^.RetPos);
           end;
      $5B: DefineProc;
      $5C: PutFBaseRecord;
      $5D: PutMBaseRecord;
      $5E: PutUserRecord(True);
      $5F: PutUserRecord(False);
      $62: begin
             Inc(RepeatCount);
             New(RepeatList[RepeatCount]);
             RepeatList[RepeatCount]^ := FilePos(MPEFile);
           end;
      $63: begin
             Num := EvalNumber;
             PromptBuffer := EvalString;
             if FileSize(PromptFile) > Num then begin
               Seek(PromptFile, Num);
               Write(PromptFile, PromptBuffer);
             end;
           end;
      $64: SetTimeLeft(EvalNumber);
      $65: UpdateStatusLine(StatusPointer, '');
      $66: WriteXY(EvalNumber, EvalNumber + 23, EvalString, 120);
      $6A: begin
             MacroText := EvalString;
             MacroPosition := 1;
             MacroPending := Length(MacroText) <> 0;
           end;
      $6B: SetEditorStatus(EvalString);
      $70: if EvalBoolean then begin
             Dispose(RepeatList[RepeatCount]);
             Dec(RepeatCount);
           end else
             SeekPos(RepeatList[RepeatCount]^);
      $72: Upgrade_User_Level(True, CurrentUser, EvalNumber);
      $73: begin
             Num := GetByte;
             case GetByte of
               1: begin
                    UserVarPos := VarCount + 1;
                    AddVar(2, UserVarPos, 0);
                    AddVar(2, UserVarPos + 1, 0);
                    AddVar(2, UserVarPos + 2, 0);
                    AddVar(2, UserVarPos + 3, 0);
                    AddVar(2, UserVarPos + 4, 0);
                    AddVar(2, UserVarPos + 5, 0);
                    AddVar(2, UserVarPos + 6, 0);
                    AddVar(2, UserVarPos + 7, 0);
                    AddVar(6, UserVarPos + 8, 0);
                    AddVar(1, UserVarPos + 9, 0);
                    AddVar(3, UserVarPos + 10, 0);
                    AddVar(2, UserVarPos + 11, 0);
                    AddVar(6, UserVarPos + 12, 0);
                    AddVar(6, UserVarPos + 13, 0);
                    AddVar(6, UserVarPos + 14, 0);
                    AddVar(4, UserVarPos + 15, 0);
                    AddVar(4, UserVarPos + 16, 0);
                    AddVar(4, UserVarPos + 17, 0);
                    AddVar(0, UserVarPos + 18, 0);
                  end;
               2: begin
                    FBaseVarPos := VarCount + 1;
                    AddVar(2, FBaseVarPos, 0);
                    AddVar(2, FBaseVarPos + 1, 0);
                    AddVar(2, FBaseVarPos + 2, 0);
                    AddVar(2, FBaseVarPos + 3, 0);
                    AddVar(2, FBaseVarPos + 4, 0);
                    AddVar(2, FBaseVarPos + 5, 0);
                    AddVar(2, FBaseVarPos + 6, 0);
                    AddVar(2, FBaseVarPos + 7, 0);
                    AddVar(2, FBaseVarPos + 8, 0);
                    AddVar(0, FBaseVarPos + 9, 0);
                    AddVar(0, FBaseVarPos + 10, 0);
                    AddVar(0, FBaseVarPos + 11, 0);
                    AddVar(0, FBaseVarPos + 12, 0);
                  end;
               3: begin
                    DirVarPos := VarCount + 1;
                    AddVar(2, DirVarPos, 0);
                    AddVar(6, DirVarPos + 1, 0);
                    AddVar(6, DirVarPos + 2, 0);
                  end;
               4: begin
                    CfgVarPos := VarCount + 1;
                    AddVar(2, CfgVarPos, 0);
                    AddVar(2, CfgVarPos + 1, 0);
                    AddVar(2, CfgVarPos + 2, 0);
                    AddVar(2, CfgVarPos + 3, 0);
                    AddVar(2, CfgVarPos + 4, 0);
                    AddVar(2, CfgVarPos + 5, 0);
                    AddVar(2, CfgVarPos + 6, 0);
                    AddVar(2, CfgVarPos + 7, 0);
                    AddVar(2, CfgVarPos + 8, 0);
                    AddVar(2, CfgVarPos + 9, 0);
                    AddVar(2, CfgVarPos + 10, 0);
                  end;
               5: begin
                    MBaseVarPos := VarCount + 1;
                    AddVar(2, MBaseVarPos, 0);
                    AddVar(2, MBaseVarPos + 1, 0);
                    AddVar(2, MBaseVarPos + 2, 0);
                    AddVar(2, MBaseVarPos + 3, 0);
                    AddVar(3, MBaseVarPos + 4, 0);
                    AddVar(2, MBaseVarPos + 5, 0);
                    AddVar(2, MBaseVarPos + 6, 0);
                    AddVar(2, MBaseVarPos + 7, 0);
                    AddVar(2, MBaseVarPos + 8, 0);
                    AddVar(2, MBaseVarPos + 9, 0);
                    AddVar(3, MBaseVarPos + 10, 0);
                    AddVar(3, MBaseVarPos + 11, 0);
                    AddVar(3, MBaseVarPos + 12, 0);
                    AddVar(3, MBaseVarPos + 13, 0);
                    AddVar(3, MBaseVarPos + 14, 0);
                    AddVar(3, MBaseVarPos + 15, 0);
                    AddVar(2, MBaseVarPos + 16, 0);
                    AddVar(0, MBaseVarPos + 17, 0);
                    AddVar(0, MBaseVarPos + 18, 0);
                    AddVar(0, MBaseVarPos + 19, 0);
                    AddVar(2, MBaseVarPos + 20, 0);
                    AddVar(4, MBaseVarPos + 21, 0);
                  end;
             end;
           end;
      $74: DefineVar;
      $75: begin
             SeekPos(WhileList[WhileCount]^);
             DoWhile(False);
           end;
      $78: DoWhile(True);
      $79: DoWrite(False);
      $7A: DoWrite(True);
    else
      Error('MPE error');
    end;
  end;

begin
  Mark(HeapPos);
  Done := False;
  HaveLast := False;
  CfgVarPos := 0;
  UserVarPos := 0;
  FBaseVarPos := 0;
  DirVarPos := 0;
  MBaseVarPos := 0;
  VarCount := 0;
  ProcCount := 0;
  ForCount := 0;
  WhileCount := 0;
  RepeatCount := 0;
  Params := S;
  S := WordGet(Params, 0);
  if Pos('\', WordGet(Params, 0)) = 0 then
    Insert(Config.ScriptPath, S, 1);
  Assign(MPEFile, S + '.MPE');
  {$I-}
  Reset(MPEFile, 1);
  {$I+}
  if IOResult <> 0 then Exit;
  MPEFileSize := FileSize(MPEFile);
  Seek(MPEFile, 6);
  BlockRead(MPEFile, Ver[1], 3);
  Ver[0] := #3;
  if strS2I(Ver) > strS2I('003') then
    Error('MPE version mismatch');
  Seek(MPEFile, Length(MPEHeader));
  AllowArrow := True;
  CurByte := NextByte;
  while not Done do begin
    ExecuteOp(CurByte);
    CurByte := NextByte;
  end;
  AllowArrow := False;
  Close(MPEFile);
  for A := 1 to 10 do begin
    {$I-}
    Close(FileList[A]^.F);
    {$I+}
    if IOResult = 0 then Dispose(FileList[A]);
  end;
  Release(HeapPos);
end;

end.
