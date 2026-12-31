{ ANSI escape decoding and cursor control. }
unit MAnsi;

{$F+,G+,S-,I-,B-,R-}

interface

var
  AnsiState, AnsiSaveX, AnsiSaveY: Byte;  { Escape parser state, Saved cursor coordinates }
  AnsiParams: String;  { Escape sequence parameters }

function ParseNumber(var Params: String): Integer;
procedure ResetState;
procedure CursorMove;
procedure CursorUp;
procedure CursorDown;
procedure CursorLeft;
procedure CursorRight;
procedure CheckCode(Ch: Char);
procedure AnsiWriteChar(Ch: Char);

implementation

uses Crt;

{ Decode a numeric escape parameter. }
function ParseNumber(var Params: String): Integer;
var
  Number, Error: Integer;  { Numeric parameter, I/O or processing error }
  Work, Digits: String;  { Result of Params, Digits collected }
begin
  Work := Params;
  Val(Work, Number, Error);
  if Error = 0 then
    Work := ''
  else begin
    Digits := Copy(Work, 1, Error - 1);
    Delete(Work, 1, Error);
    Val(Digits, Number, Error);
  end;
  Params := Work;
  ParseNumber := Number;
end;

{ Clear the escape parser state. }
procedure ResetState;
begin
  AnsiState := 0;
  AnsiParams := '';
end;

{ Reposition the terminal cursor. }
procedure CursorMove;
var
  X, Y: Byte;
begin
  Y := ParseNumber(AnsiParams);
  if Y = 0 then Y := 1;
  X := ParseNumber(AnsiParams);
  if X = 0 then X := 1;
  GotoXY(X, Y);
  ResetState;
end;

{ Move up one line. }
procedure CursorUp;
var
  Y, DestY, Count: Integer;  { Argument to GotoXY, Number of entries }
begin
  Count := ParseNumber(AnsiParams);
  if Count = 0 then Count := 1;
  Y := WhereY;
  if Y - Count < 1 then DestY := 1 else DestY := Y - Count;
  GotoXY(WhereX, DestY);
  ResetState;
end;

{ Move down one line. }
procedure CursorDown;
var
  Count: Byte;  { Number of entries }
begin
  Count := ParseNumber(AnsiParams);
  if Count = 0 then Count := 1;
  GotoXY(WhereX, WhereY + Count);
  ResetState;
end;

{ Move the cursor one column left. }
procedure CursorLeft;
var
  X, DestX, Count: Integer;  { Argument to GotoXY, Number of entries }
begin
  Count := ParseNumber(AnsiParams);
  if Count = 0 then Count := 1;
  X := WhereX;
  if X - Count < 1 then DestX := 1 else DestX := X - Count;
  GotoXY(DestX, WhereY);
  ResetState;
end;

{ Move the cursor one column right. }
procedure CursorRight;
var
  X, DestX, Count: Integer;  { Argument to GotoXY, Number of entries }
begin
  Count := ParseNumber(AnsiParams);
  if Count = 0 then Count := 1;
  X := WhereX;
  if X + Count > 80 then DestX := 1 else DestX := X + Count;
  GotoXY(DestX, WhereY);
  ResetState;
end;

{ Interpret the completed escape sequence. }
procedure CheckCode(Ch: Char);
begin
  case Ch of
    '0'..'9', ';': AnsiParams := AnsiParams + Ch;
    'H', 'f': CursorMove;
    'A': CursorUp;
    'B': CursorDown;
    'C': CursorRight;
    'D': CursorLeft;
    'J': begin
      ClrScr;
      ResetState;
    end;
    'K': begin
      ClrEol;
      ResetState;
    end;
    'm': begin
      while Length(AnsiParams) > 0 do
        case ParseNumber(AnsiParams) of
          0: TextAttr := 7;
          1: HighVideo;
          5: TextAttr := TextAttr or $80;
          7: begin
            LowVideo;
            TextAttr := ((TextAttr and $70) shr 4) + ((TextAttr and 7) shl 4)
                        + (TextAttr and $80);
          end;
          30: TextAttr := (TextAttr and $F8) + 0;
          31: TextAttr := (TextAttr and $F8) + 4;
          32: TextAttr := (TextAttr and $F8) + 2;
          33: TextAttr := (TextAttr and $F8) + 6;
          34: TextAttr := (TextAttr and $F8) + 1;
          35: TextAttr := (TextAttr and $F8) + 5;
          36: TextAttr := (TextAttr and $F8) + 3;
          37: TextAttr := (TextAttr and $F8) + 7;
          40: TextBackground(0);
          41: TextBackground(4);
          42: TextBackground(2);
          43: TextBackground(14);
          44: TextBackground(1);
          45: TextBackground(5);
          46: TextBackground(3);
          47: TextBackground(15);
        end;
      ResetState;
    end;
    's': begin
      AnsiSaveX := WhereX;
      AnsiSaveY := WhereY;
      ResetState;
    end;
    'u': begin
      GotoXY(AnsiSaveX, AnsiSaveY);
      ResetState;
    end;
  else
    ResetState;
  end;
end;

{ Feed a character to the ANSI parser. }
procedure AnsiWriteChar(Ch: Char);
begin
  case AnsiState of
    0: case Ch of
      #27: AnsiState := 1;
      #9: GotoXY(WhereX + 8, WhereY);
      #12: ClrScr;
    else
      Write(Ch);
      AnsiState := 0;
    end;
    1: if Ch = '[' then begin
      AnsiState := 2;
      AnsiParams := '';
    end else
      AnsiState := 0;
    2: CheckCode(Ch);
  else
    ResetState;
  end;
end;

end.
