{ Archive command configuration. }
unit CFGARC;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_ArchiveEditor;

implementation

uses MCommon, MStrings;

{ Edit archiver commands. }
procedure Configuration_ArchiveEditor;
var
  Pick: Integer;  { Menu selection }
  Scratch: Integer; { Reserved local slot in the 1.05 stack frame. }
begin
  SetEditorStatus('*ARC EDITOR*');
  Reset(ArchiveFile);
  repeat
    WriteMCI('|CL|14Archive Editor|CR|CR|09###  Ext  Name|CR---  ---  --------------------');
    Reset(ArchiveFile);
    while not EOF(ArchiveFile) do begin
      Read(ArchiveFile, Arc);
      WriteMCI('|15' + strPadR(strI2S(FilePos(ArchiveFile)), 5, ' ') + '|11' +
               strPadR(Arc.Ext, 5, ' ') + '|14' + Arc.Desc);
    end;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (Q)uit? ');
    case ReadChoice('DIEQ', True) of
      'D': begin
        Prompt('Delete which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        RecordDelete(ArchiveFile, Pick, SizeOf(Arc));
      end;
      'I': begin
        Prompt('Insert before which? (1-' + strI2S(FileSize(ArchiveFile) + 1) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(ArchiveFile) + 1) then begin
          RecordInsert(ArchiveFile, Pick, SizeOf(Arc));
          Arc.Desc := '';
          Arc.Ext := '';
          Arc.Pack := '';
          Arc.Unpack := '';
          Arc.View := '';
          Write(ArchiveFile, Arc);
        end;
      end;
      'E': begin
        Prompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(ArchiveFile)) then begin
          Seek(ArchiveFile, Pick - 1);
          Read(ArchiveFile, Arc);
          repeat
            WriteMCI('|CL|14Archive ' + strI2S(FilePos(ArchiveFile)) +
                     ' of ' + strI2S(FileSize(ArchiveFile)) + '|CR|03');
          WriteLine('A. Name      : ' + Arc.Desc);
          WriteLine('B. Extension : ' + Arc.Ext);
          WriteLine('C. Pack Cmd  : ' + Arc.Pack);
          WriteLine('D. Unpack Cmd: ' + Arc.Unpack);
          WriteLine('E. View Cmd  : ' + Arc.View);
            WritePrompt('|CR|09Command (Q/Quit): ');
            case ReadChoice('ABCDEQ', True) of
            'A': Arc.Desc := EditInput(16, 3, 30, 30, 11, Arc.Desc);
            'B': Arc.Ext := EditInput(16, 4, 3, 3, 12, Arc.Ext);
            'C': Arc.Pack := EditInput(16, 5, 60, 60, 11, Arc.Pack);
            'D': Arc.Unpack := EditInput(16, 6, 60, 60, 11, Arc.Unpack);
            'E': Arc.View := EditInput(16, 7, 60, 60, 11, Arc.View);
              'Q': Break;
            end;
          until False;
          Seek(ArchiveFile, FilePos(ArchiveFile) - 1);
          Write(ArchiveFile, Arc);
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(ArchiveFile);
end;

end.
