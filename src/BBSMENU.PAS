{ Menu loading, navigation and command dispatch. }
unit BBSMENU;

{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

function ExecuteCommand(Cmd, Data: String): Boolean;
function LoadMenu(A, B, C: Boolean): Byte;
procedure ExecuteMenu(A, B, C: Boolean);

implementation

uses
  Crt, MStrings, MCommon, Records,
  BBSDoors, EditLine, EditFull, BBSGen, BBSMsg, BBSUser, MPLExec, BBSFile,
  CfgMenu, CfgFile, CfgMsg, CfgSec, CfgLang,
  CfgSys, CfgProt, CfgGroup, CfgArc, CfgEvent, CfgVote, CfgUser;

{ Executes one menu command; True when the current menu must be reloaded. }
{ Dispatch a selected menu command. }
function ExecuteCommand(Cmd, Data: String): Boolean;
var
  A: Integer;
  Temp: String[8];
begin
  ExecuteCommand := False;
  if Length(Cmd) = 2 then
    case Cmd[1] of
      '-': case Cmd[2] of
             'F': if (Length(Data) = 2) and (Data[2] in ['A'..'Z']) then
                    case Data[1] of
                      '+': CurrentUser.Flags := CurrentUser.Flags + [Data[2]];
                      '-': CurrentUser.Flags := CurrentUser.Flags - [Data[2]];
                      '!': if Data[2] in CurrentUser.Flags then
                             CurrentUser.Flags := CurrentUser.Flags - [Data[2]]
                           else
                             CurrentUser.Flags := CurrentUser.Flags + [Data[2]];
                    end;
             'N': CmdResult := ReadYesNo(Data, False);
             'P': CmdResult := AskPassword(Copy(Data, 1, Pos(';', Data) - 1), 0,
                    strUpper(Copy(Data, Pos(';', Data) + 1, Length(Data))));
             'S': SetEditorStatus(Data);
             'Y': CmdResult := ReadYesNo(Data, True);
           end;
      'A': case Cmd[2] of
             'E': AutoSig_Edit;
             'T': CurrentUser.Unknown292[292] := Byte(ReadYesNo(GetPrompt(335), False));
             'V': AutoSig_View;
           end;
      'D': case Cmd[2] of
             '-': ExecuteDoor(0, Data);
             'C': ExecuteDoor(3, Data);
             'D': ExecuteDoor(1, Data);
             'G': ExecuteDoor(2, Data);
           end;
      'Q': case Cmd[2] of
             'A': BatchAdd;
             'C': BatchClear;
             'D': BatchDelete;
             'L': BatchList;
           end;
      'F': case Cmd[2] of
             'A': ChangeFileArea(Data);
             'D': begin
                    ShowScreen('DOWNLOAD');
                    if (BatchCount > 0) and ReadYesNo(GetPrompt(85), True) then
                      DownloadBatch
                    else
                      DownloadFile;
                  end;
             'F': DownloadFileList(strUpper(Data));
             'G': FileGroupChange(strS2I(Data), True);
             'L': if ListFiles(1, strUpper(Data)) = 0 then ;
             'N': NewFileScan(UpCase(Data[1]));
             'P': SetFileScanDate;
             'S': FileSearch;
             'U': UploadFile;
             'V': ViewFile;
             'Z': ToggleFileNewScan;
             '1': MassUpload;
             '2': DirectoryEditor('');
             '3': if SendFile(Data) then ;
           end;
      'B': case Cmd[2] of
             'A': Add_BBS_List(strUpper(Data));
             'L': View_BBS_List(True, strUpper(Data));
             'S': View_BBS_List(False, strUpper(Data));
           end;
      'G': case Cmd[2] of
             'D': ShowScreen(Data);
             'E': Edit_User_Settings(strS2I(Data));
             'H', 'I': begin
                    if Cmd[2] = 'H' then begin
                      if BatchCount > 0 then begin
                        PromptInfo[1] := strI2S(BatchCount);
                        if ReadYesNo(GetPrompt(121), False) then DownloadBatch;
                      end;
                      ShowScreen('LOGOFF');
                    end;
                    SetEditorStatus('User logged off');
                    Halt(0);
                  end;
             'L': ShowLastCallers;
             'O': begin
                    PrevMenu := MenuName;
                    MenuName := Data;
                    ExecuteCommand := True;
                  end;
             'N': ShowOneLiners(Data);
             'P': PageForSysopChat(Pos('/F', strUpper(Data)) > 0);
             'R': if MenuStackPos > 0 then begin
                    PrevMenu := MenuName;
                    MenuName := MenuStack[MenuStackPos];
                    Dec(MenuStackPos);
                    ExecuteCommand := True;
                  end;
             'S': begin
                    PrevMenu := MenuName;
                    if MenuStackPos = 8 then begin
                      for A := 1 to 7 do
                        MenuStack[A + 1] := MenuStack[A];
                      Dec(MenuStackPos);
                    end;
                    Inc(MenuStackPos);
                    MenuStack[MenuStackPos] := MenuName;
                    MenuName := Data;
                    ExecuteCommand := True;
                  end;
             'T': WritePrompt(Data);
             'U': ShowUserList(strUpper(Data));
             'X': begin
                    Temp := MenuName;
                    ExecuteMPL(Data);
                    if Temp <> MenuName then ExecuteCommand := True;
                  end;
           end;
      'M': case Cmd[2] of
             'A': ChangeArea(Data);
             'C': CheckEMail;
             'G': MessageGroupChange(strS2I(Data), True);
             'N': MessageNewScan(strUpper(Data));
             'P': PostMessage(False, '');
             'R': if ReadMessages(UpCase(Data[1])) then ;
             'W': PostMessage(True, Data);
             'Z': ToggleNewScan(False);
           end;
      'O': case Cmd[2] of
             'C': begin
                    CurrentUser.Unknown250 := Byte(ReadYesNo(GetPrompt(228), False));
                    if SelectArchive then ;
                  end;
             'S': ToggleNewScan(True);
             'D': DownloadQWK;
             'U': UploadREP;
           end;
      'N': case Cmd[2] of
             'A': SetNodeAction(Data);
             'C': Node_Chat;
             'S': Send_Node_Message(3, Data, 0);
             'W': Show_Whos_Online;
           end;
      'T': case Cmd[2] of
             'D': Add_TimeBank;
             'W': Get_TimeBank;
           end;
      'V': case Cmd[2] of
             'A': Add_Booth;
             'R': Voting_Result(strS2I(Data));
             'V': Voting_Booth(False, strS2I(Data));
           end;
      'X': case Cmd[2] of
             'A': begin
                    ShowScreen('NEWUSER');
                    if ReadYesNo(GetPrompt(269), True) then begin
                      CreateNewUser;
                      User_Logon2;
                      MenuName := Config.MatrixMenu;
                      ExecuteCommand := True;
                    end;
                  end;
             'C': if GetMatrixUser then
                    if CheckACS(Config.MatrixACS) then begin
                      PromptInfo[1] := Config.MatrixPassword;
                      WritePrompt(GetPrompt(270));
                    end else
                      WritePrompt(GetPrompt(271));
             'L': if AskPassword(GetPrompt(272), 0, Config.MatrixPassword) then begin
                    Unknown0006 := True;
                    ExecuteCommand := True;
                  end;
             'P': if GetMatrixUser then PageForSysopChat(Pos('/F', strUpper(Data)) > 0);
           end;
      '*': if AskPassword('|CR|09Sysop Password: ', 0, Config.SysopPassword) then
             case Cmd[2] of
               '#': begin
                      Menu_Editor;
                      ExecuteCommand := True;
                    end;
               'A': Configuration_ArchiveEditor;
               'E': Configuration_EventEditor;
               'F': Configuration_FileBaseEditor;
               'G': Configuration_GroupEditor;
               'L': Configuration_SecurityEditor;
               'M': Configuration_MessageBaseEditor;
               'P': Configuration_ProtocolEditor;
               'S': Configuration_MainMenu;
               'U': Configuration_UserEditor(False, False);
               'V': Vote_Editor;
             end;
    end;
end;

{ Loads MenuName: 0 = not found, 1 = loaded, 2 = refused or a FIRSTCMD ran. }
{ Read the requested menu definition. }
function LoadMenu(A, B, C: Boolean): Byte;
var
  F: Text;  { Stream for Language.MenuPath }
  S: String;
  Buf: array[1..4096] of Char;  { I/O buffer }
begin
  LoadMenu := 0;
  Assign(F, Language.MenuPath + MenuName + '.mnu');
  {$I-} Reset(F); {$I+}
  if IOResult <> 0 then begin
    if not C then WriteMCI('|CR|14Menu not found, loading fallback.');
    Exit;
  end;
  SetTextBuf(F, Buf);
  if A then begin
    ReadLn(F, S);
    ReadLn(F, S);
    ReadLn(F, S);
    ReadLn(F, S);
    if not CheckACS(S) then begin
      Close(F);
      MenuName := PrevMenu;
      LoadMenu := 2;
      if not C then WriteMCI(GetPrompt(149));
      Exit;
    end;
    ReadLn(F, S);
    if S <> '' then
      if not AskPassword(GetPrompt(150), 0, S) then begin
        LoadMenu := 2;
        Close(F);
        MenuName := PrevMenu;
        Exit;
      end;
  end;
  Reset(F);
  ReadLn(F, Menu.Header);
  ReadLn(F, Menu.Prompt);
  ReadLn(F, Menu.DispCols);
  ReadLn(F, Menu.ACS);
  ReadLn(F, Menu.Password);
  ReadLn(F, Menu.DispFile);
  ReadLn(F, Menu.Fallback);
  ReadLn(F, Menu.MenuType);
  ReadLn(F, Menu.DoneX);
  ReadLn(F, Menu.DoneY);
  ReadLn(F, Menu.Global);
  if not C then CmdCount := 0;
  while (CmdCount < 50) and not Eof(F) do begin
    Inc(CmdCount);
    ReadLn(F, MenuCmd[CmdCount].Text);
    ReadLn(F, MenuCmd[CmdCount].Keys);
    ReadLn(F, MenuCmd[CmdCount].ACS);
    ReadLn(F, MenuCmd[CmdCount].Command);
    ReadLn(F, MenuCmd[CmdCount].Data);
    ReadLn(F, MenuCmd[CmdCount].X);
    ReadLn(F, MenuCmd[CmdCount].Y);
    ReadLn(F, MenuCmd[CmdCount].LText);
    ReadLn(F, MenuCmd[CmdCount].HText);
    if B and (MenuCmd[CmdCount].Keys = 'FIRSTCMD') then begin
      if CheckACS(MenuCmd[CmdCount].ACS) then
        if ExecuteCommand(MenuCmd[CmdCount].Command, MenuCmd[CmdCount].Data) then begin
          LoadMenu := 2;
          Close(F);
          Exit;
        end;
      Dec(CmdCount);
    end;
  end;
  Close(F);
  LoadMenu := 1;
end;

{ Menu input loop; C = only draw the current menu (editor preview). }
{ Run the menu command loop. }
procedure ExecuteMenu(A, B, C: Boolean);
var
  Keys: String[50];  { Accepted keystrokes }
  Done: Boolean;  { Loop exit flag }
  I: Byte;
  Reserved: Word; { Unused slot in the 1.05 stack frame. }
  SavedMenu: MenuRec;  { Saved menu }

  { Navigate choices with a highlight bar. }
  procedure LightBarMenu;
  type
    BarRec = record
      Keys: String[8];  { Accepted keystrokes }
      X, Y: Byte;  { Screen column, Screen row }
      LText, HText: String[79];  { Normal menu label, Highlighted menu label }
    end;
  var
    I: Byte;
    Ch: Char;  { Input character }
    Cur: Byte;  { Current selection }
    Count: Byte;  { Number of entries }
    Bar: array[1..50] of BarRec;  { Argument to AnsiGotoXY }
  begin
    Count := 0;
    for I := 1 to CmdCount do
      if (MenuCmd[I].Keys <> 'EVERY') and (MenuCmd[I].LText <> '') and (MenuCmd[I].HText <> '') then begin
        Inc(Count);
        Bar[Count].Keys := MenuCmd[I].Keys;
        Bar[Count].X := MenuCmd[I].X;
        Bar[Count].Y := MenuCmd[I].Y;
        Bar[Count].LText := MenuCmd[I].LText;
        Bar[Count].HText := MenuCmd[I].HText;
      end;
    ShowScreen(Menu.DispFile);
    for I := 1 to Count do begin
      AnsiGotoXY(Bar[I].X, Bar[I].Y);
      WritePrompt(Bar[I].LText);
    end;
    Cur := 1;
    AllowArrow := True;
    repeat
      AnsiGotoXY(Bar[Cur].X, Bar[Cur].Y);
      WritePrompt(Bar[Cur].HText);
      Ch := BBSReadKey;
      case Ch of
        #13: begin
               for I := 1 to CmdCount do
                 if (MenuCmd[I].Keys = Bar[Cur].Keys) and CheckACS(MenuCmd[I].ACS) then begin
                   AnsiGotoXY(Menu.DoneX, Menu.DoneY);
                   if C then Exit;
                   if ExecuteCommand(MenuCmd[I].Command, MenuCmd[I].Data) then Done := True;
                 end;
               Exit;
             end;
        #72, #75: begin
               AnsiGotoXY(Bar[Cur].X, Bar[Cur].Y);
               WritePrompt(Bar[Cur].LText);
               if Cur = 1 then Cur := Count else Dec(Cur);
             end;
        #80, #77: begin
               AnsiGotoXY(Bar[Cur].X, Bar[Cur].Y);
               WritePrompt(Bar[Cur].LText);
               if Cur = Count then Cur := 1 else Inc(Cur);
             end;
      else
        if Pos(UpCase(Ch), Keys) > 0 then begin
          for I := 1 to CmdCount do
            if (UpCase(Ch) = MenuCmd[I].Keys) and CheckACS(MenuCmd[I].ACS) then begin
              AnsiGotoXY(Menu.DoneX, Menu.DoneY);
              if C then Exit;
              if ExecuteCommand(MenuCmd[I].Command, MenuCmd[I].Data) then Done := True;
            end;
          Exit;
        end;
      end;
    until Done;
  end;

  { Render the current menu. }
  procedure GenericMenu;
  var
    Width: Byte;  { Argument to strPadR }
    I: Byte;
    Count: Byte;  { Number of entries }
    Str: String[8];
    Ch: Char;  { Input character }
    Found: Boolean;  { Match located }
  begin
    ShowScreen(Menu.DispFile);
    if MenuListing then begin
      case Menu.DispCols of
        1: Width := 79;
        2: Width := 39;
        3: Width := 26;
      end;
      WriteMCI(Menu.Header);
      Count := 0;
      for I := 1 to CmdCount do
        if (MenuCmd[I].Text <> '') and (MenuCmd[I].Keys <> 'EVERY') and CheckACS(MenuCmd[I].ACS) then begin
          Inc(Count);
          if Width <> 79 then
            WritePrompt(strPadR(MenuCmd[I].Text, Width
              + (Length(MenuCmd[I].Text) - strMCILen(MenuCmd[I].Text)), ' '))
          else
            WritePrompt(MenuCmd[I].Text);
          while WhereX < Width do PutChar(' ');
          if Count mod Menu.DispCols = 0 then WriteLine('');
        end;
      if Count mod Menu.DispCols <> 0 then WriteLine('');
    end;
    if Menu.Prompt <> '' then WritePrompt(Menu.Prompt);
    Count := 0;
    Str := ReadChoice(Keys + #13, False);
    if Str = '/' then begin
      PutChar(Str[1]);
      repeat
        Ch := UpCase(BBSReadKey);
        case Ch of
          #8: if Length(Str) > 0 then begin
                Dec(Str[0]);
                Backspace(1, True);
              end;
          #13: begin
                 WriteLine(Ch);
                 Exit;
               end;
          #32..#126: begin
                 Found := False;
                 for I := 1 to CmdCount do
                   if Pos(Str + Ch, MenuCmd[I].Keys) > 0 then begin
                     if not Found then begin
                       Str := Str + Ch;
                       Found := True;
                       PutChar(Ch);
                     end;
                     if (Str = MenuCmd[I].Keys) and CheckACS(MenuCmd[I].ACS) then begin
                       if C then Exit;
                       if Count = 0 then WriteLine('');
                       Count := I;
                       if ExecuteCommand(MenuCmd[I].Command, MenuCmd[I].Data) then ;
                       Done := True;
                     end;
                   end;
                 if Done then Exit;
               end;
        end;
      until Length(Str) = 8;
      WriteLine('');
      Exit;
    end;
    if Str[1] > ' ' then WriteLine(Str) else WriteLine('');
    for I := 1 to CmdCount do
      if (((Str = #27) and (MenuCmd[I].Keys = 'ESCAPE')) or ((Str = #13) and (MenuCmd[I].Keys = 'ENTER')) or
        (Str = MenuCmd[I].Keys)) and CheckACS(MenuCmd[I].ACS) then
        if ExecuteCommand(MenuCmd[I].Command, MenuCmd[I].Data) then begin
          Done := True;
          Exit;
        end;
  end;

begin
  if C then begin
    Keys := #13;
    if (Menu.MenuType = 1) and (Graphics = 1) then begin
      LightBarMenu;
      AnsiGotoXY(Menu.DoneX, Menu.DoneY);
      AllowArrow := False;
    end else
      GenericMenu;
    Exit;
  end;
  repeat
    case LoadMenu(True, True, False) of
      0: begin
           if not A then Exit;
           if MenuName = Config.DefFallMenu then begin
             WriteMCI('|CRError Loading ' + MenuName + '.MNU.');
             SetEditorStatus('Error Loading Menu: ' + MenuName);
             Halt(1);
           end;
           if (Menu.Fallback <> '') and (MenuName <> Menu.Fallback) then
             MenuName := Menu.Fallback
           else
             MenuName := Config.DefFallMenu;
           Exit;
         end;
      1: Break;
      2: Exit;
    end;
  until False;
  if B and (Menu.Global = 1) then begin
    Keys := MenuName;
    SavedMenu := Menu;
    MenuName := 'GLOBAL';
    if LoadMenu(True, True, True) = 0 then ;
    MenuName := Keys;
    Menu := SavedMenu;
  end;
  repeat
    Done := False;
    SetNodeAction(GetPrompt(346));
    CheckNodeMessages;
    Keys := '';
    for I := 1 to CmdCount do
      if CheckACS(MenuCmd[I].ACS) then
        if MenuCmd[I].Keys = 'EVERY' then begin
          if ExecuteCommand(MenuCmd[I].Command, MenuCmd[I].Data) then Exit;
        end else
        if MenuCmd[I].Keys = 'ESCAPE' then
          Keys := Keys + #27
        else
          Keys := Keys + MenuCmd[I].Keys[1];
    if (Menu.MenuType = 1) and (Graphics = 1) then LightBarMenu else GenericMenu;
  until Done;
end;

end.
