{ Scheduled event configuration. }
unit CFGEVENT;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_EventEditor;

implementation

uses MCommon, MStrings;

{ Edit scheduled events. }
procedure Configuration_EventEditor;
var
  Pick, Minute: Integer;  { Menu selection, Clock fields }
begin
  SetEditorStatus('*EVENT EDITOR*');
  Assign(EventFile, Config.DataPath + 'EVENTS.DAT');
  Reset(EventFile);
  repeat
    WriteMCI('|CL|14Event Editor|CR|CR|09###  Name|CR---  ------------------------------  -----|14');
    Reset(EventFile);
    while not EOF(EventFile) do begin
      Read(EventFile, Event);
      if Event.Active then PutChar('+') else PutChar('-');
      WriteMCI('|15' + strPadR(strI2S(FilePos(EventFile)), 4, ' ') + '|14' +
               strPadR(Event.Name, 32, ' ') + strZero(Event.ExecTime div 60) +
               ':' + strZero(Event.ExecTime mod 60));
    end;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (Q)uit? ');
    case ReadChoice('DIEQ', True) of
      'D': begin
        Prompt('Delete which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        RecordDelete(EventFile, Pick, SizeOf(Event));
      end;
      'I': begin
        Prompt('Insert before? (1-' + strI2S(FileSize(EventFile) + 1) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(EventFile) + 1) then begin
          RecordInsert(EventFile, Pick, SizeOf(Event));
          Event.Active := False;
          Event.Name := 'New Event';
          Event.ErrLevel := 0;
          Event.ExecTime := 0;
          Event.Warning := 0;
          Event.LastRan := 0;
          Event.Offhook := False;
          Event.Node := 0;
          Write(EventFile, Event);
        end;
      end;
      'E': begin
        Prompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(EventFile)) then begin
          Seek(EventFile, Pick - 1);
          Read(EventFile, Event);
          repeat
            WriteMCI('|CL|14Event ' + strI2S(FilePos(EventFile)) +
                     ' of ' + strI2S(FileSize(EventFile)) + '|CR|03');
            WriteLine('!. Active         : ' + YesNo(Event.Active));
            WriteLine('A. Description    : ' + Event.Name);
            WriteLine('B. Forced         : ' + YesNo(Event.Forced));
            WriteLine('C. Errorlevel     : ' + strI2S(Event.ErrLevel));
            Prompt('D. Execution Time : ');
            Pick := Event.ExecTime div 60;
            Minute := Event.ExecTime mod 60;
            WriteLine(strZero(Pick) + ':' + strZero(Minute));
            WriteLine('E. Busy Warning   : ' + strI2S(Event.Warning));
            WriteLine('F. Last Ran on    : ' + DateDos2Str(Event.LastRan, 0));
            WriteLine('G. Offhook Modem  : ' + YesNo(Event.Offhook));
            Prompt('H. Node Number    : ');
            if Event.Node = 0 then WriteLine('All') else WriteLine(strI2S(Event.Node));
            WritePrompt('|CR|09Command (Q/Quit): ');
            case ReadChoice('[]!ABCDEFGHQ', True) of
              '[': if FilePos(EventFile) > 1 then begin
                Seek(EventFile, FilePos(EventFile) - 1);
                Write(EventFile, Event);
                Seek(EventFile, FilePos(EventFile) - 2);
                Read(EventFile, Event);
              end;
              ']': if FilePos(EventFile) < FileSize(EventFile) then begin
                Seek(EventFile, FilePos(EventFile) - 1);
                Write(EventFile, Event);
                Read(EventFile, Event);
              end;
              '!': Event.Active := not Event.Active;
              'A': Event.Name := EditInput(21, 4, 30, 30, 11, Event.Name);
              'B': Event.Forced := not Event.Forced;
              'C': Event.ErrLevel := strS2I(EditInput(21, 6, 3, 3, 12, strI2S(Event.ErrLevel)));
              'D': begin
                Pick := strS2I(EditInput(21, 7, 2, 2, 12, ''));
                Minute := strS2I(EditInput(24, 7, 2, 2, 12, ''));
                if (Pick > -1) and (Pick < 24) and (Minute >= 0) and (Minute < 60) then
                  Event.ExecTime := Pick * 60 + Minute;
              end;
              'E': Event.Warning := strS2I(EditInput(21, 8, 2, 2, 12, strI2S(Event.Warning)));
              'F': Event.LastRan := DateStr2Dos(EditInput(21, 9, 8, 8, 15, DateDos2Str(Event.LastRan, 0)));
              'G': Event.Offhook := not Event.Offhook;
              'H': Event.Node := strS2I(EditInput(21, 11, 3, 3, 12, strI2S(Event.Node)));
              'Q': Break;
            end;
          until False;
          Seek(EventFile, FilePos(EventFile) - 1);
          Write(EventFile, Event);
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(EventFile);
  ScheduleEvents;
end;

end.
