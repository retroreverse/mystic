{ File area configuration. }
unit CFGFILE;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_FileBaseEditor;

implementation

uses MCommon, MStrings;

{ Edit file areas. }
procedure Configuration_FileBaseEditor;
var
  Pick, Dest: Integer;  { Menu selection, Destination address }
begin
  SetEditorStatus('*FBASE EDITOR*');
  Reset(FBaseFile);
  repeat
    AllowPause := True;
    WriteMCI('|CL|14File Base Editor|CR|CR|09###  Name|CR---  |$D40-');
    Reset(FBaseFile);
    while not EOF(FBaseFile) do begin
      Read(FBaseFile, FBase);
      WriteMCI('|15' + strPadR(strI2S(FilePos(FBaseFile)), 3, ' ') + '  |14|FB');
      if (PausePosition = CurrentUser.ScreenLength) and AllowPause then
        case MorePrompt of
          'N': Break;
          'C': AllowPause := False;
        end;
    end;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (M)ove, (Q)uit? ');
    case ReadChoice('DEIMQ', True) of
      'D': begin
        Prompt('Delete which base? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(FBaseFile)) then begin
          Seek(FBaseFile, Pick - 1);
          Read(FBaseFile, FBase);
          if FileErase(Config.DataPath + FBase.FileName + '.DIR') then ;
          if FileErase(Config.DataPath + FBase.FileName + '.DES') then ;
          if FileErase(Config.DataPath + FBase.FileName + '.SCN') then ;
          RecordDelete(FBaseFile, Pick, SizeOf(FBase));
        end;
      end;
      'I': begin
        Prompt('Insert before which? (1-' + strI2S(FileSize(FBaseFile) + 1) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(FBaseFile) + 1) then begin
          RecordInsert(FBaseFile, Pick, SizeOf(FBaseFile));
          FBase.Name := 'New File Base';
          FBase.FileName := 'NEW';
          FBase.DispFile := '';
          FBase.ListACS := 's255';
          FBase.SysopACS := 's255';
          FBase.ULACS := 's255';
          FBase.DLACS := 's255';
          FBase.Path := '';
          FBase.Password := '';
          FBase.ShowUL := True;
          FBase.IsCDROM := False;
          FBase.DefScan := True;
          Write(FBaseFile, FBase);
        end;
      end;
      'E': begin
        Prompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(FBaseFile)) then begin
          Seek(FBaseFile, Pick - 1);
          Read(FBaseFile, FBase);
          repeat
            WriteMCI('|CL|14File Base ' + strI2S(FilePos(FBaseFile)) + ' of ' +
                     strI2S(FileSize(FBaseFile)) + '|CR|03');
            WriteLine('A. Name             : ' + FBase.Name);
            WriteLine('B. Filename         : ' + FBase.FileName);
            WriteLine('C. Display File     : ' + FBase.DispFile);
            WriteLine('D. List ACS         : ' + FBase.ListACS);
            WriteLine('E. Sysop ACS        : ' + FBase.SysopACS);
            WriteLine('F. Upload ACS       : ' + FBase.ULACS);
            WriteLine('G. Download ACS     : ' + FBase.DLACS);
            WriteLine('H. Storage Path     : ' + FBase.Path);
            WriteLine('I. Password         : ' + FBase.Password);
            WriteLine('J. Show Uploader    : ' + YesNo(FBase.ShowUL));
            WriteLine('K. Default New Scan : ' + YesNo(FBase.DefScan));
            WriteLine('L. CD-ROM Area      : ' + YesNo(FBase.IsCDROM));
            WriteLine('M. All Files Free   : ' + YesNo(FBase.IsFree));
            WritePrompt('|CR|09([) Prev, (]) Next, (Q)uit: ');
            case ReadChoice('[]ABCDEFGHIJKLMQ', True) of
              '[': if FilePos(FBaseFile) > 1 then begin
                Seek(FBaseFile, FilePos(FBaseFile) - 1);
                Write(FBaseFile, FBase);
                Seek(FBaseFile, FilePos(FBaseFile) - 2);
                Read(FBaseFile, FBase);
              end;
              ']': if FilePos(FBaseFile) < FileSize(FBaseFile) then begin
                Seek(FBaseFile, FilePos(FBaseFile) - 1);
                Write(FBaseFile, FBase);
                Read(FBaseFile, FBase);
              end;
              'A': FBase.Name := EditInput(23, 3, 40, 40, 11, FBase.Name);
              'B': FBase.FileName := EditInput(23, 4, 8, 8, 12, FBase.FileName);
              'C': FBase.DispFile := EditInput(23, 5, 8, 8, 12, FBase.DispFile);
              'D': FBase.ListACS := EditInput(23, 6, 20, 20, 11, FBase.ListACS);
              'E': FBase.SysopACS := EditInput(23, 7, 20, 20, 11, FBase.SysopACS);
              'F': FBase.ULACS := EditInput(23, 8, 20, 20, 11, FBase.ULACS);
              'G': FBase.DLACS := EditInput(23, 9, 20, 20, 11, FBase.DLACS);
              'H': FBase.Path := DirSlash(EditInput(23, 10, 39, 39, 12, FBase.Path));
              'I': FBase.Password := EditInput(23, 11, 15, 15, 12, FBase.Password);
              'J': FBase.ShowUL := not FBase.ShowUL;
              'K': FBase.DefScan := not FBase.DefScan;
              'L': FBase.IsCDROM := not FBase.IsCDROM;
              'M': FBase.IsFree := not FBase.IsFree;
              'Q': Break;
            end;
          until False;
          Seek(FBaseFile, FilePos(FBaseFile) - 1);
          Write(FBaseFile, FBase);
        end;
      end;
      'M': begin
        Prompt('Move which? ');
        Pick := strS2I(ReadInput(3, 3, 12, ''));
        Prompt('Move before? (1-' + strI2S(FileSize(FBaseFile) + 1) + '): ');
        Dest := strS2I(ReadInput(3, 3, 12, ''));
        if (Pick > 0) and (Pick <= FileSize(FBaseFile)) and (Dest > 0) and
           (Dest <= FileSize(FBaseFile) + 1) then begin
          Seek(FBaseFile, Pick - 1);
          Read(FBaseFile, FBase);
          RecordInsert(FBaseFile, Dest, SizeOf(FBase));
          Write(FBaseFile, FBase);
          if Pick > Dest then Inc(Pick);
          RecordDelete(FBaseFile, Pick, SizeOf(FBase));
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(FBaseFile);
end;

end.
