{ Local and remote sysop chat. }
unit SysChat;

{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

var
  ChatFile: Text;  { Working text stream }

procedure OpenChatLog;
procedure CloseChatLog;
procedure SplitChat;
procedure LineChat;

implementation

uses Crt, MCommon, MStrings;

{ Open the chat transcript. }
procedure OpenChatLog;
begin
  if Config.ChatLogging then begin
    Assign(ChatFile, Config.LogsPath + 'CHAT.LOG');
    {$I-}Append(ChatFile);{$I+}
    if IOResult <> 0 then Rewrite(ChatFile);
    WriteLn(ChatFile, '');
    WriteLn(ChatFile, 'Chat recorded ' + DateDos2Str(CurDateDos, 0) + ' ' +
      TimeDos2Str(CurDateDos, True) + ' with ' + CurrentUser.Handle);
    WriteLn(ChatFile, strRep('-', 70));
  end;
end;

{ Close the chat transcript. }
procedure CloseChatLog;
begin
  if not Config.ChatLogging then Exit;
  WriteLn(ChatFile, strRep('-', 70));
  Close(ChatFile);
end;

{ Run the interactive chat loop. }
procedure SplitChat;
var
  LastUser: Boolean;  { Last chat participant }
  UserStr, SysopStr, Temp1, Temp2: String;  { Chat input lines }
  Ch: Char;  { Input character }
  Scratch: Byte; { Reserved local slot in the 1.05 stack frame. }
  UserX, UserY, SysopX, SysopY: Byte;  { Chat cursor position }

  { Repaint both chat windows. }
  procedure TotalRedraw;
  begin
    PromptInfo[1] := CurrentUser.Handle;
    PromptInfo[2] := Config.SysopName;
    ShowScreen('ANSICHAT');
    UpdateStatusLine(0, '(ESC) to Quit, (Ctrl-R) to Redraw');
    UserStr := '';
    UserX := ScreenInfo[3].X;
    UserY := ScreenInfo[1].Y;
    SysopX := ScreenInfo[7].X;
    SysopY := ScreenInfo[5].Y;
    SysopStr := '';
    AnsiGotoXY(SysopX, SysopY);
    LastUser := False;
  end;

begin
  InChat := True;
  WriteMCI(GetPrompt(26));
  UpdateStatusLine(StatusPointer, '');
  TotalRedraw;
  OpenChatLog;
  repeat
    Ch := BBSReadKey;
    if not LocalInput and not LastUser then begin
      AnsiGotoXY(UserX, UserY);
      LastUser := True;
    end else if LocalInput and LastUser then begin
      AnsiGotoXY(SysopX, SysopY);
      LastUser := False;
    end;
    case Ch of
      #0: if LocalInput then ProcessSysopCommand(ReadKey);
      #18: if LocalInput then TotalRedraw;
      #8: if LocalInput then begin
        if SysopX > ScreenInfo[7].X then begin
          Backspace(1, True);
          Dec(SysopX);
          Dec(SysopStr[0]);
        end;
      end else if UserX > ScreenInfo[3].X then begin
        Backspace(1, True);
        Dec(UserX);
        Dec(UserStr[0]);
      end;
      #13: if LocalInput then begin
          SysopX := ScreenInfo[7].X;
          if SysopY = ScreenInfo[6].Y then begin
            for SysopY := ScreenInfo[6].Y downto ScreenInfo[5].Y do begin
              AnsiGotoXY(ScreenInfo[7].X, SysopY);
              Prompt(strRep(' ', ScreenInfo[8].X - ScreenInfo[7].X + 1));
              AnsiGotoXY(ScreenInfo[7].X, SysopY);
            end;
            WritePrompt(SysopStr);
          end;
          if Config.ChatLogging then WriteLn(ChatFile, 'S> ' + SysopStr);
          Inc(SysopY);
          SysopStr := '';
          AnsiGotoXY(SysopX, SysopY);
      end else begin
          UserX := ScreenInfo[3].X;
          if UserY = ScreenInfo[2].Y then begin
            for UserY := ScreenInfo[2].Y downto ScreenInfo[1].Y do begin
              AnsiGotoXY(ScreenInfo[3].X, UserY);
              Prompt(strRep(' ', ScreenInfo[4].X - ScreenInfo[3].X + 1));
              AnsiGotoXY(ScreenInfo[3].X, UserY);
            end;
            WritePrompt(UserStr);
          end;
          Inc(UserY);
          if Config.ChatLogging then WriteLn(ChatFile, 'U> ' + UserStr);
          UserStr := '';
          AnsiGotoXY(UserX, UserY);
      end;
      #27: if LocalInput then Break;
    else
      if LocalInput then begin
        PutChar(Ch);
        Inc(SysopX);
        SysopStr := SysopStr + Ch;
        if SysopX > ScreenInfo[8].X then begin
          WrapLine(SysopStr, Temp2);
          Temp1 := SysopStr;
          if Config.ChatLogging then WriteLn(ChatFile, 'S> ' + SysopStr);
          SysopStr := Temp2;
          Backspace(Length(Temp2), True);
          if SysopY = ScreenInfo[6].Y then begin
            for SysopY := ScreenInfo[6].Y downto ScreenInfo[5].Y do begin
              AnsiGotoXY(ScreenInfo[7].X, SysopY);
              Prompt(strRep(' ', ScreenInfo[8].X - ScreenInfo[7].X + 1));
            end;
            AnsiGotoXY(ScreenInfo[7].X, SysopY);
            WritePrompt(Temp1);
          end;
          Inc(SysopY);
          AnsiGotoXY(ScreenInfo[7].X, SysopY);
          Prompt(SysopStr);
          SysopX := WhereX;
        end;
      end else begin
        PutChar(Ch);
        Inc(UserX);
        UserStr := UserStr + Ch;
        if UserX > ScreenInfo[4].X then begin
          WrapLine(UserStr, Temp2);
          Temp1 := UserStr;
          if Config.ChatLogging then WriteLn(ChatFile, 'U> ' + UserStr);
          UserStr := Temp2;
          Backspace(Length(Temp2), True);
          if UserY = ScreenInfo[2].Y then begin
            for UserY := ScreenInfo[2].Y downto ScreenInfo[1].Y do begin
              AnsiGotoXY(ScreenInfo[3].X, UserY);
              Prompt(strRep(' ', ScreenInfo[4].X - ScreenInfo[3].X + 1));
            end;
            AnsiGotoXY(ScreenInfo[3].X, UserY);
            WriteMCI(Temp1);
          end;
          Inc(UserY);
          AnsiGotoXY(ScreenInfo[3].X, UserY);
          Prompt(UserStr);
          UserX := WhereX;
        end;
      end;
    end;
  until False;
  CloseChatLog;
  SessionTimeout := TimerSeconds;
  AnsiGotoXY(1, CurrentUser.ScreenLength);
  WritePrompt('|16' + GetPrompt(27));
  UpdateStatusLine(1, '');
  InChat := False;
end;

{ Run line-oriented chat. }
procedure LineChat;
var
  Ch: Char;  { Input character }
  Str1, Str2: String;
begin
  UpdateStatusLine(StatusPointer, '');
  InChat := True;
  Str1 := '';
  Str2 := '';
  WriteMCI(GetPrompt(26));
  OpenChatLog;
  repeat
    Ch := BBSReadKey;
    case Ch of
      #27: if LocalInput then Break;
      #13: begin
        if Config.ChatLogging then WriteLn(ChatFile, Str1);
        WriteMCI('');
        Str1 := '';
      end;
      #8: if Str1 <> '' then begin
        Backspace(1, True);
        Dec(Str1[0]);
      end;
    else
      Str1 := Str1 + Ch;
      PutChar(Ch);
      if Length(Str1) > 78 then begin
        WrapLine(Str1, Str2);
        Backspace(Length(Str2), True);
        WriteMCI('');
        WritePrompt(Str2);
        if Config.ChatLogging then WriteLn(ChatFile, Str1);
        Str1 := Str2;
      end;
    end;
  until False;
  CloseChatLog;
  SessionTimeout := TimerSeconds;
  WritePrompt(GetPrompt(27));
  InChat := False;
end;

end.
