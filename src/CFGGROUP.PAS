{ File and message group configuration. }
unit CFGGROUP;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure EditFileGroups;
procedure EditMessageGroups;
procedure Configuration_GroupEditor;

implementation

uses MCommon, MStrings;

{ Edit file groups. }
procedure EditFileGroups;
var
  Pick: Integer;  { Menu selection }
  Scratch: Integer; { Reserved local slot in the 1.05 stack frame. }
begin
  Reset(FileGroupFile);
  repeat
    WriteMCI('|CL|14File Group Editor|CR|CR|09###  Name|CR---  ------------------------------');
    Reset(FileGroupFile);
    while not EOF(FileGroupFile) do begin
      Read(FileGroupFile, FileGroup);
      WriteMCI('|15' + strPadR(strI2S(FilePos(FileGroupFile)), 5, ' ') + '|14|FG');
    end;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (Q)uit? ');
    case ReadChoice('DIEQ', True) of
      'D': begin
        Prompt('Delete which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        RecordDelete(FileGroupFile, Pick, SizeOf(FileGroup));
      end;
      'I': begin
        Prompt('Insert before which? (1-' + strI2S(FileSize(FileGroupFile) + 1) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(FileGroupFile) + 1) then begin
          RecordInsert(FileGroupFile, Pick, SizeOf(FileGroup));
          FileGroup.Name := '';
          FileGroup.ACS := 's255';
          Write(FileGroupFile, FileGroup);
        end;
      end;
      'E': begin
        Prompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(FileGroupFile)) then begin
          Seek(FileGroupFile, Pick - 1);
          Read(FileGroupFile, FileGroup);
          repeat
            WriteMCI('|CL|14File Group ' + strI2S(FilePos(FileGroupFile)) +
                     ' of ' + strI2S(FileSize(FileGroupFile)) + '|CR|03');
          WriteLine('A. Name : ' + FileGroup.Name);
          WriteLine('B. ACS  : ' + FileGroup.ACS);
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('ABQ', True) of
            'A': FileGroup.Name := EditInput(11, 3, 30, 30, 11, FileGroup.Name);
            'B': FileGroup.ACS := EditInput(11, 4, 20, 20, 11, FileGroup.ACS);
            'Q': Break;
            end;
          until False;
          Seek(FileGroupFile, FilePos(FileGroupFile) - 1);
          Write(FileGroupFile, FileGroup);
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(FileGroupFile);
end;
{ Edit message groups. }
procedure EditMessageGroups;
var
  Pick: Integer;  { Menu selection }
  Scratch: Integer; { Reserved local slot in the 1.05 stack frame. }
begin
  Reset(MessageGroupFile);
  repeat
    WriteMCI('|CL|14Message Group Editor|CR|CR|09###  Name|CR---  ------------------------------');
    Reset(MessageGroupFile);
    while not EOF(MessageGroupFile) do begin
      Read(MessageGroupFile, MessageGroup);
      WriteMCI('|15' + strPadR(strI2S(FilePos(MessageGroupFile)), 5, ' ') + '|14|MG');
    end;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (Q)uit? ');
    case ReadChoice('DIEQ', True) of
      'D': begin
        Prompt('Delete which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        RecordDelete(MessageGroupFile, Pick, SizeOf(MessageGroup));
      end;
      'I': begin
        Prompt('Insert before? (1-' + strI2S(FileSize(MessageGroupFile) + 1) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(MessageGroupFile) + 1) then begin
          RecordInsert(MessageGroupFile, Pick, SizeOf(MessageGroup));
          MessageGroup.Name := '';
          MessageGroup.ACS := 's255';
          Write(MessageGroupFile, MessageGroup);
        end;
      end;
      'E': begin
        Prompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(MessageGroupFile)) then begin
          Seek(MessageGroupFile, Pick - 1);
          Read(MessageGroupFile, MessageGroup);
          repeat
            WriteMCI('|CL|14Group ' + strI2S(FilePos(MessageGroupFile)) +
                     ' of ' + strI2S(FileSize(MessageGroupFile)) + '|CR|03');
          WriteLine('A. Name : ' + MessageGroup.Name);
          WriteLine('B. ACS  : ' + MessageGroup.ACS);
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('ABQ', True) of
            'A': MessageGroup.Name := EditInput(11, 3, 30, 30, 11, MessageGroup.Name);
            'B': MessageGroup.ACS := EditInput(11, 4, 20, 20, 11, MessageGroup.ACS);
            'Q': Break;
            end;
          until False;
          Seek(MessageGroupFile, FilePos(MessageGroupFile) - 1);
          Write(MessageGroupFile, MessageGroup);
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(MessageGroupFile);
end;

{ Edit file and message groups. }
procedure Configuration_GroupEditor;
var
  Scratch: array[1..2] of Integer; { Reserved local slots in the 1.05 stack frame. }
begin
  SetEditorStatus('*GROUP EDITOR*');
  WritePrompt('|CL|09Edit (M)essage, or (F)ile Groups? ');
  case ReadChoice('MF', True) of
    'M': EditMessageGroups;
    'F': EditFileGroups;
  end;
end;

end.
