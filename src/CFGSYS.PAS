{ System configuration menu. }
unit CFGSYS;

{$F+,G+,S-,I-,B-,O+}

interface

procedure Configuration_MainMenu;

implementation

uses Records, MCommon, MStrings, CFGLang;

{ Edit system settings. }
procedure Configuration_MainMenu;
var
  Unused, Index, Minutes: Integer;  { Current entry number, Result of Config.ChatStart }
  Choice: String[2];  { Menu selection }
begin
  SetEditorStatus('*SYSTEM CONFIG*');
  repeat
    WriteMCI('|CL|14System Configuration|CR|03');
    WriteLine('A. System Paths');
    WriteLine('B. Modem/Node Settings');
    WriteLine('C. General Settings');
    WriteLine('D. File Area Settings');
    WriteLine('E. Message Area Settings');
    WriteLine('F. Network Settings');
    WriteLine('L. Language Editor');
    WriteLine('N. New User Settings');
    WritePrompt('|CR|09Command (Q/Quit): ');
    case ReadChoice('ABCDEFLNQ', True) of
      'L': Configuration_LanguageEditor;
      'A': begin
        repeat
          WriteMCI('|CL|14System Paths|CR|03');
          WriteMCI('A. System Path       : ' + Config.SystemPath);
          WriteMCI('B. Data Path         : ' + Config.DataPath);
          WriteMCI('C. Message Base Path : ' + Config.MsgsPath);
          WriteMCI('D. System Logs Path  : ' + Config.LogsPath);
          WriteMCI('E. Protocol Path     : ' + Config.ProtocolPath);
          WriteMCI('F. Archive Path      : ' + Config.ArchivePath);
          WriteMCI('G. Local QWK Path    : ' + Config.QWKPath);
          WriteMCI('H. File Attach Path  : ' + Config.AttachPath);
          WriteMCI('I. Script (MPE) Path : ' + Config.ScriptPath);
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('ABCDEFGHIQ', True) of
            'A': Config.SystemPath := DirSlash(EditInput(24, 3, 39, 39, 12, Config.SystemPath));
            'B': Config.DataPath := DirSlash(EditInput(24, 4, 39, 39, 12, Config.DataPath));
            'C': Config.MsgsPath := DirSlash(EditInput(24, 5, 39, 39, 12, Config.MsgsPath));
            'D': Config.LogsPath := DirSlash(EditInput(24, 6, 39, 39, 12, Config.LogsPath));
            'E': Config.ProtocolPath := DirSlash(EditInput(24, 7, 39, 39, 12, Config.ProtocolPath));
            'F': Config.ArchivePath := DirSlash(EditInput(24, 8, 39, 39, 12, Config.ArchivePath));
            'G': Config.QWKPath := DirSlash(EditInput(24, 9, 39, 39, 12, Config.QWKPath));
            'H': Config.AttachPath := DirSlash(EditInput(24, 10, 39, 39, 12, Config.AttachPath));
            'I': Config.ScriptPath := DirSlash(EditInput(24, 11, 39, 39, 12, Config.ScriptPath));
            'Q': Break;
          end;
        until False;
      end;
      'C': begin
        repeat
          WriteMCI('|CL|14General Settings|CR|03');
          WriteLine('A. BBS Name   : ' + Config.BBSName);
          WriteLine('B. Sysop Name : ' + Config.SysopName);
          WriteLine('C. System PW  : ' + Config.SystemPassword);
          WriteLine('D. Sysop PW   : ' + Config.SysopPassword);
          WriteMCI('|CRE. Default Start MNU  : ' +
                    strPadR(Config.DefStartMenu, 12, ' ') + '1. F1 Macro: ' +
                    strPadR(Config.F1Macro, 29, ' '));
          WriteLine('F. Default Fallback   : ' +
                    strPadR(Config.DefFallMenu, 12, ' ') + '2. F2 Macro: ' +
                    strPadR(Config.F2Macro, 29, ' '));
          WriteLine('G. Default Language   : ' +
                    strPadR(Config.DefLanguage, 12, ' ') + '3. F3 Macro: ' +
                    strPadR(Config.F3Macro, 29, ' '));
          WriteLine('H. Max # of Nodes     : ' +
                    strPadR(strI2S(Config.MaxNodes), 12, ' ') + '4. F4 Macro: ' +
                    strPadR(Config.F4Macro, 29, ' '));
          WriteLine('I. Screen Saver       : ' + strI2S(Config.ScreenSaver));
          WriteLine('J. Inactive Timeout   : ' + strI2S(Config.InactiveTimeout));
          Prompt('K. Chat Hours Start   : ');
          Index := Config.ChatStart div 60;
          Minutes := Config.ChatStart mod 60;
          WriteLine(strZero(Index) + ':' + strZero(Minutes));
          Prompt('L. Chat Hours End     : ');
          Index := Config.ChatEnd div 60;
          Minutes := Config.ChatEnd mod 60;
          WriteLine(strZero(Index) + ':' + strZero(Minutes));
          WriteLine('M. Allow Sysop E-mail : ' +
                    strPadR(YesNo(Config.ChatFeedback), 12, ' ') + 'N. Sysop Chat Logging : ' +
                    YesNo(Config.ChatLogging));
          Prompt('O. Login Terminal Mode: ');
          case Config.LoginTerminalMode of
            0: WriteLine('Ask');
            1: WriteLine('Detect');
            2: WriteLine('Detect/Ask');
          end;
          WriteLine('P. BBS List Editor ACS: ' + Config.BBSListEditorACS);
          WriteLine('R. Invisible Login ACS: ' + Config.InvisibleACS);
          Prompt('S. Status Line Type   : ');
          case Config.StatusLineType of
            0: WriteLine('2 line');
            1: WriteLine('1 line');
            2: WriteLine('None');
          end;
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('1234ABCDEFGHIJKLMNOPQRS', True) of
            '1': Config.F1Macro := EditInput(50, 8, 29, 80, 11, Config.F1Macro);
            '2': Config.F2Macro := EditInput(50, 9, 29, 80, 11, Config.F2Macro);
            '3': Config.F3Macro := EditInput(50, 10, 29, 80, 11, Config.F3Macro);
            '4': Config.F4Macro := EditInput(50, 11, 29, 80, 11, Config.F4Macro);
            'A': Config.BBSName := EditInput(17, 3, 30, 30, 11, Config.BBSName);
            'B': Config.SysopName := EditInput(17, 4, 30, 30, 11, Config.SysopName);
            'C': Config.SystemPassword := EditInput(17, 5, 15, 15, 12, Config.SystemPassword);
            'D': Config.SysopPassword := EditInput(17, 6, 15, 15, 12, Config.SysopPassword);
            'E': Config.DefStartMenu := EditInput(25, 8, 8, 8, 12, Config.DefStartMenu);
            'F': Config.DefFallMenu := EditInput(25, 9, 8, 8, 12, Config.DefFallMenu);
            'G': Config.DefLanguage := EditInput(25, 10, 8, 8, 12, Config.DefLanguage);
            'H': Config.MaxNodes := strS2I(EditInput(25, 11, 3, 3, 11, strI2S(Config.MaxNodes)));
            'I': Config.ScreenSaver := strS2I(EditInput(25, 12, 2, 2, 12, strI2S(Config.ScreenSaver)));
            'J': Config.InactiveTimeout := strS2I(EditInput(25, 13, 3, 3, 12, strI2S(Config.InactiveTimeout)));
            'K': begin
              Index := strS2I(EditInput(25, 14, 2, 2, 12, strI2S(Config.ChatStart div 60)));
              Minutes := strS2I(EditInput(28, 14, 2, 2, 12, strI2S(Config.ChatStart mod 60)));
              if (Index > -1) and (Index < 24) and (Minutes >= 0) and (Minutes < 60) then
                Config.ChatStart := Index * 60 + Minutes;
            end;
            'L': begin
              Index := strS2I(EditInput(25, 15, 2, 2, 12, strI2S(Config.ChatEnd div 60)));
              Minutes := strS2I(EditInput(28, 15, 2, 2, 12, strI2S(Config.ChatEnd mod 60)));
              if (Index > -1) and (Index < 24) and (Minutes >= 0) and (Minutes < 60) then
                Config.ChatEnd := Index * 60 + Minutes;
            end;
            'M': Config.ChatFeedback := not Config.ChatFeedback;
            'N': Config.ChatLogging := not Config.ChatLogging;
            'O': begin
              if Config.LoginTerminalMode < 2 then Inc(Config.LoginTerminalMode)
              else Config.LoginTerminalMode := 0;
            end;
            'P': Config.BBSListEditorACS := EditInput(25, 18, 20, 20, 11, Config.BBSListEditorACS);
            'Q': Break;
            'R': Config.InvisibleACS := EditInput(25, 19, 20, 20, 11, Config.InvisibleACS);
            'S': begin
              if Config.StatusLineType < 2 then Inc(Config.StatusLineType)
              else Config.StatusLineType := 0;
            end;
          end;
        until False;
      end;
      'B': begin
        repeat
          WriteMCI('|CL|14Node ' + strI2S(NodeNumber) + ' Settings|CR|03');
          WriteLine('A. Com Port     : ' +
                    strPadR(strI2S(Modem.ComPort), 23, ' ') + 'B. Baud Rate    : ' +
                    strI2S(Modem.BaudRate));
          WriteLine('C. RTS/CTS Flow : ' +
                    YesNo(Boolean(Modem.Unknown6)) + strRep(' ', 20) + 'D. XON/XOFF Flow: ' +
                    YesNo(Boolean(Modem.Unknown7)));
          WriteLine('E. Modem Init   : ' + Modem.InitStr);
          WriteLine('F. Modem Hangup : ' + Modem.HangupStr);
          WriteLine('G. Modem Offhook: ' + Modem.OffhookStr);
          WriteLine('H. Modem "OK"   : ' + Modem.OkStr);
          WriteLine('I. Modem "RING" : ' + Modem.RingStr);
          WriteMCI('J. Modem "ATA"  : ' +
                    strPadR(Modem.AnswerStr, 23, ' ') + 'K. Telnet Node  : ' +
                    YesNo(Boolean(Modem.Unknown5)) + '|CR');
          for Index := 1 to 18 do begin
            Prompt(strPadR(strI2S(Index) + '.', 4, ' ') +
                   strPadR(strI2S(Modem.Connect[Index].Baud), 7, ' ') + ': ' +
                   strPadR(Modem.Connect[Index].Result, 22, ' '));
            if Index mod 2 = 0 then WriteLine('');
          end;
          WritePrompt('|CR|09Command (Q/Quit): ');
          Choice := ReadInput(2, 2, 12, '');
          if Choice = 'A' then begin
            Modem.ComPort := strS2I(EditInput(19, 3, 2, 2, 12, strI2S(Modem.ComPort)));
          end
          else if Choice = 'B' then begin
            WriteMCI('|09|CR(A) 300      (B) 600      (C) 1200');
            WriteLine('(D) 2400     (E) 4800     (F) 9600');
            WriteLine('(G) 19200    (H) 38400');
            WritePrompt('|CRBaud: ');
            case ReadChoice('ABCDEFGH', True) of
              'A': Modem.BaudRate := 300;
              'B': Modem.BaudRate := 600;
              'C': Modem.BaudRate := 1200;
              'D': Modem.BaudRate := 2400;
              'E': Modem.BaudRate := 4800;
              'F': Modem.BaudRate := 9600;
              'G': Modem.BaudRate := 19200;
              'H': Modem.BaudRate := 38400;
            end;
          end
          else if Choice = 'C' then begin
            Boolean(Modem.Unknown6) := not Boolean(Modem.Unknown6);
          end
          else if Choice = 'D' then begin
            Boolean(Modem.Unknown7) := not Boolean(Modem.Unknown7);
          end
          else if Choice = 'E' then begin
            Modem.InitStr := EditInput(19, 5, 40, 40, 12, Modem.InitStr);
          end
          else if Choice = 'F' then begin
            Modem.HangupStr := EditInput(19, 6, 40, 40, 12, Modem.HangupStr);
          end
          else if Choice = 'G' then begin
            Modem.OffhookStr := EditInput(19, 7, 20, 20, 12, Modem.OffhookStr);
          end
          else if Choice = 'H' then begin
            Modem.OkStr := EditInput(19, 8, 20, 20, 12, Modem.OkStr);
          end
          else if Choice = 'I' then begin
            Modem.RingStr := EditInput(19, 9, 20, 20, 12, Modem.RingStr);
          end
          else if Choice = 'J' then begin
            Modem.AnswerStr := EditInput(19, 10, 20, 20, 12, Modem.AnswerStr);
          end
          else if Choice = 'K' then begin
            Boolean(Modem.Unknown5) := not Boolean(Modem.Unknown5);
          end
          else if Choice = 'Q' then begin
            Break;
          end
          else begin
            Index := strS2I(Choice);
            if (Index > 0) and (Index < 19) then begin
              Prompt('Rate  : ');
              Modem.Connect[Index].Baud := strS2I(ReadInput(6, 6, 12, strI2S(Modem.Connect[Index].Baud)));
              Prompt('Result: ');
              Modem.Connect[Index].Result := ReadInput(20, 20, 12, Modem.Connect[Index].Result);
            end;
          end;
        until False;
        Assign(ModemFile, Config.DataPath + 'NODE' + strI2S(NodeNumber) + '.DAT');
        Reset(ModemFile);
        Write(ModemFile, Modem);
        Close(ModemFile);
      end;
      'N': begin
        repeat
          WriteMCI('|CL|14New User Settings|CR|03');
          WriteLine('A. Allow New Users: ' +
                    strPadR(YesNo(Config.AllowNewUsers), 17, ' ') + 'P. Use Matrix Login: ' +
                    YesNo(Config.UseMatrix));
          WriteLine('B. New User PW    : ' +
                    strPadR(Config.NewUserPassword, 17, ' ') + 'R. Matrix Menu Name: ' +
                    Config.MatrixMenu);
          WriteLine('C. Security Level : ' +
                    strPadR(strI2S(Config.NewUserSecurity), 17, ' ') + 'S. Matrix Password : ' +
                    Config.MatrixPassword);
          WriteLine(strRep(' ', 37) + 'T. Matrix PW ACS   : ' + Config.MatrixACS);
          Prompt('D. Ask Alias      : ' + strPadR(YesNo(Config.AskAlias), 17, ' ') + 'U. Message Editor  : ');
          case Config.UserEditorType of
            0: WriteLine('Line');
            1: WriteLine('Full');
            2: WriteLine('Ask');
          end;
          WriteLine('E. Ask Real Name  : ' + YesNo(Config.AskRealName));
          Prompt('F. Ask Street     : ' + strPadR(YesNo(Config.AskStreet), 17, ' ') + 'X. User Name Format: ');
          case Config.UserNameFormat of
            0: WriteLine('As Typed');
            1: WriteLine('Uppercase');
            2: WriteLine('Lowercase');
            3: WriteLine('Proper');
          end;
          WriteLine('G. Ask City/State : ' + YesNo(Config.AskCityState));
          WriteLine('H. Ask Zip Code   : ' + YesNo(Config.AskZipCode));
          WriteLine('I. Ask Home Phone : ' + YesNo(Config.AskHomePhone));
          WriteLine('J. Ask Data Phone : ' + YesNo(Config.AskDataPhone));
          WriteLine('K. Ask Birthdate  : ' + YesNo(Config.AskBirthdate));
          WriteLine('L. Ask Gender     : ' + YesNo(Config.AskGender));
          WriteLine('M. Use USA Phone  : ' + YesNo(Config.UseUSAPhone));
          WriteLine('N. Date Format    : ' + DateTypeStr[Config.UserDateType]);
          Prompt('O. Language File  : ');
          if Config.AskLanguage then WriteLine('Ask')
          else WriteLine('Use Default');
          WriteLine('V. Sysop Feedback : ' + YesNo(Config.NewUserFeedback));
          Prompt('W. File List Type : ');
          case Config.UserFileList of
            0: WriteLine('Normal');
            1: WriteLine('Lightbar');
            2: WriteLine('Ask');
          end;
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('ABCDEFGHIJKLMNOPQRSTUVWX', True) of
            'A': Config.AllowNewUsers := not Config.AllowNewUsers;
            'B': Config.NewUserPassword := EditInput(21, 4, 15, 15, 12, Config.NewUserPassword);
            'C': begin
              Config.NewUserSecurity := strS2I(EditInput(21, 5, 3, 3, 11, strI2S(Config.NewUserSecurity)));
              if (Config.NewUserSecurity > 255) or (Config.NewUserSecurity < 0) then
                Config.NewUserSecurity := 0;
            end;
            'D': begin
              if Config.AskAlias and not Config.AskRealName then Config.AskRealName := True;
              Config.AskAlias := not Config.AskAlias;
            end;
            'E': begin
              if Config.AskRealName and not Config.AskAlias then Config.AskAlias := True;
              Config.AskRealName := not Config.AskRealName;
            end;
            'F': Config.AskStreet := not Config.AskStreet;
            'G': Config.AskCityState := not Config.AskCityState;
            'H': Config.AskZipCode := not Config.AskZipCode;
            'I': Config.AskHomePhone := not Config.AskHomePhone;
            'J': Config.AskDataPhone := not Config.AskDataPhone;
            'K': Config.AskBirthdate := not Config.AskBirthdate;
            'L': Config.AskGender := not Config.AskGender;
            'M': Config.UseUSAPhone := not Config.UseUSAPhone;
            'N': begin
              if Config.UserDateType < 4 then Inc(Config.UserDateType)
              else Config.UserDateType := 1;
            end;
            'Q': Break;
            'O': Config.AskLanguage := not Config.AskLanguage;
            'P': Config.UseMatrix := not Config.UseMatrix;
            'R': Config.MatrixMenu := EditInput(59, 4, 8, 8, 12, Config.MatrixMenu);
            'S': Config.MatrixPassword := EditInput(59, 5, 15, 15, 12, Config.MatrixPassword);
            'T': Config.MatrixACS := EditInput(59, 6, 20, 20, 11, Config.MatrixACS);
            'U': begin
              if Config.UserEditorType < 2 then Inc(Config.UserEditorType)
              else Config.UserEditorType := 0;
            end;
            'V': Config.NewUserFeedback := not Config.NewUserFeedback;
            'W': begin
              if Config.UserFileList > 1 then Config.UserFileList := 0
              else Inc(Config.UserFileList);
            end;
            'X': begin
              if Config.UserNameFormat > 2 then Config.UserNameFormat := 0
              else Inc(Config.UserNameFormat);
            end;
          end;
        until False;
      end;
      'D': begin
        repeat
          WriteMCI('|CL|14File Settings|CR|03');
          WriteLine('A. Compress area numbers : ' + YesNo(Config.FCompress));
          WriteLine('B. File area list columns: ' + strI2S(Config.FColumns));
          WriteMCI('|CRC. Import FILE_ID.DIZ    : ' + YesNo(Config.ImportDIZ));
          WriteLine('D. Max File Desc. Lines  : ' + strI2S(Config.MaxFileDesc));
          WriteLine('E. Auto-validate ACS     : ' + Config.ACSValidate);
          WriteLine('F. See unvalidated files : ' + Config.ACSSeeUnvalid);
          WriteLine('G. DL unvalidated files  : ' + Config.ACSDLUnvalid);
          WriteLine('H. See Failed Files      : ' + Config.ACSSeeFailed);
          WriteLine('I. DL Failed Files       : ' + Config.ACSDLFailed);
          WriteLine('J. Min UL Space (kb)     : ' + strI2S(Config.FreeUL));
          WriteLine('K. Min CD Copy Space (kb): ' + strI2S(Config.FreeCDROM));
          WriteLine('L. Redisplay File Header : ' + YesNo(Config.FShowHeader));
          WriteLine('M. Default Upload Base   : ' + strI2S(Config.UploadBase));
          WriteMCI('|CRN. Test uploaded files   : ' + YesNo(Config.TestUploads));
          WriteLine('O. Pass errorlevel       : ' + strI2S(Config.TestPassLevel));
          WriteLine('P. Test command line     : ' + Config.TestCmdLine);
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('ABCDEFGHIJKLMNOPQ', True) of
            'A': Config.FCompress := not Config.FCompress;
            'B': begin
              if Config.FColumns < 2 then Inc(Config.FColumns)
              else Config.FColumns := 1;
            end;
            'C': Config.ImportDIZ := not Config.ImportDIZ;
            'D': begin
              Config.MaxFileDesc := strS2I(EditInput(28, 7, 2, 2, 12, strI2S(Config.MaxFileDesc)));
              if Config.MaxFileDesc < 1 then Config.MaxFileDesc := 1;
            end;
            'E': Config.ACSValidate := EditInput(28, 8, 20, 20, 11, Config.ACSValidate);
            'F': Config.ACSSeeUnvalid := EditInput(28, 9, 20, 20, 11, Config.ACSSeeUnvalid);
            'G': Config.ACSDLUnvalid := EditInput(28, 10, 20, 20, 11, Config.ACSDLUnvalid);
            'H': Config.ACSSeeFailed := EditInput(28, 11, 20, 20, 11, Config.ACSSeeFailed);
            'I': Config.ACSDLFailed := EditInput(28, 12, 20, 20, 11, Config.ACSDLFailed);
            'J': Config.FreeUL := strS2I(EditInput(28, 13, 5, 5, 12, strI2S(Config.FreeUL)));
            'K': Config.FreeCDROM := strS2I(EditInput(28, 14, 5, 5, 12, strI2S(Config.FreeCDROM)));
            'L': Config.FShowHeader := not Config.FShowHeader;
            'M': Config.UploadBase := strS2I(EditInput(28, 16, 5, 5, 12, strI2S(Config.UploadBase)));
            'N': Config.TestUploads := not Config.TestUploads;
            'O': Config.TestPassLevel := strS2I(EditInput(28, 19, 3, 3, 12, strI2S(Config.TestPassLevel)));
            'P': Config.TestCmdLine := EditInput(28, 20, 50, 50, 12, Config.TestCmdLine);
            'Q': Break;
          end;
        until False;
      end;
      'E': begin
        repeat
          WriteMCI('|CL|14Message Base Settings|CR|03');
          WriteLine('A. Compress Area Numbers: ' + YesNo(Config.MCompress));
          WriteLine('B. Message Area List Col: ' + strI2S(Config.MColumns));
          WriteLine('C. Max Auto Sig Lines   : ' + strI2S(Config.MaxAutoSig));
          WriteLine('D. Redisplay msg header : ' + YesNo(Config.MShowHeader));
          WriteMCI('|CRE. QWK/REP filename     : ' + Config.QWKBBSID);
          WriteMCI('F. Welcome filename     : ' + Config.QWKWelcome);
          WriteMCI('G. News filename        : ' + Config.QWKNews);
          WriteMCI('H. Goodbye filename     : ' + Config.QWKGoodbye);
          WriteMCI('I. Default Archive      : ' + Config.QWKArchive);
          WriteLine('J. QWK Max Msgs/Base    : ' + strI2S(Config.QWKMaxBase));
          WriteLine('K. QWK Max Msgs/Packet  : ' + strI2S(Config.QWKMaxPacket));
          WritePrompt('|CRL. Quote Color      : ');
          WriteColor(Config.ColorQuote);
          WriteMCI('XX> Quote|03|16');
          Prompt('M. Text Color       : ');
          WriteColor(Config.ColorText);
          WriteMCI('Text|03|16');
          Prompt('N. Tear Line Color  : ');
          WriteColor(Config.ColorTear);
          WriteMCI('--- Tear|03|16');
          Prompt('O. Origin Line Color: ');
          WriteColor(Config.ColorOrigin);
          WriteMCI('* Origin:');
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('ABCDEFGHIJKLMNOQ', True) of
            'A': Config.MCompress := not Config.MCompress;
            'B': begin
              if Config.MColumns < 2 then Inc(Config.MColumns)
              else Config.MColumns := 1;
            end;
            'C': Config.MaxAutoSig := strS2I(EditInput(27, 5, 2, 2, 11, strI2S(Config.MaxAutoSig)));
            'D': Config.MShowHeader := not Config.MShowHeader;
            'E': Config.QWKBBSID := EditInput(27, 8, 8, 8, 12, Config.QWKBBSID);
            'F': Config.QWKWelcome := EditInput(27, 9, 8, 8, 12, Config.QWKWelcome);
            'G': Config.QWKNews := EditInput(27, 10, 8, 8, 12, Config.QWKNews);
            'H': Config.QWKGoodbye := EditInput(27, 11, 8, 8, 12, Config.QWKGoodbye);
            'I': Config.QWKArchive := EditInput(27, 12, 3, 3, 12, Config.QWKArchive);
            'J': Config.QWKMaxBase := strS2I(EditInput(27, 13, 4, 4, 12, strI2S(Config.QWKMaxBase)));
            'K': Config.QWKMaxPacket := strS2I(EditInput(27, 14, 4, 4, 12, strI2S(Config.QWKMaxPacket)));
            'L': Config.ColorQuote := EditColor(Config.ColorQuote);
            'M': Config.ColorText := EditColor(Config.ColorText);
            'N': Config.ColorTear := EditColor(Config.ColorTear);
            'O': Config.ColorOrigin := EditColor(Config.ColorOrigin);
            'Q': Break;
          end;
        until False;
      end;
      'F': begin
        repeat
          WriteMCI('|CL|14Network Settings|CR|03');
          for Index := 1 to 20 do begin
            Prompt(strPadR(strI2S(Index) + '.', 5, ' ') +
                   strPadR(strAddr2Str(Config.NetAddress[Index]), 30, ' '));
            if Index mod 2 = 0 then WriteLine('');
          end;
          WriteMCI('|CRA. Origin : ' + Config.Origin);
          WriteMCI('|CRB. Netmail Crash : ' + YesNo(Config.NetCrash));
          WriteLine('C. Netmail Hold  : ' + YesNo(Config.NetHold));
          WriteLine('D. Netmail Kill  : ' + YesNo(Config.NetKillsent));
          WritePrompt('|CR|09Command (Q/Quit): ');
          Choice := ReadInput(2, 2, 12, '');
          Index := strS2I(Choice);
          if (Index > 0) and (Index <= 20) then begin
            Prompt('Zone : ');
            Config.NetAddress[Index].Zone := strS2I(ReadInput(4, 4, 12, strI2S(Config.NetAddress[Index].Zone)));
            Prompt(' Net : ');
            Config.NetAddress[Index].Net := strS2I(ReadInput(4, 4, 12, strI2S(Config.NetAddress[Index].Net)));
            Prompt('Node : ');
            Config.NetAddress[Index].Node := strS2I(ReadInput(4, 4, 12, strI2S(Config.NetAddress[Index].Node)));
            Prompt('Point: ');
            Config.NetAddress[Index].Point := strS2I(ReadInput(4, 4, 12, strI2S(Config.NetAddress[Index].Point)));
          end else begin
            if Choice = 'A' then
              Config.Origin := EditInput(13, 14, 50, 50, 11, Config.Origin);
            if Choice = 'B' then Config.NetCrash := not Config.NetCrash;
            if Choice = 'C' then Config.NetHold := not Config.NetHold;
            if Choice = 'D' then Config.NetKillsent := not Config.NetKillsent;
            if Choice = 'Q' then Break;
          end;
        until False;
      end;
      'Q': Break;
    end;
  until False;

  Reset(ConfigFile);
  Write(ConfigFile, Config);
  Close(ConfigFile);
end;

end.
