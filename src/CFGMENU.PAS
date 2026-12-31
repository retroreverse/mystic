{ Menu command configuration. }
unit CFGMENU;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Menu_Editor;

implementation

uses Dos, MCommon, MStrings, Records, BBSMenu, BBSUser;

{ Edit menu commands. }
procedure Menu_Editor;
var
  OldMenu: String[8];  { Saved menu }
  OldLang: LanguageRec;  { Saved lang }
  Dir: SearchRec;  { Directory path }
  Count: Byte;  { Number of entries }

  { Edit menu commands. }
  procedure EditMenu;
  var
    A, B: Byte;
  begin
    Prompt('Menu to Edit: ');
    MenuName := ReadInput(8, 8, 12, '');
    if LoadMenu(False, False, False) = 1 then begin
      repeat
        WriteMCI('|CL|14Menu Command List|CR|03');
        WriteMCI('|15## Hot-Key  Cmd Text                   ## Hot-Key  Cmd Text');
        WriteMCI('|09-- -------- --- ---------------------  -- -------- --- ---------------------|03');
        for A := 1 to CmdCount do begin
          Prompt(strPadR(strI2S(A), 3, ' ') + strPadR(MenuCmd[A].Keys, 9, ' ') +
                 strPadR(MenuCmd[A].Command, 4, ' ') + strPadR(MenuCmd[A].Text, 21, ' ') + '  ');
          if (A = CmdCount) or (A mod 2 = 0) then WriteLine('');
        end;
        WritePrompt('|CR|09(E)dit, (I)nsert, (D)elete, (F)lags, (V)iew, (Q)uit: ');
        case ReadChoice('EIDFVQ', True) of
          'D': begin
            Prompt('Delete which? ');
            A := strS2I(ReadInput(2, 2, 11, ''));
            if (A > 0) and (A <= CmdCount) then begin
              for B := A to CmdCount do
                MenuCmd[B] := MenuCmd[B + 1];
              Dec(CmdCount);
            end;
          end;
          'I': if CmdCount < 50 then begin
            Prompt('Insert before which (1-' + strI2S(CmdCount + 1) + '): ');
            A := strS2I(ReadInput(2, 2, 11, ''));
            if (A > 0) and (A <= CmdCount + 1) then begin
              Inc(CmdCount);
              for B := CmdCount downto A + 1 do
                MenuCmd[B] := MenuCmd[B - 1];
              MenuCmd[A].Text := '[XXX] New Command';
              MenuCmd[A].Keys := 'XXX';
              MenuCmd[A].ACS := '';
              MenuCmd[A].Command := '';
              MenuCmd[A].X := 0;
              MenuCmd[A].Y := 0;
              MenuCmd[A].LText := '';
              MenuCmd[A].HText := '';
            end;
          end;
          'F': repeat
            WriteMCI('|CL|14Menu Flags (' + MenuName + ')|CR|03');
            WriteLine('A. Menu Header   : ' + strPadR(Menu.Header, 59, ' '));
            WriteLine('B. Menu Prompt   : ' + strPadR(Menu.Prompt, 59, ' '));
            WriteLine('C. Display Cols  : ' + strI2S(Menu.DispCols));
            WriteLine('D. ACS           : ' + Menu.ACS);
            WriteLine('E. Password      : ' + Menu.Password);
            WriteLine('F. Display File  : ' + Menu.DispFile);
            WriteLine('G. Fallback Menu : ' + Menu.Fallback);
            WriteLine('H. Lightbar Menu : ' + YesNo(Menu.MenuType = 1));
            WriteLine('I. Finish X/Y    : ' + strPadR(strI2S(Menu.DoneX), 3, ' ') + strI2S(Menu.DoneY));
            WriteLine('J. Use Global MNU: ' + YesNo(Menu.Global = 1));
            WritePrompt('|CR|09(V)iew or (Q)uit: ');
            case ReadChoice('ABCDEFGHIJQV', True) of
              'A': Menu.Header := EditInput(20, 3, 60, 255, 11, Menu.Header);
              'B': Menu.Prompt := EditInput(20, 4, 60, 255, 11, Menu.Prompt);
              'C': begin
                Menu.DispCols := strS2I(EditInput(20, 5, 1, 1, 12, strI2S(Menu.DispCols)));
                if Menu.DispCols < 1 then Menu.DispCols := 1;
                if Menu.DispCols > 3 then Menu.DispCols := 3;
              end;
              'D': Menu.ACS := EditInput(20, 6, 20, 20, 11, Menu.ACS);
              'E': Menu.Password := EditInput(20, 7, 15, 15, 12, Menu.Password);
              'F': Menu.DispFile := EditInput(20, 8, 8, 8, 12, Menu.DispFile);
              'G': Menu.Fallback := EditInput(20, 9, 8, 8, 12, Menu.Fallback);
              'H': if Menu.MenuType = 1 then Dec(Menu.MenuType) else Menu.MenuType := 1;
              'I': begin
                Menu.DoneX := strS2I(EditInput(20, 11, 2, 2, 12, strI2S(Menu.DoneX)));
                Menu.DoneY := strS2I(EditInput(23, 11, 2, 2, 12, strI2S(Menu.DoneY)));
              end;
              'J': if Menu.Global = 1 then Dec(Menu.Global) else Menu.Global := 1;
              'Q': Break;
              'V': ExecuteMenu(False, False, True);
            end;
          until False;
          'E': begin
            Prompt('Edit which? ');
            A := strS2I(ReadInput(2, 2, 11, ''));
            if (A > 0) and (A <= CmdCount) then
              repeat
                WriteMCI('|CL|14Menu command ' + strI2S(A) + ' of ' + strI2S(CmdCount) + '|CR|03');
                WriteLine('A. Text    : ' + MenuCmd[A].Text);
                WriteLine('B. Keys    : ' + MenuCmd[A].Keys);
                WriteLine('C. ACS     : ' + MenuCmd[A].ACS);
                WriteLine('D. Command : ' + MenuCmd[A].Command);
                WriteLine('E. Data    : ' + MenuCmd[A].Data);
                WriteMCI('|CRF. Lightbar X/Y  : ' + strPadR(strI2S(MenuCmd[A].X), 3, ' ')
                  + strI2S(MenuCmd[A].Y));
                WriteLine('G. Lightbar Text : ' + MenuCmd[A].LText);
                WriteLine('H. Lightbar High : ' + MenuCmd[A].HText);
                WritePrompt('|CR|09([) Previous, (]) Next, (Q)uit: ');
                case ReadChoice('[]ABCDEFGHQ', True) of
                  '[': if A > 1 then Dec(A);
                  ']': if A < CmdCount then Inc(A);
                  'A': MenuCmd[A].Text := EditInput(14, 3, 60, 79, 11, MenuCmd[A].Text);
                  'B': MenuCmd[A].Keys := EditInput(14, 4, 8, 8, 12, MenuCmd[A].Keys);
                  'C': MenuCmd[A].ACS := EditInput(14, 5, 20, 20, 11, MenuCmd[A].ACS);
                  'D': repeat
                    WritePrompt('|09Menu Command (?/List): ');
                    MenuCmd[A].Command := ReadInput(2, 2, 12, '');
                    if MenuCmd[A].Command = '?' then
                      ShowScreen('MENUCMDS')
                    else
                      Break;
                  until False;
                  'E': MenuCmd[A].Data := EditInput(14, 7, 60, 79, 11, MenuCmd[A].Data);
                  'F': begin
                    MenuCmd[A].X := strS2I(EditInput(20, 9, 2, 2, 12, strI2S(MenuCmd[A].X)));
                    MenuCmd[A].Y := strS2I(EditInput(23, 9, 2, 2, 12, strI2S(MenuCmd[A].Y)));
                  end;
                  'G': MenuCmd[A].LText := EditInput(20, 10, 59, 79, 11, MenuCmd[A].LText);
                  'H': MenuCmd[A].HText := EditInput(20, 11, 59, 79, 11, MenuCmd[A].HText);
                  'Q': Break;
                end;
              until False;
          end;
          'Q': Break;
          'V': ExecuteMenu(False, False, True);
        end;
      until False;

      WriteMCI('|14Saving...');
      Assign(MenuFile, Language.MenuPath + MenuName + '.mnu');
      Rewrite(MenuFile);
      WriteLn(MenuFile, Menu.Header);
      WriteLn(MenuFile, Menu.Prompt);
      WriteLn(MenuFile, Menu.DispCols);
      WriteLn(MenuFile, Menu.ACS);
      WriteLn(MenuFile, Menu.Password);
      WriteLn(MenuFile, Menu.DispFile);
      WriteLn(MenuFile, Menu.Fallback);
      WriteLn(MenuFile, Menu.MenuType);
      WriteLn(MenuFile, Menu.DoneX);
      WriteLn(MenuFile, Menu.DoneY);
      WriteLn(MenuFile, Menu.Global);
      for A := 1 to CmdCount do begin
        WriteLn(MenuFile, MenuCmd[A].Text);
        WriteLn(MenuFile, MenuCmd[A].Keys);
        WriteLn(MenuFile, MenuCmd[A].ACS);
        WriteLn(MenuFile, MenuCmd[A].Command);
        WriteLn(MenuFile, MenuCmd[A].Data);
        WriteLn(MenuFile, MenuCmd[A].X);
        WriteLn(MenuFile, MenuCmd[A].Y);
        WriteLn(MenuFile, MenuCmd[A].LText);
        WriteLn(MenuFile, MenuCmd[A].HText);
      end;
      Close(MenuFile);
    end;
  end;

