{ Line-oriented message editing. }
unit EditLine;

{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

var
  CurLine: Byte;  { Active line number }
  Done, Save: Boolean;  { Loop exit flag, Keep changes }

procedure Quote;
function LineEditor(var Lines: Byte; MaxLen, MaxLine: Byte; TEdit, Forced: Boolean): Boolean;

implementation

uses MStrings, MCommon, EditFull, BBSFile;

{ Select text to quote from the original message. }
procedure Quote;
var
  InFile: Text;  { Input text stream }
  Start, Finish, Lines: Byte;  { Result of strS2I, Display line count }
  Scratch: String; { Reserved local slot in the 1.05 stack frame. }
  Quoted: array[1..200] of String[80];  { Quotation inserted }
begin
  Assign(InFile, 'TEMP' + strI2S(NodeNumber) + '\MSGTMP');
  {$I-}Reset(InFile);{$I+}
  if IOResult <> 0 then begin
    WriteMCI(GetPrompt(158));
    Exit;
  end;
  ClearScreen;
  Lines := 0;
  AllowPause := True;
  while not EOF(InFile) do begin
    Inc(Lines);
    ReadLn(InFile, Quoted[Lines]);
    PromptInfo[1] := strI2S(Lines);
    PromptInfo[2] := Quoted[Lines];
    WriteMCI(GetPrompt(341));
    if (PausePosition = CurrentUser.ScreenLength) and AllowPause then
      case MorePrompt of
        'N': Break;
        'C': AllowPause := False;
      end;
  end;
  AllowPause := True;
  WritePrompt(GetPrompt(159));
  Start := strS2I(ReadInput(3, 3, 11, ''));
  WritePrompt(GetPrompt(160));
  Finish := strS2I(ReadInput(3, 3, 11, ''));
  if (Start > 0) and (Start <= Lines) and (Finish > 0) and (Finish <= Lines) then
    for Lines := Start to Finish do begin
      if CurLine = 200 then Break;
      MessageState.Lines[CurLine] := Quoted[Lines];
      Inc(CurLine);
    end;
  Close(InFile);
end;

{ Collect message text one line at a time. }
function LineEditor(var Lines: Byte; MaxLen, MaxLine: Byte; TEdit, Forced: Boolean): Boolean;
  { Handle editor commands. }
  procedure Commands;
  var
    Ch: Char;  { Input character }
  begin
    Done := False;
    Save := False;
    repeat
      WritePrompt(GetPrompt(166));
      Ch := ReadChoice('?ACQRSU', True);
      case Ch of
        '?': WriteMCI(GetPrompt(167));
        'A': if Forced then begin
          WritePrompt(GetPrompt(307));
          Exit;
        end else
          Done := ReadYesNo(GetPrompt(168), False);
        'C': Exit;
        'Q': begin
          Quote;
          Exit;
        end;
        'R': Exit;
        'S': begin
          Save := True;
          Done := True;
        end;
        'U': begin
          MessageUpload(CurLine);
          Exit;
        end;
      end;
    until Done;
  end;

  { Repaint the current display. }
  procedure FullRedraw;
  var
    I: Byte;
  begin
    PromptInfo[1] := strI2S(MaxLen);
    PromptInfo[2] := strI2S(MaxLine);
    if TEdit then WriteMCI(GetPrompt(161))
    else WriteMCI(GetPrompt(162));
    WriteMCI(GetPrompt(163));
    for I := 1 to CurLine do begin
      Prompt(MessageState.Lines[I]);
      if I <> CurLine then WriteLine('');
    end;
  end;

  { Read the text to edit. }
  procedure GetText;
  var
    Ch: Char;  { Input character }
    Scratch: Byte; { Reserved local slot in the 1.05 stack frame. }
  begin
    repeat
      Ch := BBSReadKey;
      case Ch of
        #18: FullRedraw;
        #26: if TEdit then begin
          Done := True;
          if ReadYesNo(GetPrompt(164), True) then Save := True else Save := False;
        end;
        #8: if Length(MessageState.Lines[CurLine]) > 0 then begin
          Backspace(1, True);
          Dec(MessageState.Lines[CurLine][0]);
        end else if CurLine > 1 then begin
          Dec(CurLine);
          PromptInfo[1] := strI2S(CurLine);
          WriteMCI(GetPrompt(165));
          Prompt(MessageState.Lines[CurLine]);
          if MessageState.Lines[CurLine] <> '' then begin
            Backspace(1, True);
            Dec(MessageState.Lines[CurLine][0]);
          end;
        end;
        #13: if CurLine < MaxLine then begin
          Inc(CurLine);
          Prompt(#13#10);
        end;
      else
        if (Ch = '/') and (Length(MessageState.Lines[CurLine]) = 0) and not TEdit then begin
          Commands;
          if not Save and not Done then FullRedraw;
        end else begin
          if Length(MessageState.Lines[CurLine]) < MaxLen then begin
            MessageState.Lines[CurLine] := MessageState.Lines[CurLine] + Ch;
            PutChar(Ch);
          end;
          if (Length(MessageState.Lines[CurLine]) > MaxLen - 1) and (CurLine < MaxLine) then begin
            WrapLine(MessageState.Lines[CurLine], MessageState.Lines[Succ(CurLine)]);
            Inc(CurLine);
            Backspace(Length(MessageState.Lines[CurLine]), True);
            WriteLine('');
            Prompt(MessageState.Lines[CurLine]);
          end;
        end;
      end;
    until Done;
  end;

var
  I: Byte;
begin
  CurLine := Lines;
  if not TEdit and (CurLine < MaxLine) then Inc(CurLine);
  Done := False;
  for I := Lines + 1 to 200 do MessageState.Lines[I] := '';
  FullRedraw;
  GetText;
  if Save then begin
    Lines := CurLine;
    if not TEdit then Dec(Lines);
    LineEditor := True;
  end else
    LineEditor := False;
end;

end.
