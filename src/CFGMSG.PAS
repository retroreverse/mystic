{ Message area configuration. }
unit CFGMSG;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_MessageBaseEditor;

implementation

uses MCommon, MStrings, Records;

{ Edit message areas. }
procedure Configuration_MessageBaseEditor;
var
  Pick, Dest: Word;  { Menu selection, Destination address }
begin
  SetEditorStatus('*MBASE EDITOR*');
  repeat
    AllowPause := True;
    WriteMCI('|CL|14Message Base Editor|CR|CR|09###  Name|$D37 Type      Format|CR---  |$D40- -------   ------');
    Reset(MBaseFile);
    while not Eof(MBaseFile) do begin
      Read(MBaseFile, MBase);
      WriteMCI('|15' + strPadR(strI2S(FilePos(MBaseFile) - 1), 3, ' ') + '  |14|$R41|MB|10' +
               MsgNetType[MBase.NetType] + '  ' + MsgFormatStr[MBase.BaseFormat]);
      if (PausePosition = CurrentUser.ScreenLength) and AllowPause then
        case MorePrompt of
          'N': Break;
          'C': AllowPause := False;
        end;
    end;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (M)ove, (Q)uit? ');
    case ReadChoice('DIEMQ', True) of
      'D': begin
        WritePrompt('Delete which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(MBaseFile)) then begin
          Seek(MBaseFile, Pick);
          Read(MBaseFile, MBase);
          if FileErase(Config.MsgsPath + MBase.FileName + '.JHR') then ;
          if FileErase(Config.MsgsPath + MBase.FileName + '.JLR') then ;
          if FileErase(Config.MsgsPath + MBase.FileName + '.JDT') then ;
          if FileErase(Config.MsgsPath + MBase.FileName + '.JDX') then ;
          if FileErase(Config.MsgsPath + MBase.FileName + '.SQD') then ;
          if FileErase(Config.MsgsPath + MBase.FileName + '.SQI') then ;
          if FileErase(Config.MsgsPath + MBase.FileName + '.SQL') then ;
          RecordDelete(MBaseFile, Pick + 1, SizeOf(MBase));
        end;
      end;
      'I': begin
        WritePrompt('Insert before? (1-' + strI2S(FileSize(MBaseFile)) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(MBaseFile)) then begin
          RecordInsert(MBaseFile, Pick, SizeOf(MBaseFile));
          Dest := Pick + 1;
          Reset(MBaseFile);
          while not Eof(MBaseFile) do begin
            Read(MBaseFile, MBase);
            if Dest = MBase.Index then begin
              Inc(Dest);
              Reset(MBaseFile);
            end;
          end;
          MBase.Name := 'New Message Base';
          MBase.QWKName := 'New Messages';
          MBase.FileName := 'NEW';
          MBase.Path := Config.MsgsPath;
          MBase.BaseFormat := 0;
          MBase.NetType := 0;
          MBase.ListACS := 's255';
          MBase.ReadACS := 's255';
          MBase.PostACS := 's255';
          MBase.SysopACS := 's255';
          MBase.Index := Dest;
          MBase.NetAddr := 1;
          MBase.Origin := Config.Origin;
          MBase.UseReal := False;
          MBase.ColQuote := Config.ColorQuote;
          MBase.ColText := Config.ColorText;
          MBase.ColTear := Config.ColorTear;
          MBase.ColOrigin := Config.ColorOrigin;
          MBase.DefNScan := True;
          MBase.DefQScan := True;
          Seek(MBaseFile, Pick);
          Write(MBaseFile, MBase);
        end;
      end;
      'E': begin
        WritePrompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick >= 0) and (Pick < FileSize(MBaseFile)) then begin
          Seek(MBaseFile, Pick);
          Read(MBaseFile, MBase);
          repeat
            WriteMCI('|CL|14Message Base ' + strI2S(FilePos(MBaseFile) - 1) + ' of ' +
                     strI2S(FileSize(MBaseFile) - 1) + '|CR|03');
            WriteLine('A. Name         : ' + MBase.Name);
            WriteLine('B. QWK Name     : ' + MBase.QWKName);
            WriteLine('C. Filename     : ' + MBase.FileName);
            WriteLine('D. Storage Path : ' + MBase.Path);
            Prompt('E. Post Type    : ');
            if MBase.PostType = 0 then Prompt('Public ') else Prompt('Private');
            WriteLine(strRep(' ', 23) + 'Y. Base Format  : ' + MsgFormatStr[MBase.BaseFormat]);
            WritePrompt('|CRF. List ACS     : ' + strPadR(MBase.ListACS, 30, ' '));
            WritePrompt('O. Quote Color  : ');
            WriteColor(MBase.ColQuote);
            WriteMCI('XX> Quote|03|16');
            Prompt('G. Read ACS     : ' + strPadR(MBase.ReadACS, 30, ' '));
            WritePrompt('P. Text Color   : ');
            WriteColor(MBase.ColText);
            WriteMCI('Text|03|16');
            Prompt('H. Post ACS     : ' + strPadR(MBase.PostACS, 30, ' '));
            WritePrompt('R. Tear Color   : ');
            WriteColor(MBase.ColTear);
            WriteMCI('--- Tear|03|16');
            Prompt('I. Sysop ACS    : ' + strPadR(MBase.SysopACS, 30, ' '));
            WritePrompt('S. Origin Color : ');
            WriteColor(MBase.ColOrigin);
            WriteMCI('* Origin:|03|16');
            Prompt('J. Password     : ' + strPadR(MBase.Password, 30, ' '));
            WriteLine('T. Header File  : ' + MBase.Header);
            WriteLine('K. Base Type    : ' + MsgNetType[MBase.NetType]);
            WriteLine('L. Net Address  : ' + strAddr2Str(Config.NetAddress[MBase.NetAddr]));
            WriteLine('M. Origin line  : ' + MBase.Origin);
            WriteLine('N. Use Realnames: ' + YesNo(MBase.UseReal));
            WriteMCI('|CRU. Default New Scan: ' + strPadR(YesNo(MBase.DefNScan), 27, ' ') +
                     'W. Max Messages : ' + strI2S(MBase.MaxMsgs));
            WriteLine('V. Default QWK Scan: ' + strPadR(YesNo(MBase.DefQScan), 27, ' ') +
                      'X. Max Msg Age  : ' + strI2S(MBase.MaxAge) + ' days');
            WritePrompt('|CR|09([) Prev, (]) Next, (Q)uit: ');
            case ReadChoice('[]ABCDEFGHIJKLMNOPQRSTUVWXY', True) of
              '[': if FilePos(MBaseFile) > 1 then begin
                Seek(MBaseFile, FilePos(MBaseFile) - 1);
                Write(MBaseFile, MBase);
                Seek(MBaseFile, FilePos(MBaseFile) - 2);
                Read(MBaseFile, MBase);
              end;
              ']': if FilePos(MBaseFile) < FileSize(MBaseFile) then begin
                Seek(MBaseFile, FilePos(MBaseFile) - 1);
                Write(MBaseFile, MBase);
                Read(MBaseFile, MBase);
              end;
              'A': MBase.Name := EditInput(19, 3, 40, 40, 11, MBase.Name);
              'B': MBase.QWKName := EditInput(19, 4, 13, 13, 11, MBase.QWKName);
              'C': MBase.FileName := EditInput(19, 5, 8, 8, 12, MBase.FileName);
              'D': MBase.Path := DirSlash(EditInput(19, 6, 39, 39, 12, MBase.Path));
              'E': if MBase.PostType = 0 then Inc(MBase.PostType) else Dec(MBase.PostType);
              'F': MBase.ListACS := EditInput(19, 9, 20, 20, 11, MBase.ListACS);
              'G': MBase.ReadACS := EditInput(19, 10, 20, 20, 11, MBase.ReadACS);
              'H': MBase.PostACS := EditInput(19, 11, 20, 20, 11, MBase.PostACS);
              'I': MBase.SysopACS := EditInput(19, 12, 20, 20, 11, MBase.SysopACS);
              'J': MBase.Password := EditInput(19, 13, 15, 15, 12, MBase.Password);
              'K': if MBase.NetType < 3 then Inc(MBase.NetType) else MBase.NetType := 0;
              'L': begin
                WriteMCI('|03');
                for Pick := 1 to 20 do begin
                  Prompt(strPadR(strI2S(Pick) + '.', 5, ' ')
                    + strPadR(strAddr2Str(Config.NetAddress[Pick]), 30, ' '));
                  if Pick mod 2 = 0 then WriteLine('');
                end;
                WritePrompt('|CR|09Address: ');
                Pick := strS2I(ReadInput(2, 2, 12, ''));
                if (Pick > 0) and (Pick < 21) then MBase.NetAddr := Pick;
              end;
              'M': MBase.Origin := EditInput(19, 16, 50, 50, 11, MBase.Origin);
              'N': MBase.UseReal := not MBase.UseReal;
              'O': MBase.ColQuote := EditColor(MBase.ColQuote);
              'P': MBase.ColText := EditColor(MBase.ColText);
              'R': MBase.ColTear := EditColor(MBase.ColTear);
              'S': MBase.ColOrigin := EditColor(MBase.ColOrigin);
              'T': MBase.Header := EditInput(67, 13, 8, 8, 12, MBase.Header);
              'U': MBase.DefNScan := not MBase.DefNScan;
              'V': MBase.DefQScan := not MBase.DefQScan;
              'W': MBase.MaxMsgs := strS2I(EditInput(67, 19, 5, 5, 12, strI2S(MBase.MaxMsgs)));
              'X': MBase.MaxAge := strS2I(EditInput(67, 20, 5, 5, 12, strI2S(MBase.MaxAge)));
              'Y': if MBase.BaseFormat = 0 then Inc(MBase.BaseFormat) else MBase.BaseFormat := 0;
              'Q': Break;
            end;
          until False;
          Seek(MBaseFile, FilePos(MBaseFile) - 1);
          Write(MBaseFile, MBase);
        end;
      end;
      'M': begin
        Prompt('Move which? ');
        Pick := strS2I(ReadInput(3, 3, 12, ''));
        Prompt('Move before? (1-' + strI2S(FileSize(MBaseFile)) + '): ');
        Dest := strS2I(ReadInput(3, 3, 12, ''));
        if (Pick > 0) and (Pick <= FileSize(MBaseFile)) and (Dest > 0) and
           (Dest <= FileSize(MBaseFile)) then begin
          Seek(MBaseFile, Pick);
          Read(MBaseFile, MBase);
          RecordInsert(MBaseFile, Dest + 1, SizeOf(MBase));
          Write(MBaseFile, MBase);
          if Pick > Dest then Inc(Pick);
          RecordDelete(MBaseFile, Pick + 1, SizeOf(MBase));
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(MBaseFile);
end;

end.