{$I+}
begin
  OldMenu := MenuName;
  OldLang := Language;
  SetEditorStatus('*MENU EDITOR*');
  WritePrompt('|CL');
  GetLanguage;
  repeat
    WriteMCI('|CL|14Menu Editor (Language: ' + Language.Desc + ')|CR');
    WriteMCI('|08Directory of ' + Language.MenuPath + '*.MNU|CR|03');
    Count := 0;
    FindFirst(Language.MenuPath + '*.MNU', Archive, Dir);
    while DosError = 0 do begin
      Inc(Count);
      Prompt(strPadR(Dir.Name, 18, ' '));
      FindNext(Dir);
      if (Count = 4) or (DosError <> 0) then begin
        WriteLine('');
        Count := 0;
      end;
    end;
    WritePrompt('|CR|09(E)dit, (I)nsert, (D)elete, (Q)uit? ');
    case ReadChoice('EIDQ', True) of
      'E': EditMenu;
      'I': begin
        Prompt('Menu Name: ');
        MenuName := ReadInput(8, 8, 12, '');
        if MenuName <> '' then begin
          Assign(MenuFile, Language.MenuPath + MenuName + '.MNU');
          {$I-} Reset(MenuFile); {$I+}
          if IOResult = 0 then
            WriteLine('Menu already exists')
          else begin
            Rewrite(MenuFile);
            WriteLn(MenuFile, 'New Menu');
            WriteLn(MenuFile, 'Command: ');
            WriteLn(MenuFile, '2');
            WriteLn(MenuFile, '');
            WriteLn(MenuFile, '');
            WriteLn(MenuFile, '');
            WriteLn(MenuFile, 'MAIN');
            WriteLn(MenuFile, '0');
            WriteLn(MenuFile, '0');
            WriteLn(MenuFile, '1');
            Close(MenuFile);
          end;
        end;
      end;
      'D': begin
        Prompt('Menu to delete: ');
        MenuName := ReadInput(8, 8, 12, '');
        if not FileErase(Language.MenuPath + MenuName + '.MNU') then ;
      end;
      'Q': Break;
    end;
  until False;
  MenuName := OldMenu;
  Language := OldLang;
  Close(PromptFile);
  Assign(PromptFile, Config.DataPath + Language.FileName + '.LNG');
  Reset(PromptFile);
end;

end.
