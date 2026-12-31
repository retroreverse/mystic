{ User account editor. }
unit CFGUSER;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_UserEditor(LocalEdit, OneUser: Boolean);

implementation

uses MCommon, MStrings, Records, Screens, BBSMenu, BBSGen;

{ Edit user accounts. }
procedure Configuration_UserEditor(LocalEdit, OneUser: Boolean);
var
  SavedLocal: Boolean;  { Saved LocalMode }
  Ch: Char;  { Input character }
  Image: ^ScreenImage;  { Argument to SaveScreen }
  Num: LongInt;  { Entry number }
  Search: String[30];  { Search text }
begin
  Reset(UserFile);
  if Eof(UserFile) then begin
    Close(UserFile);
    Exit;
  end;

  SetEditorStatus('*USER EDIT*');
  InUserEdit := True;

  if LocalEdit then begin
    New(Image);
    SaveScreen(Image^);
    SavedLocal := LocalMode;
    LocalMode := True;
    TempUser := CurrentUser;
  end;

  if not OneUser then Read(UserFile, TempUser);

  repeat
    WritePrompt('|CL|14User Editor');
    if not OneUser then
      Prompt(': ' + strI2S(FilePos(UserFile)) + ' of ' + strI2S(FileSize(UserFile)));
    if LocalEdit then
      WriteMCI(' |12(Local Display Only)')
    else
      WriteLine('');
    WriteMCI('|08|$D79'#196);
    WriteMCI('|03A. Real Name    ' + strPadR(TempUser.RealName, 33, ' ') + 'M. Start Menu  '
      + TempUser.StartMenu);
    WriteLine('B. Handle       ' + strPadR(TempUser.Handle, 33, ' ') + 'N. Language    ' + TempUser.Language);
    WriteLine('C. Address      ' + strPadR(TempUser.Address, 33, ' ') + 'O. Date Type   '
      + DateTypeStr[TempUser.DateOrder]);
    Prompt('D. City/State   ' + strPadR(TempUser.City, 33, ' ') + 'P. Msg Editor  ');
    case TempUser.EditType of
      0: WriteLine('Line');
      1: WriteLine('Full');
      2: WriteLine('Ask');
    end;
    WriteLine('E. Zip Code     ' + strPadR(TempUser.ZipCode, 33, ' ') + 'R. Time Left   '
      + strI2S(TempUser.TimeLeft));
    WriteLine('F. Home Phone   ' + strPadR(TempUser.HomePhone, 33, ' ') + 'S. Time Bank   '
      + strI2S(TempUser.TimeBank));
    Prompt('G. Data Phone   ' + strPadR(TempUser.DataPhone, 33, ' ') + 'T. FList Type  ');
    case TempUser.FileList of
      0: WriteLine('Normal');
      1: WriteLine('Lightbar');
    end;
    WriteMCI('H. Birthdate    ' + strPadR(DateJulian2Str(TempUser.Birthday, 0), 32, ' ') + '|12(!) Status:');
    WriteMCI('|03I. Gender       ' + strPadR(TempUser.Gender, 36, ' ') + 'Locked Out    : '
      + YesNo(ufLockedOut in TempUser.Status));
    WriteLine('J. Password     ' + strPadR(TempUser.Password, 36, ' ') + 'Ignore Ratios : '
      + YesNo(ufNoRatio in TempUser.Status));
    WriteLine('K. Security     ' + strPadR(strI2S(TempUser.Security), 36, ' ') + 'Deleted       : '
      + YesNo(ufDeleted in TempUser.Status));
    Prompt('L. Flags        ');
    for Ch := 'A' to 'Z' do
      if Ch in TempUser.Flags then PutChar(Ch) else PutChar('-');
    WritePrompt('|$D10 No Delete     : ' + YesNo(ufNoKill in TempUser.Status));
    WriteMCI('|CR|CR|10(1)|08|$D24'#196'|10(2)|08|$D23'#196'|10(3)|08|$D23'#196'|03');
    WriteLine('Calls        ' + strPadR(strI2S(TempUser.Calls), 14, ' ') + 'First Call  '
      + strPadR(DateDos2Str(TempUser.FirstOn, 0), 14, ' ') + 'Msg Posts   ' + strI2S(TempUser.Posts));
    WriteLine('Calls Today  ' + strPadR(strI2S(TempUser.CallsToday), 14, ' ') + 'Last Call   '
      + strPadR(DateDos2Str(TempUser.LastOn, 0), 14, ' ') + 'Sent Email  ' + strI2S(TempUser.Emails));
    WriteLine('Downloads    ' + strPadR(strI2S(TempUser.DLs), 14, ' ') + 'Download K  '
      + strPadR(strI2S(TempUser.DLk), 14, ' ') + 'Uploads     ' + strI2S(TempUser.ULs));
    WriteLine('DLs Today    ' + strPadR(strI2S(TempUser.DLsToday), 14, ' ') + 'DLk Today   '
      + strPadR(strI2S(TempUser.DLkToday), 14, ' ') + 'Upload KB   ' + strI2S(TempUser.ULk));
    WriteMCI('|08' + strRep(#196, 79));
    WritePrompt('|09([) Prev, (]) Next, (U)pgrade, (*) Search, (Q)uit: ');

    case ReadChoice('123ABCDEFGHIJKLMNOPQRSTU[]!*', True) of
      '!': begin
             Prompt('(D)elete, (I)gnore Ratios, (L)ockOut, (N)oKill, (Q)uit: ');
             case ReadChoice('DILNQ', True) of
               'D': if ufDeleted in TempUser.Status then
                      TempUser.Status := TempUser.Status - [ufDeleted]
                    else
                      TempUser.Status := TempUser.Status + [ufDeleted];
               'I': if ufNoRatio in TempUser.Status then
                      TempUser.Status := TempUser.Status - [ufNoRatio]
                    else
                      TempUser.Status := TempUser.Status + [ufNoRatio];
               'L': if ufLockedOut in TempUser.Status then
                      TempUser.Status := TempUser.Status - [ufLockedOut]
                    else
                      TempUser.Status := TempUser.Status + [ufLockedOut];
               'N': if ufNoKill in TempUser.Status then
                      TempUser.Status := TempUser.Status - [ufNoKill]
                    else
                      TempUser.Status := TempUser.Status + [ufNoKill];
             end;
           end;
      'A': TempUser.RealName  := EditInput(17, 3, 30, 30, 18, TempUser.RealName);
      'B': TempUser.Handle    := EditInput(17, 4, 30, 30, 18, TempUser.Handle);
      'C': TempUser.Address   := EditInput(17, 5, 30, 30, 18, TempUser.Address);
      'D': TempUser.City      := EditInput(17, 6, 25, 25, 18, TempUser.City);
      'E': TempUser.ZipCode   := EditInput(17, 7, 9, 9, 12, TempUser.ZipCode);
      'F': TempUser.HomePhone := EditInput(17, 8, 15, 15, 12, TempUser.HomePhone);
      'G': TempUser.DataPhone := EditInput(17, 9, 15, 15, 12, TempUser.DataPhone);
      'H': TempUser.Birthday  := DateStr2Julian(EditInput(17, 10, 8, 8, 15,
        DateJulian2Str(TempUser.Birthday, 0)));
      'I': if TempUser.Gender = 'M' then TempUser.Gender := 'F' else TempUser.Gender := 'M';
      'J': TempUser.Password  := EditInput(17, 12, 15, 15, 12, TempUser.Password);
      'K': begin
             TempUser.Security := strS2I(EditInput(17, 13, 3, 3, 12, strI2S(TempUser.Security)));
             if (TempUser.Security > 255) or (TempUser.Security < 0) then TempUser.Security := 0;
           end;
      'L': repeat
             WritePrompt('Toggle: [');
             for Ch := 'A' to 'Z' do
               if Ch in TempUser.Flags then PutChar(Ch) else PutChar('-');
             WritePrompt('] (Enter=Done): ');
             Ch := ReadChoice('ABCDEFGHIJKLMNOPQRSTUVWXYZ'#13, True);
             if Ch = #13 then Break;
             if Ch in TempUser.Flags then
               TempUser.Flags := TempUser.Flags - [Ch]
             else
               TempUser.Flags := TempUser.Flags + [Ch];
           until False;
      'M': TempUser.StartMenu := EditInput(65, 3, 8, 8, 12, TempUser.StartMenu);
      'N': TempUser.Language  := EditInput(65, 4, 8, 8, 12, TempUser.Language);
      'O': if TempUser.DateOrder < 3 then Inc(TempUser.DateOrder) else TempUser.DateOrder := 1;
      'P': if TempUser.EditType < 2 then Inc(TempUser.EditType) else TempUser.EditType := 0;
      'Q': Break;
      'R': TempUser.TimeLeft := strS2I(EditInput(65, 7, 3, 3, 12, strI2S(TempUser.TimeLeft)));
      'S': TempUser.TimeBank := strS2I(EditInput(65, 8, 3, 3, 12, strI2S(TempUser.TimeBank)));
      'T': if TempUser.FileList = 0 then Inc(TempUser.FileList) else Dec(TempUser.FileList);
      'U': begin
             WritePrompt('|CR|09Upgrade to level (0-255): ');
             Num := strS2I(ReadInput(3, 3, 12, strI2S(TempUser.Security)));
             Upgrade_User_Level(False, TempUser, Num);
           end;
      '1': begin
             TempUser.Calls      := strS2I(EditInput(14, 17, 5, 5, 12, strI2S(TempUser.Calls)));
             TempUser.CallsToday := strS2I(EditInput(14, 18, 5, 5, 12, strI2S(TempUser.CallsToday)));
             TempUser.DLs        := strS2I(EditInput(14, 19, 5, 5, 12, strI2S(TempUser.DLs)));
             TempUser.DLsToday   := strS2I(EditInput(14, 20, 5, 5, 12, strI2S(TempUser.DLsToday)));
           end;
      '2': begin
             TempUser.FirstOn  := DateStr2Dos(EditInput(40, 17, 8, 8, 15, DateDos2Str(TempUser.FirstOn, 0)));
             TempUser.LastOn   := DateStr2Dos(EditInput(40, 18, 8, 8, 15, DateDos2Str(TempUser.LastOn, 0)));
             TempUser.DLk      := strS2I(EditInput(40, 19, 10, 10, 12, strI2S(TempUser.DLk)));
             TempUser.DLkToday := strS2I(EditInput(40, 20, 10, 10, 12, strI2S(TempUser.DLkToday)));
           end;
      '3': begin
             TempUser.Posts  := strS2I(EditInput(66, 17, 10, 10, 12, strI2S(TempUser.Posts)));
             TempUser.Emails := strS2I(EditInput(66, 18, 10, 10, 12, strI2S(TempUser.Emails)));
             TempUser.ULs    := strS2I(EditInput(66, 19, 10, 10, 12, strI2S(TempUser.ULs)));
             TempUser.ULk    := strS2I(EditInput(66, 20, 10, 10, 12, strI2S(TempUser.ULk)));
           end;
      '[': if not OneUser and (FilePos(UserFile) > 1) then begin
             Seek(UserFile, FilePos(UserFile) - 1);
             Write(UserFile, TempUser);
             Seek(UserFile, FilePos(UserFile) - 2);
             Read(UserFile, TempUser);
           end;
      ']': if not OneUser and not Eof(UserFile) then begin
             Seek(UserFile, FilePos(UserFile) - 1);
             Write(UserFile, TempUser);
             Read(UserFile, TempUser);
           end;
      '*': if not OneUser then begin
             WritePrompt('Search for user: ');
             Search := ReadInput(30, 30, 12, '');
             Num := FilePos(UserFile) - 1;
             Seek(UserFile, Num);
             Write(UserFile, TempUser);
             Reset(UserFile);
             while not Eof(UserFile) do begin
               Read(UserFile, TempUser);
               if (strUpper(TempUser.Handle) = Search) or (strUpper(TempUser.RealName) = Search) then begin
                 Num := FilePos(UserFile) - 1;
                 Break;
               end;
             end;
             Seek(UserFile, Num);
             Read(UserFile, TempUser);
           end;
    end;
  until False;

  if not OneUser then begin
    Seek(UserFile, FilePos(UserFile) - 1);
    Write(UserFile, TempUser);
  end;

  if LocalEdit then begin
    LocalMode := SavedLocal;
    CurrentUser := TempUser;
    RestoreScreen(Image^);
    Dispose(Image);
    SetTimeLeft(TempUser.TimeLeft);
    UpdateStatusLine(StatusPointer, '');
  end;

  Close(UserFile);
  InUserEdit := False;
end;

end.
