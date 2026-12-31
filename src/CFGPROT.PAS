{ Transfer protocol configuration. }
unit CFGPROT;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_ProtocolEditor;

implementation

uses MCommon, MStrings;

{ Edit transfer protocols. }
procedure Configuration_ProtocolEditor;
var
  Pick: Integer;  { Menu selection }
  Scratch: Integer; { Reserved local slot in the 1.05 stack frame. }
begin
  SetEditorStatus('*PROT EDITOR*');
  Reset(ProtocolFile);
  repeat
    WriteMCI('|CL|14Protocol Editor|CR|CR|09##  Key  Description         |CR--  ---  --------------------');
    Reset(ProtocolFile);
    while not EOF(ProtocolFile) do begin
      Read(ProtocolFile, Prot);
      WriteMCI('|15' + strPadR(strI2S(FilePos(ProtocolFile)), 5, ' ') + '|11' +
               Prot.Key + '   |14' + Prot.Desc);
    end;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (Q)uit? ');
    case ReadChoice('DIEQ', True) of
      'D': begin
        Prompt('Delete which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        RecordDelete(ProtocolFile, Pick, SizeOf(Prot));
      end;
      'I': begin
        Prompt('Insert before which? (1-' + strI2S(FileSize(ProtocolFile) + 1) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(ProtocolFile) + 1) then begin
          RecordInsert(ProtocolFile, Pick, SizeOf(Prot));
          Prot.Key := '!';
          Prot.Desc := '<NEW>';
          Prot.RecvCmd := '';
          Prot.SendCmd := '';
          Write(ProtocolFile, Prot);
        end;
      end;
      'E': begin
        Prompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 1, ''));
        if (Pick > 0) and (Pick <= FileSize(ProtocolFile)) then begin
          Seek(ProtocolFile, Pick - 1);
          Read(ProtocolFile, Prot);
          repeat
            WriteMCI('|CL|14Protocol ' + strI2S(FilePos(ProtocolFile)) +
                     ' of ' + strI2S(FileSize(ProtocolFile)) + '|CR|03');
          WriteLine('A. Key        : ' + Prot.Key);
          WriteLine('B. Description: ' + Prot.Desc);
          WriteLine('C. Batch      : ' + YesNo(Prot.Batch));
          WriteLine('D. UL Command : ' + Prot.RecvCmd);
          WriteLine('E. DL Command : ' + Prot.SendCmd);
            WritePrompt('|CR|09Command (Q/Quit): ');
            case ReadChoice('ABCDEQ', True) of
            'A': begin
              Prompt('Key: ');
              Prot.Key := UpCase(BBSReadKey);
            end;
            'B': Prot.Desc := EditInput(17, 4, 20, 20, 11, Prot.Desc);
            'C': Prot.Batch := not Prot.Batch;
            'D': Prot.RecvCmd := EditInput(17, 6, 60, 60, 11, Prot.RecvCmd);
            'E': Prot.SendCmd := EditInput(17, 7, 60, 60, 11, Prot.SendCmd);
              'Q': Break;
            end;
          until False;
          Seek(ProtocolFile, FilePos(ProtocolFile) - 1);
          Write(ProtocolFile, Prot);
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(ProtocolFile);
end;

end.
