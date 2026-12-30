unit EditFull;

{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

function AnsiEditor(var Lines: Byte; WrapPos, MaxLines: Byte; TEdit, Forced: Boolean): Boolean;

implementation

uses MStrings, MCommon, BBSGen, BBSFile;

{$I-}
procedure Print(S: String);
var
  A: Byte;
begin
  for A := 1 to Length(S) do begin
    if not LocalMode then Com^.SendChar(S[A]);
    Write(S[A]);
  end;
end;
{$I+}

procedure PrintLn(S: String);
begin
  Print(S + #13#10);
end;

function AnsiEditor(var Lines: Byte; WrapPos, MaxLines: Byte; TEdit, Forced: Boolean): Boolean;
var
  Done: Boolean;
  Save: Boolean;
  Ch: Char;
  WinText: Byte;
  CurX: Byte;
  CurY: Byte;
  CurLine: Byte;
  TotalLine: Byte;
  A: Byte;

  procedure UpdatePosition;
  begin
    if CurLine > TotalLine then TotalLine := CurLine;
    if CurX > Length(MessageState.Lines[CurLine]) then CurX := Length(MessageState.Lines[CurLine]) + 1;
    AnsiGotoXY(CurX, CurY);
  end;

  procedure TextRefreshPart;
  var
    A, B: Byte;
  begin
    B := CurLine;
    AnsiGotoXY(1, CurY);
    for A := CurY to WinEnd do begin
      if B <= TotalLine then Print(MessageState.Lines[B]);
      if B <= TotalLine + 1 then begin
        AnsiClrEOL;
        PrintLn('');
      end;
      Inc(B);
    end;
    UpdatePosition;
  end;

  procedure TextRefreshFull;
  var
    A, B: Integer;
  begin
    CurY := WinStart + 5;
    B := CurLine - 5;
    if B < 1 then begin
      CurY := WinStart + (B + 5 - 1);
      B := 1;
    end;
    AnsiGotoXY(1, WinStart);
    for A := WinStart to WinEnd do begin
      if B <= TotalLine then Print(MessageState.Lines[B]);
      AnsiClrEOL;
      PrintLn('');
      Inc(B);
    end;
    UpdatePosition;
  end;

  procedure InsertLine(Num: Byte);
  var
    A: Byte;
  begin
    Inc(TotalLine);
    for A := TotalLine downto Num + 1 do
      MessageState.Lines[A] := MessageState.Lines[A - 1];
    MessageState.Lines[Num] := '';
  end;

  procedure TextReformat;
  var
    OldStr: String;
    NewStr: String;
    Line: Byte;
    A: Byte;
    NewY: Byte;
    NewLine: Byte;
  begin
    if TotalLine = MaxLines then Exit;
    Line := CurLine;
    OldStr := MessageState.Lines[Line];
    NewY := CurY;
    NewLine := CurLine;
    repeat
      if Length(OldStr) > WrapPos then begin
        for A := Length(OldStr) downto 1 do
          if (OldStr[A] = ' ') and (A <= WrapPos) then begin
            if CurX > A then begin
              CurX := CurX - A;
              NewY := Succ(CurY);
              NewLine := Succ(Line);
            end;
            NewStr := Copy(OldStr, Succ(A), Length(OldStr));
            Delete(OldStr, A, Length(OldStr));
            MessageState.Lines[Line] := OldStr;
            Inc(Line);
            if MessageState.Lines[Line] = '' then
              OldStr := NewStr
            else
              OldStr := NewStr + ' ' + MessageState.Lines[Line];
            Break;
          end;
        if (A = 1) and (Length(OldStr) >= WrapPos) then begin
          Inc(Line);
          InsertLine(Line);
          MessageState.Lines[Line] := Copy(OldStr, CurX, Length(OldStr));
          MessageState.Lines[Line - 1][0] := Chr(CurX - 1);
          if CurX > WrapPos then begin
            Inc(NewLine);
            Inc(NewY);
            CurX := 1;
          end;
          if NewY <= WinEnd then TextRefreshPart;
          CurY := NewY;
          CurLine := NewLine;
          if CurY > WinEnd then TextRefreshFull else UpdatePosition;
          Exit;
        end;
      end else begin
        MessageState.Lines[Line] := OldStr;
        if Line > TotalLine then TotalLine := Line;
        Break;
      end;
    until False;
    if NewY <= WinEnd then begin
      AnsiGotoXY(1, CurY);
      for A := CurLine to Line do
        if CurY + (A - CurLine) <= WinEnd then begin
          Print(MessageState.Lines[A]);
          AnsiClrEOL;
          PrintLn('');
        end;
    end;
    CurY := NewY;
    CurLine := NewLine;
    if CurY > WinEnd then TextRefreshFull else UpdatePosition;
  end;

  procedure KeyEnter;
  begin
    if TotalLine = MaxLines then Exit;
    InsertLine(CurLine + 1);
    if CurX < Length(MessageState.Lines[CurLine]) + 1 then begin
      MessageState.Lines[CurLine
        + 1] := Copy(MessageState.Lines[CurLine], CurX, Length(MessageState.Lines[CurLine]));
      Delete(MessageState.Lines[CurLine], CurX, Length(MessageState.Lines[CurLine]));
    end;
    if CurY + 1 > WinEnd then TextRefreshFull else TextRefreshPart;
    CurX := 1;
    Inc(CurY);
    Inc(CurLine);
    UpdatePosition;
  end;

  procedure KeyDownArrow;
  begin
    if CurLine = TotalLine then Exit;
    if CurY = WinEnd then
      TextRefreshFull
    else begin
      Inc(CurY);
      Inc(CurLine);
      UpdatePosition;
    end;
  end;

  procedure KeyUpArrow(MoveToEOL: Boolean);
  begin
    if CurLine > 1 then begin
      if MoveToEOL then begin
        CurX := Length(MessageState.Lines[CurLine - 1]) + 1;
        if CurX > WrapPos then CurX := WrapPos + 1;
      end;
      if CurY = WinStart then
        TextRefreshFull
      else begin
        Dec(CurY);
        Dec(CurLine);
        UpdatePosition;
      end;
    end;
  end;

  procedure DeleteLine(Num: Byte);
  var
    Count: Byte;
  begin
    for Count := Num to TotalLine - 1 do
      MessageState.Lines[Count] := MessageState.Lines[Count + 1];
    MessageState.Lines[TotalLine] := '';
    Dec(TotalLine);
  end;

  procedure KeyBackspace;
  var
    Count: Byte;
  begin
    if CurX > 1 then begin
      Backspace(1, True);
      Dec(CurX);
      Delete(MessageState.Lines[CurLine], CurX, 1);
      if CurX < Length(MessageState.Lines[CurLine]) + 1 then begin
        Print(Copy(MessageState.Lines[CurLine], CurX, Length(MessageState.Lines[CurLine])) + ' ');
        UpdatePosition;
      end;
    end else
    if CurLine > 1 then begin
      if Length(MessageState.Lines[CurLine - 1]) + Length(MessageState.Lines[CurLine]) <= WrapPos then begin
        CurX := Length(MessageState.Lines[CurLine - 1]) + 1;
        MessageState.Lines[CurLine - 1] := MessageState.Lines[CurLine - 1] + MessageState.Lines[CurLine];
        DeleteLine(CurLine);
        Dec(CurLine);
        Dec(CurY);
        if CurY < WinStart then TextRefreshFull else TextRefreshPart;
      end else
      if Pos(' ', MessageState.Lines[CurLine]) > 0 then begin
        for Count := Length(MessageState.Lines[CurLine]) downto 1 do
          if (MessageState.Lines[CurLine][Count] = ' ') and
            (Length(MessageState.Lines[CurLine - 1]) + Count - 1 <= WrapPos) then begin
            CurX := Length(MessageState.Lines[CurLine - 1]) + 1;
            MessageState.Lines[CurLine - 1] := MessageState.Lines[CurLine - 1]
              + Copy(MessageState.Lines[CurLine], 1, Count - 1);
            Delete(MessageState.Lines[CurLine], 1, Count);
            Dec(CurLine);
            Dec(CurY);
            if CurY < WinStart then TextRefreshFull else TextRefreshPart;
            Exit;
          end;
        KeyUpArrow(True);
      end;
    end;
  end;

  procedure KeyLeftArrow;
  begin
    if CurX > 1 then begin
      Dec(CurX);
      UpdatePosition;
    end else
      KeyUpArrow(True);
  end;

  procedure KeyRightArrow;
  begin
    if CurX < Length(MessageState.Lines[CurLine]) + 1 then begin
      Inc(CurX);
      UpdatePosition;
    end else
      KeyDownArrow;
  end;

  procedure AddChar(Ch: Char);
  begin
    if InsertMode then begin
      Insert(Ch, MessageState.Lines[CurLine], CurX);
      Print(Copy(MessageState.Lines[CurLine], CurX, Length(MessageState.Lines[CurLine])));
    end else begin
      if CurX > Length(MessageState.Lines[CurLine]) then Inc(MessageState.Lines[CurLine][0]);
      MessageState.Lines[CurLine][CurX] := Ch;
      Print(Ch);
    end;
    Inc(CurX);
    UpdatePosition;
  end;

  procedure ToggleInsert(Toggle: Boolean);
  begin
    if Toggle then InsertMode := not InsertMode;
    WriteColor(ScreenInfo[3].Attr);
    AnsiGotoXY(ScreenInfo[3].X, ScreenInfo[3].Y);
    if InsertMode then Print('INS') else Print('OVR');
    AnsiGotoXY(CurX, CurY);
    WriteColor(WinText);
  end;

  procedure FullReDraw;
  begin
    if TEdit then ShowScreen('ANSITEXT') else ShowScreen('ANSIEDIT');
    WinStart := ScreenInfo[1].Y;
    WinEnd := ScreenInfo[2].Y;
    WinText := ScreenInfo[1].Attr;
    ToggleInsert(False);
    TextRefreshFull;
  end;

  procedure QuoteWindow;
  var
    QText: array[1..200] of String[80];
    InFile: Text;
    QuoteLines: Byte;
    QuoteCurLine: Byte;
    QuoteTopPage: Byte;
    NoMore: Boolean;

    procedure UpdateBar(On: Boolean);
    begin
      AnsiGotoXY(1, QuoteCurLine + ScreenInfo[2].Y);
      if On then
        WriteColor(Language.QuoteColor)
      else
        WriteColor(ScreenInfo[2].Attr);
      Print(strPadR(QText[QuoteTopPage + QuoteCurLine], 79, ' '));
    end;

    procedure UpdateWindow;
    var
      Count: Byte;
    begin
      AnsiGotoXY(1, ScreenInfo[2].Y);
      WriteColor(ScreenInfo[2].Attr);
      for Count := QuoteTopPage to QuoteTopPage + 5 do begin
        if Count <= QuoteLines then Print(QText[Count]);
        AnsiClrEOL;
        if Count <= QuoteLines then PrintLn('');
      end;
      UpdateBar(True);
    end;

  var
    Scroll: Byte;
    Temp1: Byte;
    Ch: Char;
  begin
    Assign(InFile, TempPath + 'MSGTMP');
    {$I-} Reset(InFile); {$I+}
    if IOResult <> 0 then Exit;
    QuoteLines := 0;
    QuoteCurLine := 0;
    QuoteTopPage := 1;
    NoMore := False;
    Scroll := CurLine + 4;
    while not Eof(InFile) do begin
      Inc(QuoteLines);
      ReadLn(InFile, QText[QuoteLines]);
    end;
    Close(InFile);
    ShowScreen('ANSIQUOT');
    if CurY >= ScreenInfo[1].Y then begin
      WriteColor(WinText);
      Temp1 := WinEnd;
      WinEnd := ScreenInfo[1].Y;
      TextRefreshFull;
      WinEnd := Temp1;
    end;
    UpdateWindow;
    repeat
      Ch := BBSReadKey;
      if IsArrow then begin
        case Ch of
          #72: begin
                 if QuoteCurLine > 0 then begin
                   UpdateBar(False);
                   Dec(QuoteCurLine);
                   UpdateBar(True);
                 end else
                 if QuoteTopPage > 1 then begin
                   Dec(QuoteTopPage);
                   UpdateWindow;
                 end;
                 NoMore := False;
               end;
          #73: begin
                 if QuoteTopPage > 6 then
                   Dec(QuoteTopPage, 6)
                 else begin
                   QuoteTopPage := 1;
                   QuoteCurLine := 0;
                 end;
                 NoMore := False;
                 UpdateWindow;
               end;
          #80: if QuoteTopPage + QuoteCurLine < QuoteLines then begin
                 if QuoteCurLine = 5 then begin
                   Inc(QuoteTopPage);
                   UpdateWindow;
                 end else begin
                   UpdateBar(False);
                   Inc(QuoteCurLine);
                   UpdateBar(True);
                 end;
               end;
          #81: begin
                 if QuoteLines <= 6 then
                   QuoteCurLine := QuoteLines - QuoteTopPage
                 else
                 if QuoteTopPage + 6 < QuoteLines - 6 then
                   Inc(QuoteTopPage, 6)
                 else begin
                   QuoteTopPage := QuoteLines - 5;
                   QuoteCurLine := 5;
                 end;
                 UpdateWindow;
               end;
        end;
      end else
        case Ch of
          #27: Break;
          #13: if (TotalLine < 200) and (not NoMore) then begin
                 if QuoteTopPage + QuoteCurLine = QuoteLines then NoMore := True;
                 InsertLine(CurLine);
                 MessageState.Lines[CurLine] := QText[QuoteTopPage + QuoteCurLine];
                 Inc(CurLine);
                 WriteColor(WinText);
                 Temp1 := WinEnd;
                 WinEnd := ScreenInfo[1].Y;
                 if CurLine - Scroll + WinStart + 4 >= WinEnd then begin
                   TextRefreshFull;
                   Scroll := CurLine;
                 end else begin
                   Dec(CurLine);
                   TextRefreshPart;
                   Inc(CurLine);
                   Inc(CurY);
                 end;
                 WinEnd := Temp1;
                 if QuoteTopPage + QuoteCurLine < QuoteLines then
                   if QuoteCurLine = 5 then begin
                     Inc(QuoteTopPage);
                     UpdateWindow;
                   end else begin
                     UpdateBar(False);
                     Inc(QuoteCurLine);
                     UpdateBar(True);
                   end;
               end;
        end;
    until False;
    WritePrompt('|16');
    if CurLine < 200 then Inc(CurLine);
  end;

  procedure Commands;
  var
    Ch: Char;
    Str1: String;
    Str2: String;
  begin
    Done := False;
    Save := False;
    repeat
      WritePrompt(GetPrompt(354));
      Ch := ReadChoice('?ACQRSU', True);
      case Ch of
        '?': WriteMCI(GetPrompt(355));
        'A': if Forced then begin
               WritePrompt(GetPrompt(307));
               Exit;
             end else begin
               Done := ReadYesNo(GetPrompt(356), False);
               Exit;
             end;
        'C': Exit;
        'Q': begin
               QuoteWindow;
               Exit;
             end;
        'R': Exit;
        'S': begin
               Save := True;
               Done := True;
             end;
        'U': begin
               MessageUpload(CurLine);
               TotalLine := CurLine;
               Exit;
             end;
      end;
    until Done;
  end;

  procedure KeyPageUp;
  begin
    if CurLine > 1 then begin
      if LongInt(CurLine - (WinEnd - WinStart)) >= 1 then
        Dec(CurLine, WinEnd - WinStart)
      else
        CurLine := 1;
      TextRefreshFull;
    end;
  end;

  procedure KeyPageDown;
  begin
    if CurLine < TotalLine then begin
      if CurLine + (WinEnd - WinStart) <= TotalLine then
        Inc(CurLine, WinEnd - WinStart)
      else
        CurLine := TotalLine;
      TextRefreshFull;
    end;
  end;

begin
  CurLine := Lines;
  if Lines = 0 then CurLine := 1;
  Done := False;
  CurX := 1;
  CurY := WinStart;
  TotalLine := CurLine;
  Dec(WrapPos);
  for A := Lines + 1 to 200 do MessageState.Lines[A] := '';
  FullReDraw;
  AllowArrow := True;
  repeat
    Ch := BBSReadKey;
    if IsArrow then begin
      case Ch of
        #71: begin
               CurX := 1;
               UpdatePosition;
             end;
        #72: KeyUpArrow(False);
        #73: KeyPageUp;
        #75: KeyLeftArrow;
        #77: KeyRightArrow;
        #79: begin
               CurX := Length(MessageState.Lines[CurLine]) + 1;
               if CurX > WrapPos then CurX := WrapPos + 1;
               UpdatePosition;
             end;
        #80: KeyDownArrow;
        #81: KeyPageDown;
        #82: ToggleInsert(True);
        #83: if CurX <= Length(MessageState.Lines[CurLine]) then begin
               Delete(MessageState.Lines[CurLine], CurX, 1);
               Print(Copy(MessageState.Lines[CurLine], CurX, Length(MessageState.Lines[CurLine])) + ' ');
               UpdatePosition;
             end else
             if CurLine < TotalLine then
               if (MessageState.Lines[CurLine] = '') and (TotalLine > 1) then begin
                 DeleteLine(CurLine);
                 TextRefreshPart;
               end else
               if TotalLine > 1 then
                 if Length(MessageState.Lines[CurLine]) + Length(MessageState.Lines[CurLine
                   + 1]) <= WrapPos then begin
                   MessageState.Lines[CurLine] := MessageState.Lines[CurLine]
                     + MessageState.Lines[CurLine + 1];
                   DeleteLine(CurLine + 1);
                   TextRefreshPart;
                 end else
                   for A := Length(MessageState.Lines[CurLine + 1]) downto 1 do
                     if (MessageState.Lines[CurLine + 1][A] = ' ') and
                       (Length(MessageState.Lines[CurLine]) + A <= WrapPos) then begin
                       MessageState.Lines[CurLine] := MessageState.Lines[CurLine]
                         + Copy(MessageState.Lines[CurLine + 1], 1, A - 1);
                       Delete(MessageState.Lines[CurLine + 1], 1, A);
                       TextRefreshPart;
                     end;
      end;
    end else
      case Ch of
        ^A: begin
              Done := True;
              Save := False;
            end;
        ^B: FullReDraw;
        ^H: KeyBackspace;
        ^I, ^M: KeyEnter;
        ^Q: begin
              QuoteWindow;
              FullReDraw;
            end;
        ^V: ToggleInsert(True);
        ^Y: begin
              DeleteLine(CurLine);
              TextRefreshPart;
            end;
        ^Z: if TEdit then begin
              Save := ReadYesNo(GetPrompt(164), True);
              Done := True;
            end else begin
              ShowScreen('fshelp');
              FullReDraw;
            end;
        #32..#254:
          if Length(MessageState.Lines[CurLine]) >= WrapPos then begin
            if TotalLine < MaxLines then begin
              AddChar(Ch);
              TextReformat;
            end;
          end else
          if (CurX = 1) and (Ch = '/') and not TEdit then begin
            Commands;
            if not Save and not Done then FullReDraw;
            AllowArrow := True;
          end else
            AddChar(Ch);
      end;
  until Done;
  AllowArrow := False;
  if Save then begin
    A := TotalLine;
    while (MessageState.Lines[A] = '') and (A > 1) do begin
      Dec(A);
      Dec(TotalLine);
    end;
    Lines := TotalLine;
  end;
  AnsiEditor := Save = True;
  AnsiGotoXY(1, CurrentUser.ScreenLength);
end;

end.
