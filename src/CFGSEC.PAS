{ Security level configuration. }
unit CFGSEC;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_SecurityEditor;

implementation

uses MCommon, MStrings, Records;

{ Edit security levels. }
procedure Configuration_SecurityEditor;
var
  Pick: Integer;  { Menu selection }
  Saved: SecurityRec;  { Access level settings }
  Flag: Char;  { Loop index }
begin
  SetEditorStatus('*LEVEL EDITOR*');
  Saved := Security;
  Reset(SecurityFile);
  Read(SecurityFile, Security);
  repeat
    WriteMCI('|CL|14Security Level ' + strI2S(FilePos(SecurityFile)) + ' of 255|CR|03');
    WriteLine('A. Description          : ' + Security.Desc);
    WriteLine('B. Time allowed/day     : ' + strI2S(Security.TimeLimit));
    WriteLine('C. Max calls/day        : ' + strI2S(Security.CallsPerDay));
    WriteLine('D. Max downloads/day    : ' + strI2S(Security.DownloadsPerDay));
    WriteLine('E. Max download K/day   : ' + strI2S(Security.DownloadKB));
    WriteLine('F. Max mins in time bank: ' + strI2S(Security.BankMinutes));
    Prompt('G. UL/DL ratio          : ');
    if Security.Ratio = 0 then WriteLine('Disabled')
    else WriteLine('1 UL for every ' + strI2S(Security.Ratio) + ' DLs');
    Prompt('H. UL/DL Kb ratio       : ');
    if Security.KBRatio = 0 then WriteLine('Disabled')
    else WriteLine('1 UL kb for every ' + strI2S(Security.KBRatio) + ' DL kb');
    WritePrompt('|CRI. Upgraded Access Flags: ');
    for Flag := 'A' to 'Z' do
      if Flag in Security.UpgradeFlags then PutChar(Flag) else PutChar('-');
    WriteMCI('|CRK. Hard AF Upgrade      : ' + YesNo(Security.HardUpgrade));
    WriteLine('L. Start Menu           : ' + Security.StartMenu);
    WritePrompt('|CR|09([) Previous, (]), Next, (J)ump, (Q)uit: ');
    case ReadChoice('[]ABCDEFGHIJKLQ', True) of
      '[': if FilePos(SecurityFile) > 1 then begin
        Seek(SecurityFile, FilePos(SecurityFile) - 1);
        Write(SecurityFile, Security);
        Seek(SecurityFile, FilePos(SecurityFile) - 2);
        Read(SecurityFile, Security);
      end;
      ']': if FilePos(SecurityFile) < 255 then begin
        Seek(SecurityFile, FilePos(SecurityFile) - 1);
        Write(SecurityFile, Security);
        Read(SecurityFile, Security);
      end;
      'A': Security.Desc := EditInput(27, 3, 30, 30, 11, Security.Desc);
      'B': Security.TimeLimit := strS2I(EditInput(27, 4, 3, 3, 12, strI2S(Security.TimeLimit)));
      'C': Security.CallsPerDay := strS2I(EditInput(27, 5, 4, 4, 11, strI2S(Security.CallsPerDay)));
      'D': Security.DownloadsPerDay := strS2I(EditInput(27, 6, 4, 4, 11, strI2S(Security.DownloadsPerDay)));
      'E': Security.DownloadKB := strS2I(EditInput(27, 7, 4, 4, 11, strI2S(Security.DownloadKB)));
      'F': Security.BankMinutes := strS2I(EditInput(27, 8, 4, 4, 11, strI2S(Security.BankMinutes)));
      'G': Security.Ratio := strS2I(EditInput(27, 9, 2, 2, 12, strI2S(Security.Ratio)));
      'H': Security.KBRatio := strS2I(EditInput(27, 10, 4, 4, 12, strI2S(Security.KBRatio)));
      'I': repeat
        WritePrompt('Toggle: [');
        for Flag := 'A' to 'Z' do
          if Flag in Security.UpgradeFlags then PutChar(Flag) else PutChar('-');
        WritePrompt('] (Enter=Done): ');
        Flag := ReadChoice('ABCDEFGHIJKLMNOPQRSTUVWXYZ'#13, True);
        if Flag = #13 then Break;
        if Flag in Security.UpgradeFlags then
          Security.UpgradeFlags := Security.UpgradeFlags - [Flag]
        else
          Security.UpgradeFlags := Security.UpgradeFlags + [Flag];
      until False;
      'K': Security.HardUpgrade := not Security.HardUpgrade;
      'L': Security.StartMenu := EditInput(27, 14, 8, 8, 12, Security.StartMenu);
      'J': begin
        Prompt('Jump to (1-255): ');
        Pick := strS2I(ReadInput(3, 3, 12, ''));
        if (Pick > 0) and (Pick < 256) then begin
          Seek(SecurityFile, FilePos(SecurityFile) - 1);
          Write(SecurityFile, Security);
          Seek(SecurityFile, Pick - 1);
          Read(SecurityFile, Security);
        end;
      end;
      'Q': Break;
    end;
  until False;
  Seek(SecurityFile, FilePos(SecurityFile) - 1);
  Write(SecurityFile, Security);
  Close(SecurityFile);
  Security := Saved;
end;

end.
