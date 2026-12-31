{ File areas, batch queues and transfers. }
unit BBSFILE;

{$A+,F+,G+,S-,I+,B-,R-,O+}

interface

type
  Str3 = String[3];
  Str12 = String[12];
  Str13 = String[13];


procedure MessageUpload(var Lines: Byte);
procedure SetFileScanDate;
function SendFile(S: String): Boolean;
procedure DownloadFileList(S: Str3);
procedure ExportFileList(NewFiles, Qwk: Boolean);
procedure BatchClear;
procedure BatchAdd;
procedure BatchList;
procedure BatchDelete;
procedure ChangeFileArea(Data: Str13);
procedure FileGroupChange(Data: Word; FirstBase: Boolean);
function ListFiles(Mode: Byte; Data: Str12): Byte;
procedure UploadFile;
procedure DownloadBatch;
procedure DownloadFile;
procedure NewFileScan(C: Char);
procedure ViewFile;
procedure ToggleFileNewScan;
procedure FileSearch;
procedure ExecuteArchive(FName, Temp, Mask: String; Mode: Byte);
procedure ExecuteProtocol(FName: String; Receive: Boolean);
function SelectProtocol(Batch: Boolean): Boolean;
function SelectArchive: Boolean;
function dszSearch(FName: String; DeleteLog: Boolean): Boolean;
procedure DirectoryEditor(Mask: Str12);
procedure MassUpload;

implementation

uses
  Crt,
  Dos,
  Records,
  MStrings,
  MCommon,
  AView,
  BBSGen,
  BBSMenu;

type
  Str100 = String[100];

{ Estimate transfer time from file size and line speed. }
procedure GetTransferTime(Size: LongInt; var Mins: Integer; var Secs: Byte);
var
  B: LongInt;
begin
  B := 0;
  if not LocalMode then
    B := Size div (BaudRate div 10);
  Mins := B div 60;
  Secs := B mod 60;
end;

{ Receive a file for a message. }
procedure MessageUpload(var Lines: Byte);
var
  FName: String[100];  { File name }
  TF: Text;  { Stream for FName }
  Save1: String[30];  { Saved 1 }
  Save2: String[60];  { Saved 2 }
  Res: Boolean;  { Reserved space }
begin
  Res := False;
  Save1 := PromptInfo[1];
  Save2 := PromptInfo[2];
  WritePrompt(GetPrompt(352));
  if LocalMode then begin
    FName := ReadInput(60, 60, 12, '');
    Res := FileExist(FName);
  end else begin
    FName := TempPath + ReadInput(12, 12, 12, '');
    if SelectProtocol(False) then begin
      ExecuteProtocol(FName, True);
      Res := dszSearch(FName, True);
    end;
  end;
  if Res then begin
    {$I-}
    Assign(TF, FName);
    Reset(TF);
    while (not Eof(TF)) and (Lines < 200) do begin
      ReadLn(TF, MessageState.Lines[Lines]);
      Inc(Lines);
    end;
    Close(TF);
    {$I+}
  end;
  if not LocalMode then
    if FileErase(FName) then ;
  PromptInfo[1] := Save1;
  PromptInfo[2] := Save2;
end;

{ Extract the description from FILE_ID.DIZ. }
function ImportDIZ(FN: Str12): Boolean;
var
  tFile: Text;  { Archive data stream }
begin
  ImportDIZ := False;
  ExecuteArchive(FBase.Path + FN, '', 'FILE_ID.DIZ', 2);
  Assign(tFile, TempPath + 'FILE_ID.DIZ');
  {$I-} Reset(tFile); {$I+}
  if IoResult <> 0 then Exit;
  ImportDIZ := True;
  FDir.DescLines := 0;
  while not Eof(tFile) do begin
    Inc(FDir.DescLines);
    ReadLn(tFile, MessageState.Lines[FDir.DescLines]);
    MessageState.Lines[FDir.DescLines] := strStripLow(MessageState.Lines[FDir.DescLines]);
    if Length(MessageState.Lines[FDir.DescLines]) > 45 then
      MessageState.Lines[FDir.DescLines][0] := #45;
    if FDir.DescLines = Config.MaxFileDesc then Break;
  end;
  Close(tFile);
  if FileErase(TempPath + 'FILE_ID.DIZ') then ;
end;

{ Store file scan preferences. }
procedure SetFileScan;
var
  A: Integer;
  Temp: FileScanRec;  { Area scan settings }
begin
  Temp.Active := FBase.DefScan;
  Temp.Date := CurDateDos;
  Assign(FScanFile, Config.DataPath + FBase.FileName + '.SCN');
  {$I-} Reset(FScanFile); {$I+}
  if IoResult <> 0 then ReWrite(FScanFile);
  if FileSize(FScanFile) < UserNumber - 1 then begin
    Seek(FScanFile, FileSize(FScanFile));
    for A := FileSize(FScanFile) to UserNumber - 1 do
      Write(FScanFile, Temp);
  end;
  Seek(FScanFile, UserNumber - 1);
  Write(FScanFile, FScan);
  Close(FScanFile);
end;

{ Retrieve file scan preferences. }
procedure GetFileScan;
begin
  FScan.Active := FBase.DefScan;
  FScan.Date := CurDateDos;
  Assign(FScanFile, Config.DataPath + FBase.FileName + '.SCN');
  {$I-} Reset(FScanFile); {$I+}
  if IoResult <> 0 then Exit;
  if FileSize(FScanFile) >= UserNumber then begin
    Seek(FScanFile, UserNumber - 1);
    Read(FScanFile, FScan);
  end;
  Close(FScanFile);
end;

{ Choose the starting date for new files. }
procedure SetFileScanDate;
var
  L: LongInt;
  Old: FBaseRec;  { File area settings }
begin
  WritePrompt(GetPrompt(255));
  if FBase.FileName <> '' then begin
    GetFileScan;
    L := FScan.Date;
  end else
    L := CurDateDos;
  L := DateStr2Dos(ReadInput(8, 8, 15, DateDos2Str(L, 0)));
  if ReadYesNo(GetPrompt(256), True) then begin
    Reset(FBaseFile);
    Old := FBase;
    while not Eof(FBaseFile) do begin
      Read(FBaseFile, FBase);
      GetFileScan;
      FScan.Date := L;
      SetFileScan;
    end;
    Close(FBaseFile);
    FBase := Old;
  end else begin
    if FBase.FileName = '' then begin
      WriteMCI(GetPrompt(38));
      Exit;
    end;
    GetFileScan;
    FScan.Date := L;
    SetFileScan;
  end;
  PromptInfo[1] := DateDos2Str(L, 0);
  WritePrompt(GetPrompt(257));
end;

{ Transmit the selected file. }
function SendFile(S: String): Boolean;
var
  D: DirStr;
  N: NameStr;
  E: ExtStr;
begin
  SendFile := False;
  if not FileExist(S) then Exit;
  if not SelectProtocol(False) then Exit;
  SetNodeAction(GetPrompt(351));
  FSplit(S, D, N, E);
  ExecuteProtocol(S, False);
  WriteLine('');
  PromptInfo[1] := N + E;
  if dszSearch(S, True) then begin
    SendFile := True;
    WriteMCI(GetPrompt(83));
  end else
    WriteMCI(GetPrompt(84));
end;

{ Send a directory listing to the caller. }
procedure DownloadFileList(S: Str3);
var
  NewFiles: Boolean;  { Limit to recent files }
  FileName: String[12];  { File name }
begin
  NewFiles := S = 'NEW';
  if NewFiles then
    FileName := 'NEWFILES.'
  else
    FileName := 'ALLFILES.';
  ExportFileList(NewFiles, False);
  if ReadYesNo(GetPrompt(227), True) then begin
    FileName := FileName + CurrentUser.Archive;
    ExecuteArchive(TempPath + FileName, CurrentUser.Archive, TempPath + '*.*', 1);
  end else
    FileName := FileName + 'TXT';
  if SendFile(TempPath + FileName) then ;
  DirClean(TempPath);
end;

{ Write a file listing for export. }
procedure ExportFileList(NewFiles, Qwk: Boolean);
var
  TF: Text;  { Stream for TempPath }
  DF: File;  { Stream for Config.DataPath }
  A: Byte;
  Temp: String[45];
  AreaFiles: Integer;  { Argument to strI2S }
  AreaSize: LongInt;  { Size of current file area }
begin
  if NewFiles then begin
    if Qwk then Temp := 'NEWFILES.DAT' else Temp := 'NEWFILES.TXT';
    WriteMCI(GetPrompt(219));
  end else begin
    Temp := 'ALLFILES.TXT';
    WriteMCI(GetPrompt(220));
  end;
  WriteMCI(GetPrompt(221));
  Assign(TF, TempPath + Temp);
  ReWrite(TF);
  Reset(FBaseFile);
  while not Eof(FBaseFile) do begin
    Read(FBaseFile, FBase);
    if CheckACS(FBase.ListACS) then begin
      WritePrompt(GetPrompt(222));
      GetFileScan;
      AreaFiles := 0;
      AreaSize := 0;
      WriteLn(TF, FBase.Name);
      WriteLn(TF, strRep('-', Length(FBase.Name)));
      WriteLn(TF, '');
      WriteLn(TF, 'File Name          Size   Date    Description');
      WriteLn(TF, strRep('-', 79));
      Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
      {$I-} Reset(FDirFile); {$I+}
      if IoResult = 0 then begin
        Assign(DF, Config.DataPath + FBase.FileName + '.DES');
        {$I-} Reset(DF, 1); {$I+}
        if IoResult <> 0 then ReWrite(DF, 1);
        while not Eof(FDirFile) do begin
          Read(FDirFile, FDir);
          if (NewFiles and (FDir.DateTime > FScan.Date)) or (not NewFiles) then
            if not (ffDeleted in FDir.Flags) then begin
              Inc(AreaFiles);
              Inc(AreaSize, FDir.Size div 1024);
              Write(TF, strPadR(FDir.FileName, 13, ' ') + strPadL(strComma(FDir.Size), 10, ' ') +
                ' ' + DateDos2Str(FDir.DateTime, 0) + '  ');
              Seek(DF, FDir.DescPtr);
              for A := 1 to FDir.DescLines do begin
                BlockRead(DF, Temp[0], 1);
                BlockRead(DF, Temp[1], Ord(Temp[0]));
                if A = 1 then
                  WriteLn(TF, Temp)
                else
                  WriteLn(TF, strRep(' ', 34) + Temp);
              end;
            end;
        end;
        PromptInfo[1] := FBase.Name;
        PromptInfo[2] := strI2S(FileSize(FDirFile));
        PromptInfo[3] := strI2S(AreaFiles);
        Close(FDirFile);
        Close(DF);
        SetFileScan;
        WriteLn(TF, strRep('-', 79));
        WriteLn(TF, 'Total Files: ', AreaFiles, ' (', AreaSize, 'k)');
        WriteLn(TF, '');
        Backspace(WhereX, False);
        WriteMCI(GetPrompt(223));
      end;
    end;
  end;
  Close(FBaseFile);
  Close(TF);
  WritePrompt(GetPrompt(225));
end;

{ Check a filename against wildcard rules. }
function WildcardMatch(Wildcard, FName: Str12): Boolean;
begin
  WildcardMatch := False;
  if FName = '' then Exit;
  case Wildcard[1] of
    '*': begin
           if FName[1] = '.' then Exit;
           if Length(Wildcard) = 1 then WildcardMatch := True;
           if (Length(Wildcard) > 1) and (Wildcard[2] = '.') and (Length(FName) > 0) then
             WildcardMatch := WildcardMatch(Copy(Wildcard, 3, Length(Wildcard) - 2),
               Copy(FName, Pos('.', FName) + 1, Length(FName) - Pos('.', FName)));
         end;
    '?': if Length(Wildcard) = 1 then
           WildcardMatch := True
         else
           WildcardMatch := WildcardMatch(Copy(Wildcard, 2, Length(Wildcard) - 1),
             Copy(FName, 2, Length(FName) - 1));
  else
    if FName[1] = Wildcard[1] then
      if Length(Wildcard) > 1 then
        WildcardMatch := WildcardMatch(Copy(Wildcard, 2, Length(Wildcard) - 1),
          Copy(FName, 2, Length(FName) - 1))
      else
        if (Length(FName) = 1) and (Length(Wildcard) = 1) then
          WildcardMatch := True
        else
          WildcardMatch := False;
  end;
end;

{ List the members of an archive. }
function ArchiveList(FName: Str100): Boolean;
var
  Arc: PArchive;  { Selected archiver }
  SR: ArcSearchRec;  { Search result }
  D: DirStr;
  N: NameStr;
  E: ExtStr;
begin
  ArchiveList := False;
  Arc := New(PArchive, Init);
  if not Arc^.Name(FName) then begin
    Dispose(Arc);
    if FileExist(FName) then begin
      ExecuteArchive(FName, '', '$VIEW$.TMP', 3);
      ShowScreen(TempPath + '$VIEW$.TMP');
      if FileErase(TempPath + '$VIEW$.TMP') then ;
    end;
    Exit;
  end;
  AllowPause := True;
  PausePosition := 1;
  FSplit(FName, D, N, E);
  PromptInfo[1] := N + E;
  WriteMCI(GetPrompt(192));
  Arc^.FindFirst(SR);
  while SR.Name <> '' do begin
    PromptInfo[1] := SR.Name;
    if SR.Attr = $10 then
      PromptInfo[2] := '<DIRECTORY>'
    else
      PromptInfo[2] := strComma(SR.Size);
    PromptInfo[3] := DateDos2Str(SR.Time, 0);
    PromptInfo[4] := TimeDos2Str(SR.Time, True);
    WriteMCI(GetPrompt(193));
    if (PausePosition >= CurrentUser.ScreenLength) and AllowPause then
      case MorePrompt of
        'N': Break;
        'C': AllowPause := False;
      end;
    Arc^.FindNext(SR);
  end;
  Dispose(Arc, Done);
  ArchiveList := True;
  WritePrompt(GetPrompt(194));
end;

{ Browse the contents of an archive. }
function ArchiveView(FName: Str100): Boolean;
var
  Mask: String[12];  { Result of ReadInput }
begin
  ArchiveView := False;
  if not ArchiveList(FName) then Exit;
  ArchiveView := True;
  repeat
    WritePrompt(GetPrompt(304));
    case ReadChoice('QRV', True) of
      'Q': Exit;
      'R': if ArchiveList(FName) then ;
      'V': begin
             WritePrompt('|CR|09File Name: ');
             Mask := ReadInput(12, 12, 12, '');
             if Mask <> '' then begin
               ExecuteArchive(FName, '', Mask, 2);
               WriteLine('');
               ShowScreen(TempPath + Mask);
               if MenuListing then
                 WriteMCI(GetPrompt(305))
               else begin
                 WriteMCI(GetPrompt(306));
                 if FileErase(TempPath + Mask) then ;
               end;
             end;
           end;
    end;
  until False;
end;

{ Look for a transfer in the DSZ log. }
function dszSearch(FName: String; DeleteLog: Boolean): Boolean;
var
  TF: Text;  { Stream for TempPath }
  S: String;
begin
  dszSearch := False;
  Assign(TF, TempPath + 'XFER.LOG');
  {$I-} Reset(TF); {$I+}
  if IoResult <> 0 then Exit;
  while not Eof(TF) do begin
    ReadLn(TF, S);
    if (Pos(FName, S) > 0) and not (S[1] in ['E', 'L', 'Q']) then begin
      dszSearch := True;
      Break;
    end;
  end;
  Close(TF);
  if DeleteLog then
    if FileErase(TempPath + 'XFER.LOG') then ;
end;

{ Enforce download limits. }
function CheckFileLimits(DL: Byte; DLK: Integer): Byte;
var
  A: Byte;
begin
  CheckFileLimits := 1;
  if ffOffline in FDir.Flags then Exit;
  if (ffInvalid in FDir.Flags) and (not CheckACS(Config.ACSDLUnvalid)) then Exit;
  if (ffFailed in FDir.Flags) and (not CheckACS(Config.ACSDLFailed)) then Exit;
  if (ffFree in FDir.Flags) or (ufNoRatio in CurrentUser.Status) or FBase.IsFree then begin
    CheckFileLimits := 0;
    Exit;
  end;
  if (CurrentUser.DLsToday + BatchCount + DL > Security.DownloadsPerDay) and (Security.DownloadsPerDay > 0) then begin
    CheckFileLimits := 2;
    Exit;
  end;
  if Security.Ratio > 0 then
    if CurrentUser.ULs * Security.Ratio <= CurrentUser.DLs + BatchCount + DL then begin
      CheckFileLimits := 3;
      Exit;
    end;
  if BatchCount > 0 then
    for A := 1 to BatchCount do
      Inc(DLK, BatchQueue[A].Size div 1024);
  if Security.KBRatio > 0 then
    if CurrentUser.ULk * Security.KBRatio <= CurrentUser.DLk + DLK then begin
      CheckFileLimits := 3;
      Exit;
    end;
  if (CurrentUser.DLkToday + DLK > Security.DownloadKB) and (Security.DownloadKB > 0) then begin
    CheckFileLimits := 2;
    Exit;
  end;
  CheckFileLimits := 0;
end;

{ Choose file areas for new-file scans. }
procedure ToggleFileNewScan;
var
  Total: Word;  { Running total }

  { Show areas and their scan settings. }
  procedure List_Bases;
  begin
    PausePosition := 1;
    AllowPause := True;
    WriteMCI(GetPrompt(200));
    Total := 0;
    Reset(FBaseFile);
    while not Eof(FBaseFile) do begin
      Read(FBaseFile, FBase);
      if CheckACS(FBase.ListACS) then begin
        Inc(Total);
        PromptInfo[1] := strI2S(Total);
        PromptInfo[2] := FBase.Name;
        GetFileScan;
        PromptInfo[3] := YesNo(FScan.Active);
        WritePrompt(GetPrompt(201));
        if (Total mod 2 = 0) and (Total > 0) then WriteLine('');
      end;
      if Eof(FBaseFile) and (Total mod 2 <> 0) then WriteLine('');
      if (PausePosition = CurrentUser.ScreenLength) and AllowPause then
        case MorePrompt of
          'N': Break;
          'C': AllowPause := False;
        end;
    end;
  end;

  { Change scan participation for one area. }
  procedure ToggleBase(A: Word);
  var
    B: Word;
  begin
    B := 0;
    Reset(FBaseFile);
    repeat
      Read(FBaseFile, FBase);
      if CheckACS(FBase.ListACS) then Inc(B);
      if A = B then Break;
    until False;
    GetFileScan;
    PromptInfo[1] := FBase.Name;
    FScan.Active := not FScan.Active;
    if not FScan.Active then
      WriteMCI(GetPrompt(203))
    else
      WriteMCI(GetPrompt(204));
    SetFileScan;
  end;

var
  Old: FBaseRec;  { File area settings }
  Temp: String[11];
  A, N1, N2: Word;
begin
  Old := FBase;
  List_Bases;
  if Total = 0 then begin
    WriteMCI(GetPrompt(37));
    FBase := Old;
    Exit;
  end;
  repeat
    WritePrompt(GetPrompt(202));
    Temp := ReadInput(11, 11, 12, '');
    if Temp = 'Q' then Break;
    if Temp = '?' then
      List_Bases
    else begin
      if Pos('-', Temp) > 0 then begin
        N1 := strS2I(Copy(Temp, 1, Pos('-', Temp) - 1));
        N2 := strS2I(Copy(Temp, Pos('-', Temp) + 1, Length(Temp)));
      end else begin
        N1 := strS2I(Temp);
        N2 := N1;
      end;
      for A := N1 to N2 do
        if (A > 0) and (A <= Total) then ToggleBase(A);
    end;
  until False;
  Close(FBaseFile);
  FBase := Old;
end;

{ Choose an archive format. }
function SelectArchive: Boolean;
var
  A: Byte;
begin
  SelectArchive := False;
  Reset(ArchiveFile);
  WriteLine('');
  if Eof(ArchiveFile) then begin
    WriteMCI(GetPrompt(169));
    Close(ArchiveFile);
    Exit;
  end;
  WriteMCI(GetPrompt(73));
  while not Eof(ArchiveFile) do begin
    Read(ArchiveFile, Arc);
    PromptInfo[1] := strI2S(FilePos(ArchiveFile));
    PromptInfo[2] := Arc.Desc;
    PromptInfo[3] := Arc.Ext;
    WriteMCI(GetPrompt(170));
  end;
  WritePrompt(GetPrompt(171));
  A := strS2I(ReadInput(2, 2, 12, ''));
  if (A > 0) and (A <= FileSize(ArchiveFile)) then begin
    Seek(ArchiveFile, A - 1);
    Read(ArchiveFile, Arc);
  end else begin
    Close(ArchiveFile);
    Exit;
  end;
  Close(ArchiveFile);
  PromptInfo[1] := Arc.Ext;
  WriteMCI(GetPrompt(74));
  CurrentUser.Archive := Arc.Ext;
  SelectArchive := True;
end;

{ Choose a transfer protocol. }
function SelectProtocol(Batch: Boolean): Boolean;
var
  Keys: String;  { Accepted keystrokes }
  Ch: Char;  { Input character }
begin
  SelectProtocol := False;
  Reset(ProtocolFile);
  WriteLine('');
  if Eof(ProtocolFile) then begin
    WriteMCI(GetPrompt(60));
    Close(ProtocolFile);
    Exit;
  end;
  if Batch then
    ShowScreen('PROTOB')
  else
    ShowScreen('PROTO');
  Keys := '';
  while not Eof(ProtocolFile) do begin
    Read(ProtocolFile, Prot);
    if (Batch and Prot.Batch) or ((not Batch) and (not Prot.Batch)) then begin
      Keys := Keys + Prot.Key;
      if MenuListing then begin
        PromptInfo[1] := Prot.Key;
        PromptInfo[2] := Prot.Desc;
        WriteMCI(GetPrompt(61));
      end;
    end;
  end;
  Close(ProtocolFile);
  WritePrompt(GetPrompt(62));
  Ch := ReadChoice(Keys + 'Q', True);
  if Ch = 'Q' then Exit;
  if LocalMode then begin
    WriteMCI(GetPrompt(63));
    Exit;
  end;
  Reset(ProtocolFile);
  repeat
    Read(ProtocolFile, Prot);
    if ((Batch and Prot.Batch) or ((not Batch) and (not Prot.Batch))) and (Ch = Prot.Key) then Break;
  until False;
  Close(ProtocolFile);
  SelectProtocol := True;
end;

{ Run the configured archive command. }
procedure ExecuteArchive(FName, Temp, Mask: String; Mode: Byte);
var
  A: Byte;
  Temp2: String[60];
begin
  if Temp = '' then
    case Get_Arc_Type(FName) of
      'A': Temp := 'ARJ';
      'L': Temp := 'LZH';
      'R': Temp := 'RAR';
      'Z': Temp := 'ZIP';
      '?': Temp := Copy(FName, Pos('.', FName) + 1, Length(FName));
    end;
  SetEditorStatus('Exec_Archive: ' + FName + '  ' + Temp);
  Reset(ArchiveFile);
  repeat
    if Eof(ArchiveFile) then begin
      Close(ArchiveFile);
      Exit;
    end;
    Read(ArchiveFile, Arc);
    if Arc.Ext = Temp then Break;
  until False;
  Close(ArchiveFile);
  case Mode of
    1: Temp2 := Arc.Pack;
    2: Temp2 := Arc.Unpack;
    3: Temp2 := Arc.View;
  end;
  Temp := '';
  for A := 1 to Length(Temp2) do
    if Temp2[A] = '%' then begin
      Inc(A);
      if Temp2[A] = '1' then Temp := Temp + FName else
      if Temp2[A] = '2' then Temp := Temp + Mask else
      if Temp2[A] = '3' then Temp := Temp + TempPath;
    end else
      Temp := Temp + Temp2[A];
  if ShellDOS(Config.ArchivePath + Temp) = 0 then ;
end;

{ Display the selected file. }
procedure ViewFile;
var
  FName: String[12];  { File name }
  Old: FBaseRec;  { File area settings }
begin
  WritePrompt(GetPrompt(353));
  FName := ReadInput(12, 12, 12, '');
  if FName = '' then Exit;
  Old := FBase;
  Reset(FBaseFile);
  while not Eof(FBaseFile) do begin
    Read(FBaseFile, FBase);
    if CheckACS(FBase.ListACS) then begin
      Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
      {$I-} Reset(FDirFile); {$I+}
      if IoResult <> 0 then ReWrite(FDirFile);
      while not Eof(FDirFile) do begin
        Read(FDirFile, FDir);
        if FDir.FileName = FName then begin
          if not ArchiveView(FBase.Path + FName) then
            WriteMCI(GetPrompt(191));
          Close(FDirFile);
          Close(FBaseFile);
          FBase := Old;
          Exit;
        end;
      end;
      Close(FDirFile);
    end;
  end;
  Close(FBaseFile);
  FBase := Old;
  WriteMCI(GetPrompt(51));
end;

{ Display queued transfers. }
procedure BatchList;
var
  A: Byte;
  M: Integer;
  S: Byte;
begin
  if BatchCount = 0 then begin
    WriteMCI(GetPrompt(52));
    Exit;
  end;
  WriteMCI(GetPrompt(56));
  for A := 1 to BatchCount do begin
    GetTransferTime(BatchQueue[A].Size, M, S);
    PromptInfo[1] := strI2S(A);
    PromptInfo[2] := BatchQueue[A].FileName;
    PromptInfo[3] := strComma(BatchQueue[A].Size);
    PromptInfo[4] := strI2S(M);
    PromptInfo[5] := strI2S(S);
    WriteMCI(GetPrompt(57));
  end;
end;

{ Empty the transfer queue. }
procedure BatchClear;
begin
  BatchCount := 0;
  WriteMCI(GetPrompt(59));
end;

{ Add a file to the transfer queue. }
procedure BatchAdd;
var
  FName: String[12];  { File name }
  A: Byte;
  Old: FBaseRec;  { File area settings }
  OkSave: Boolean;  { Ready to store changes }
begin
  if BatchCount = 99 then begin
    WriteMCI(GetPrompt(46));
    Exit;
  end;
  WritePrompt(GetPrompt(47));
  FName := ReadInput(12, 12, 12, '');
  if FName = '' then Exit;
  Old := FBase;
  Reset(FBaseFile);
  while not Eof(FBaseFile) do begin
    Read(FBaseFile, FBase);
    if CheckACS(FBase.ListACS) and CheckACS(FBase.DLACS) then begin
      Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
      {$I-} Reset(FDirFile); {$I+}
      if IoResult <> 0 then ReWrite(FDirFile);
      while not Eof(FDirFile) do begin
        Read(FDirFile, FDir);
        if (FDir.FileName = FName) and (not (ffDeleted in FDir.Flags)) then begin
          OkSave := False;
          case CheckFileLimits(1, FDir.Size div 1024) of
            0: OkSave := True;
            1: WriteMCI(GetPrompt(224));
            2: WriteMCI(GetPrompt(58));
            3: WriteMCI(GetPrompt(211));
          end;
          for A := 1 to BatchCount do
            if FName = BatchQueue[A].FileName then begin
              WriteMCI(GetPrompt(49));
              OkSave := False;
            end;
          if OkSave then begin
            PromptInfo[1] := FName;
            PromptInfo[2] := strComma(FDir.Size);
            WriteMCI(GetPrompt(50));
            Inc(BatchCount);
            BatchQueue[BatchCount].FileName := FName;
            BatchQueue[BatchCount].Area := FilePos(FBaseFile);
            BatchQueue[BatchCount].Size := FDir.Size;
          end;
          Close(FDirFile);
          Close(FBaseFile);
          FBase := Old;
          Exit;
        end;
      end;
      Close(FDirFile);
    end;
  end;
  Close(FBaseFile);
  FBase := Old;
  WriteMCI(GetPrompt(51));
end;

{ Remove a queued file. }
procedure BatchDelete;
var
  A, B: Byte;
begin
  if BatchCount = 0 then begin
    WriteMCI(GetPrompt(52));
    Exit;
  end;
  PromptInfo[1] := strI2S(BatchCount);
  WritePrompt(GetPrompt(53));
  A := strS2I(ReadInput(2, 2, 12, ''));
  if (A > 0) and (A <= BatchCount) then begin
    PromptInfo[1] := FDir.FileName;
    PromptInfo[2] := strComma(BatchQueue[A].Size);
    WriteMCI(GetPrompt(54));
    for B := A to BatchCount do
      BatchQueue[B] := BatchQueue[B + 1];
    Dec(BatchCount);
  end;
end;

{ Run the selected transfer protocol. }
procedure ExecuteProtocol(FName: String; Receive: Boolean);
var
  Res: String;  { Reserved space }
  Cmd: String[60];  { Command text }
  Count: Byte;  { Number of entries }
  T: Text;  { Stream for TempPath }
begin
  PromptInfo[1] := Prot.Desc;
  WriteMCI(GetPrompt(65));
  if Receive then
    Cmd := Prot.RecvCmd
  else
    Cmd := Prot.SendCmd;
  Res := '';
  for Count := 1 to Length(Cmd) do
    if Cmd[Count] = '%' then begin
      Inc(Count);
      if Cmd[Count] = '1' then Res := Res + strI2S(Modem.ComPort) else
      if Cmd[Count] = '2' then Res := Res + strI2S(BaudRate) else
      if Cmd[Count] = '3' then Res := Res + FName else
      if Cmd[Count] = '4' then Res := Res + strI2S(Modem.BaudRate);
    end else
      Res := Res + Cmd[Count];
  Assign(T, TempPath + '$TEMP$.BAT');
  ReWrite(T);
  WriteLn(T, '@echo off');
  WriteLn(T, 'SET DSZLOG=' + Config.SystemPath + 'TEMP' + strI2S(NodeNumber) + '\XFER.LOG');
  WriteLn(T, Config.ProtocolPath + Res);
  Close(T);
  if ShellDOS(TempPath + '$TEMP$.BAT') = 0 then ;
  if FileErase(TempPath + '$TEMP$.BAT') then ;
end;

{ Switch file area groups. }
procedure FileGroupChange(Data: Word; FirstBase: Boolean);
var
  A: Word;
  Total: Word;  { Running total }
  tGroup: GroupRec;  { Area group }
  tFBase: FBaseRec;  { File area settings }
  tLast: Word;  { Result of CurrentUser.LastFBase }
  Areas: Word;  { Argument to strI2S }
begin
  tGroup := FileGroup;
  Reset(FileGroupFile);
  if (Data > 0) and (Data <= FileSize(FileGroupFile)) then begin
    Seek(FileGroupFile, Data - 1);
    Read(FileGroupFile, FileGroup);
    if CheckACS(FileGroup.ACS) then begin
      CurrentUser.LastFBase := FilePos(FileGroupFile);
      ShowScreen('FGROUP' + strI2S(Data));
    end else
      FileGroup := tGroup;
    Close(FileGroupFile);
    if FirstBase then begin
      CurrentUser.LastFGroup := 0;
      ChangeFileArea('+');
    end;
    Exit;
  end;
  WriteMCI(GetPrompt(214));
  tLast := CurrentUser.LastFBase;
  Total := 0;
  while not Eof(FileGroupFile) do begin
    Read(FileGroupFile, FileGroup);
    if CheckACS(FileGroup.ACS) then begin
      Areas := 0;
      CurrentUser.LastFBase := FilePos(FileGroupFile);
      Reset(FBaseFile);
      while not Eof(FBaseFile) do begin
        Read(FBaseFile, tFBase);
        if CheckACS(tFBase.ListACS) then Inc(Areas);
      end;
      Close(FBaseFile);
      Inc(Total);
      PromptInfo[1] := strI2S(Total);
      PromptInfo[2] := FileGroup.Name;
      PromptInfo[3] := strI2S(Areas);
      WriteMCI(GetPrompt(215));
    end;
  end;
  CurrentUser.LastFBase := tLast;
  if Total = 0 then
    WriteMCI(GetPrompt(216))
  else begin
    WritePrompt(GetPrompt(217));
    A := strS2I(ReadInput(4, 4, 11, ''));
    if (A > 0) and (A <= Total) then begin
      Total := 0;
      Reset(FileGroupFile);
      repeat
        Read(FileGroupFile, FileGroup);
        if CheckACS(FileGroup.ACS) then Inc(Total);
        if A = Total then Break;
      until False;
      CurrentUser.LastFBase := FilePos(FileGroupFile);
      ShowScreen('FGROUP' + strI2S(CurrentUser.LastFBase));
      CurrentUser.LastFGroup := 0;
      ChangeFileArea('+');
    end else
      FileGroup := tGroup;
  end;
  Close(FileGroupFile);
end;

{ Show the available file areas. }
function ListFileAreas(Compress: Boolean): Integer;
var
  Total: Word;  { Running total }
  Listed: Word;  { Entries displayed }
  tDirFile: file of FDirRec;  { File of fdir records }
begin
  Reset(FBaseFile);
  PausePosition := 1;
  AllowPause := True;
  Total := 0;
  Listed := 0;
  while not Eof(FBaseFile) do begin
    Read(FBaseFile, FBase);
    if CheckACS(FBase.ListACS) then begin
      Inc(Listed);
      if Listed = 1 then WriteMCI(GetPrompt(33));
      if Compress then
        Inc(Total)
      else
        Total := FilePos(FBaseFile);
      PromptInfo[3] := '0';
      Assign(tDirFile, Config.DataPath + FBase.FileName + '.DIR');
      {$I-} Reset(tDirFile); {$I+}
      if IoResult = 0 then begin
        PromptInfo[3] := strI2S(FileSize(tDirFile));
        Close(tDirFile);
      end;
      PromptInfo[1] := strI2S(Total);
      PromptInfo[2] := FBase.Name;
      WritePrompt(GetPrompt(34));
      if (Listed mod Config.FColumns = 0) and (Listed > 0) then WriteLine('');
    end;
    if Eof(FBaseFile) and (Listed mod Config.FColumns <> 0) then WriteLine('');
    if (PausePosition = CurrentUser.ScreenLength) and AllowPause then
      case MorePrompt of
        'N': Break;
        'C': AllowPause := False;
      end;
  end;
  Close(FBaseFile);
  ListFileAreas := Total;
end;

{ Select a new file area. }
procedure ChangeFileArea(Data: Str13);
var
  A: Word;
  Total: Word;  { Running total }
  Old: FBaseRec;  { File area settings }
  Str: String[5];

  { Validate the area password. }
  function CheckPass: Boolean;
  begin
    CheckPass := True;
    if FBase.Password <> '' then
      if not AskPassword(GetPrompt(66), 0, FBase.Password) then begin
        WriteMCI(GetPrompt(67));
        FBase := Old;
        Close(FBaseFile);
        CheckPass := False;
        Exit;
      end;
  end;

begin
  Old := FBase;
  if Data = '+' then begin
    Reset(FBaseFile);
    {$I-} Seek(FBaseFile, CurrentUser.LastFGroup); {$I+}
    if IoResult <> 0 then begin
      Close(FBaseFile);
      Exit;
    end;
    while not Eof(FBaseFile) do begin
      Read(FBaseFile, FBase);
      if CheckACS(FBase.ListACS) then begin
        if not CheckPass then Exit;
        CurrentUser.LastFGroup := FilePos(FBaseFile);
        Close(FBaseFile);
        Exit;
      end;
    end;
    Close(FBaseFile);
    FBase := Old;
    Exit;
  end;
  if Data = '-' then begin
    Reset(FBaseFile);
    {$I-} Seek(FBaseFile, CurrentUser.LastFGroup); {$I+}
    if IoResult <> 0 then begin
      Close(FBaseFile);
      Exit;
    end;
    while FilePos(FBaseFile) > 1 do begin
      Seek(FBaseFile, FilePos(FBaseFile) - 2);
      Read(FBaseFile, FBase);
      if CheckACS(FBase.ListACS) then begin
        if not CheckPass then Exit;
        CurrentUser.LastFGroup := FilePos(FBaseFile);
        Close(FBaseFile);
        Exit;
      end;
    end;
    Close(FBaseFile);
    FBase := Old;
    Exit;
  end;
  A := strS2I(Data);
  if A > 0 then begin
    Reset(FBaseFile);
    if A <= FileSize(FBaseFile) then begin
      Seek(FBaseFile, A - 1);
      Read(FBaseFile, FBase);
      if CheckACS(FBase.ListACS) then begin
        if not CheckPass then Exit;
        CurrentUser.LastFGroup := FilePos(FBaseFile);
      end else
        FBase := Old;
    end;
    Close(FBaseFile);
    Exit;
  end;
  Total := ListFileAreas(Config.FCompress);
  if Total = 0 then begin
    WriteMCI(GetPrompt(37));
    FBase := Old;
  end else begin
    repeat
      WritePrompt(GetPrompt(36));
      Str := ReadInput(5, 5, 12, '');
      if Str = '?' then
        Total := ListFileAreas(Config.FCompress)
      else
        Break;
    until False;
    A := strS2I(Str);
    if (A > 0) and (A <= Total) then begin
      Reset(FBaseFile);
      if not Config.FCompress then begin
        Seek(FBaseFile, A - 1);
        Read(FBaseFile, FBase);
        if not CheckACS(FBase.ListACS) then begin
          FBase := Old;
          Close(FBaseFile);
          Exit;
        end;
      end else begin
        Total := 0;
        repeat
          Read(FBaseFile, FBase);
          if CheckACS(FBase.ListACS) then Inc(Total);
          if A = Total then Break;
        until False;
      end;
      if not CheckPass then Exit;
      CurrentUser.LastFGroup := FilePos(FBaseFile);
      Close(FBaseFile);
    end else
      FBase := Old;
  end;
end;

{ Display matching file directory entries. }
function ListFiles(Mode: Byte; Data: Str12): Byte;
var
  DataFile: File;  { Working binary file }
  TopPage: Word;  { First and last visible entries }
  TopDesc: Byte;  { Visible description limits }
  BotPage: Word;  { First and last visible entries }
  BotDesc: Byte;  { Visible description limits }
  ListSize: Byte;  { Number of entries }
  List: array[1..24] of record  { List table }
    FileName: String[12];  { File name }
    RecPos: Integer;  { Record position }
    yPos: Byte;  { Screen row }
    Batch: Boolean;  { Batch transfer support }
  end;
  CurPos: Byte;  { Current position }
  CurPage: Integer;  { Current page number }
  Found: Boolean;  { Match located }
  LastPage: Boolean;  { Final page number }
  PageSize: Byte;  { Entries per page }

  { Test whether the entry qualifies for display. }
  function OkFile: Boolean;
  var
    T2: Boolean;
    A: Byte;
    Temp: String[45];
  begin
    OkFile := False;
    if ffDeleted in FDir.Flags then Exit;
    if (ffInvalid in FDir.Flags) and (not CheckACS(Config.ACSSeeUnvalid)) then Exit;
    if (ffFailed in FDir.Flags) and (not CheckACS(Config.ACSSeeFailed)) then Exit;
    case Mode of
      1: if Data <> '' then
           if not WildcardMatch(Data, FDir.FileName) then Exit;
      2: if FDir.DateTime < FScan.Date then Exit;
      3: begin
           T2 := Bool_Search(Data, FDir.FileName);
           if not T2 then begin
             Seek(DataFile, FDir.DescPtr);
             for A := 1 to FDir.DescLines do begin
               BlockRead(DataFile, Temp[0], 1);
               BlockRead(DataFile, Temp[1], Ord(Temp[0]));
               if Bool_Search(Data, Temp) then begin
                 T2 := True;
                 Break;
               end;
             end;
           end;
           if not T2 then Exit;
         end;
    end;
    OkFile := True;
  end;

  { Highlight matching text. }
  procedure SearchHighlight(var Temp: String);
  begin
    if Bool_Search(Data, Temp) then begin
      Insert(AnsiColor(Language.FileDescLo and $0F) + AnsiColor(((Language.FileDescLo shr 4) and 7) + 16),
        Temp, Pos(Data, strUpper(Temp)) + Length(Data));
      Insert(AnsiColor(Language.FileSearchHi and $0F) + AnsiColor(((Language.FileSearchHi shr 4) and 7) + 16),
        Temp, Pos(Data, strUpper(Temp)));
    end;
  end;

  { Load details for the current entry. }
  procedure SetFileInfo;
  var
    A: Byte;
    Size: LongInt;  { File size in bytes }
    D: DirStr;
    N: NameStr;
    E: ExtStr;
  begin
    Inc(ListSize);
    List[ListSize].FileName := FDir.FileName;
    List[ListSize].RecPos := FilePos(FDirFile) - 1;
    List[ListSize].yPos := WhereY;
    List[ListSize].Batch := False;
    PromptInfo[1] := strZero(ListSize);
    FSplit(FDir.FileName, D, N, E);
    PromptInfo[2] := strPadR(N, 8, ' ') + E;
    if ffOffline in FDir.Flags then
      PromptInfo[3] := 'OFFLINE'
    else if ffFailed in FDir.Flags then
      PromptInfo[3] := 'FAILED'
    else if ffInvalid in FDir.Flags then
      PromptInfo[3] := 'UNVALID'
    else if FDir.Size > 999999 then begin
      Size := FDir.Size div 1024;
      PromptInfo[3] := strI2S(Size div 1024) + '.' + Copy(strI2S(Size mod 1024), 1, 2) + 'MB';
    end else
      PromptInfo[3] := strComma(FDir.Size);
    PromptInfo[4] := DateDos2Str(FDir.DateTime, 0);
    PromptInfo[6] := ' ';
    for A := 1 to BatchCount do
      if BatchQueue[A].FileName = FDir.FileName then begin
        List[ListSize].Batch := True;
        PromptInfo[6] := Language.TagChar;
        Break;
      end;
  end;

  { Display the preceding page. }
  procedure PrevPage;
  var
    NewPos: Integer;  { Result of TopPage }
    Count: Integer;  { Number of entries }
  begin
    if CurPage = 1 then Exit;
    Dec(CurPage);
    LastPage := False;
    NewPos := TopPage;
    Count := 0;
    if TopDesc < 2 then Dec(NewPos);
    while (NewPos >= 0) and (Count < PageSize) do begin
      Seek(FDirFile, NewPos);
      Read(FDirFile, FDir);
      Dec(NewPos);
      if not OkFile then Continue;
      if TopDesc > 1 then begin
        Inc(Count, FDir.DescLines - (FDir.DescLines - (TopDesc - 1)));
        TopDesc := 0;
      end else begin
        Inc(Count, FDir.DescLines);
        if FBase.ShowUL then Inc(Count);
      end;
    end;
    if (NewPos < 0) and (Count <= PageSize) then begin
      TopPage := 0;
      TopDesc := 0;
    end else begin
      TopPage := NewPos + 1;
      TopDesc := Count - PageSize + 1;
    end;
    CurPos := ListSize;
  end;

  { Display the following page. }
  procedure NextPage;
  begin
    if LastPage then Exit;
    Inc(CurPage);
    TopDesc := BotDesc;
    TopPage := BotPage;
    CurPos := 1;
  end;

  { Browse files with ANSI navigation. }
  function Ansi_List(Mode: Byte; Data: String): Byte;

    { Clear the listing window. }
    procedure ClearWindow;
    var
      A: Byte;
    begin
      if not Found then Exit;
      AnsiGotoXY(1, ScreenInfo[1].Y);
      WriteColor(ScreenInfo[1].Attr);
      for A := ScreenInfo[1].Y to ScreenInfo[2].Y do begin
        AnsiClrEOL;
        WriteLine('');
      end;
      AnsiGotoXY(1, ScreenInfo[1].Y);
    end;

    { Set the display color. }
    procedure SetCol(Num: Byte);
    begin
      AnsiGotoX(ScreenInfo[Num].X);
      WriteColor(ScreenInfo[Num].Attr);
    end;

    { Refresh the batch selection. }
    procedure UpdateBatch;
    begin
      if ScreenInfo[7].X = 0 then Exit;
      AnsiGotoXY(ScreenInfo[7].X, ScreenInfo[7].Y);
      WriteColor(ScreenInfo[7].Attr);
      Prompt(strZero(BatchCount));
    end;

    { Repaint the current display. }
    procedure FullRedraw;
    begin
      ScreenInfo[7].X := 0;
      ShowScreen('ANSIFLST');
      PageSize := ScreenInfo[2].Y - ScreenInfo[1].Y + 1;
      AnsiGotoXY(ScreenInfo[3].X, ScreenInfo[3].Y);
      if CheckACS(FBase.SysopACS) then
        WritePrompt(GetPrompt(339))
      else
        WritePrompt(GetPrompt(323));
      UpdateBatch;
      ClearWindow;
    end;

    { Render a file entry with ANSI formatting. }
    function ShowAnsiFile: Boolean;
    var
      A: Byte;
      MaxL: Byte;  { Result of FDir.DescLines }
      Temp: String;
    begin
      ShowAnsiFile := False;
      if not OkFile then Exit;
      if not Found then begin
        Found := True;
        ShowScreen(FBase.DispFile);
        FullRedraw;
      end;
      if BotDesc = 0 then Inc(BotDesc);
      if BotDesc = 1 then SetFileInfo;
      Seek(DataFile, FDir.DescPtr);
      for A := 1 to FDir.DescLines do begin
        BlockRead(DataFile, Temp[0], 1);
        BlockRead(DataFile, Temp[1], Ord(Temp[0]));
        if A < BotDesc then Continue;
        if Mode = 3 then SearchHighlight(Temp);
        PromptInfo[5] := Temp;
        SetCol(1);
        if A = 1 then
          WriteMCI(GetPrompt(359))
        else
          WriteMCI(GetPrompt(360));
        if WhereY > ScreenInfo[2].Y then begin
          BotPage := FilePos(FDirFile) - 1;
          MaxL := FDir.DescLines;
          if FBase.ShowUL then Inc(MaxL);
          if A < MaxL then
            BotDesc := A + 1
          else begin
            BotDesc := 0;
            if Eof(FDirFile) then
              LastPage := True
            else
              Inc(BotPage);
          end;
          ShowAnsiFile := True;
          Exit;
        end;
      end;
      BotPage := FilePos(FDirFile) - 1;
      if FBase.ShowUL then begin
        if WhereY <= ScreenInfo[2].Y then begin
          SetCol(1);
          PromptInfo[1] := FDir.Uploader;
          PromptInfo[2] := strI2S(FDir.DLs);
          WriteMCI(GetPrompt(340));
          BotDesc := 0;
          if WhereY > ScreenInfo[2].Y then begin
            ShowAnsiFile := True;
            Inc(BotPage);
          end;
        end else begin
          BotDesc := FDir.DescLines + 1;
          ShowAnsiFile := True;
          Exit;
        end;
      end else
        BotDesc := 0;
      if Eof(FDirFile) then LastPage := True;
    end;

    { Render the current page of entries. }
    procedure DrawPage;
    begin
      Seek(FDirFile, TopPage);
      if TopDesc > 1 then Read(FDirFile, FDir);
      BotDesc := TopDesc;
      ListSize := 0;
      repeat
        if Eof(FDirFile) and (BotDesc > 1) then begin
          ClearWindow;
          if ShowAnsiFile then ;
          Exit;
        end else begin
          if Eof(FDirFile) then begin
            LastPage := True;
            Exit;
          end else
            ClearWindow;
          while not Eof(FDirFile) do begin
            if BotDesc < 2 then Read(FDirFile, FDir);
            if ShowAnsiFile then Exit;
          end;
        end;
      until False;
    end;

    { Show a status message. }
    procedure PrintMessage(N: Integer);
    begin
      AnsiGotoXY(1, ScreenInfo[3].Y);
      AnsiClrEOL;
      WritePrompt(GetPrompt(N));
      AnsiGotoXY(1, ScreenInfo[3].Y);
      AnsiClrEOL;
      if CheckACS(FBase.SysopACS) then
        WritePrompt(GetPrompt(339))
      else
        WritePrompt(GetPrompt(323));
    end;

    { Remove the selection highlight. }
    procedure BarOff;
    begin
      AnsiGotoXY(ScreenInfo[5].X, List[CurPos].yPos);
      SetCol(5);
      Prompt(strZero(CurPos));
    end;

  var
    Ch: Char;  { Input character }
    B: Integer;
    A: Byte;
    Temp: String[45];
  begin
    AllowArrow := True;
    NextPage;
    DrawPage;
    if not Found then begin
      AllowArrow := False;
      Ansi_List := 0;
      Exit;
    end;
    repeat
      if ListSize > 0 then begin
        AnsiGotoXY(ScreenInfo[4].X, List[CurPos].yPos);
        SetCol(4);
        WritePrompt(strZero(CurPos) + '|16');
      end;
      Ch := UpCase(BBSReadKey);
      if IsArrow then begin
        case Ch of
          #72: if CurPos > 1 then begin
                 BarOff;
                 Dec(CurPos);
               end else if CurPage > 1 then begin
                 PrevPage;
                 DrawPage;
                 CurPos := ListSize;
               end;
          #73: if CurPage > 1 then begin
                 PrevPage;
                 DrawPage;
                 CurPos := ListSize;
               end else if ListSize > 0 then begin
                 BarOff;
                 CurPos := 1;
               end;
          #80: if CurPos < ListSize then begin
                 BarOff;
                 Inc(CurPos);
               end else if not LastPage then begin
                 NextPage;
                 DrawPage;
               end;
          #81: if not LastPage then begin
                 NextPage;
                 DrawPage;
               end else if ListSize > 0 then begin
                 BarOff;
                 CurPos := ListSize;
               end;
        end;
      end else begin
        case Ch of
          #13: if ListSize > 0 then begin
                 Seek(FDirFile, List[CurPos].RecPos);
                 Read(FDirFile, FDir);
                 PromptInfo[1] := FDir.FileName;
                 PromptInfo[2] := strComma(FDir.Size);
                 PromptInfo[3] := DateDos2Str(FDir.DateTime, 0);
                 PromptInfo[4] := TimeDos2Str(FDir.DateTime, True);
                 PromptInfo[5] := strI2S(FDir.DLs);
                 GetTransferTime(FDir.Size, B, A);
                 PromptInfo[6] := strI2S(B);
                 PromptInfo[7] := strI2S(A);
                 PromptInfo[8] := FDir.Uploader;
                 ShowScreen('ANSIFINF');
                 if not MenuListing then begin
                   Seek(DataFile, FDir.DescPtr);
                   for A := 1 to FDir.DescLines do begin
                     BlockRead(DataFile, Temp[0], 1);
                     BlockRead(DataFile, Temp[1], Ord(Temp[0]));
                     AnsiGotoXY(ScreenInfo[1].X, ScreenInfo[1].Y + A - 1);
                     if A = 1 then SetCol(1);
                     WritePrompt(Temp);
                     if WhereY >= ScreenInfo[2].Y then Break;
                   end;
                   WritePrompt('|PN');
                   FullRedraw;
                   DrawPage;
                 end;
               end;
          #27: begin
                 Ansi_List := 1;
                 Break;
               end;
          #32: if ListSize > 0 then begin
                 if List[CurPos].Batch then begin
                   for A := 1 to BatchCount do
                     if BatchQueue[A].FileName = List[CurPos].FileName then begin
                       for B := A to BatchCount do
                         BatchQueue[B] := BatchQueue[B + 1];
                       Dec(BatchCount);
                       SetCol(6);
                       PutChar(' ');
                       List[CurPos].Batch := False;
                       UpdateBatch;
                       Break;
                     end;
                 end else if BatchCount < 99 then begin
                   Seek(FDirFile, List[CurPos].RecPos);
                   Read(FDirFile, FDir);
                   case CheckFileLimits(1, FDir.Size div 1024) of
                     0: begin
                          Inc(BatchCount);
                          BatchQueue[BatchCount].FileName := FDir.FileName;
                          if Mode = 1 then
                            BatchQueue[BatchCount].Area := CurrentUser.LastFGroup
                          else
                            BatchQueue[BatchCount].Area := FilePos(FBaseFile);
                          BatchQueue[BatchCount].Size := FDir.Size;
                          SetCol(6);
                          PutChar(Language.TagChar);
                          List[CurPos].Batch := True;
                          UpdateBatch;
                        end;
                     1: PrintMessage(212);
                     2: PrintMessage(312);
                     3: PrintMessage(313);
                   end;
                 end else
                   PrintMessage(314);
               end;
          '?': begin
                 ShowScreen('FLISTHLP');
                 if not MenuListing then begin
                   FullRedraw;
                   DrawPage;
                 end;
               end;
          'N': if Mode > 1 then begin
                 Ansi_List := 2;
                 Break;
               end;
          'V': begin
                 AnsiGotoXY(1, 23);
                 if ArchiveView(FBase.Path + List[CurPos].FileName) then begin
                   FullRedraw;
                   DrawPage;
                 end else
                   PrintMessage(324);
                 AllowArrow := True;
               end;
          'E': if CheckACS(FBase.SysopACS) then begin
                 {$I-} B := FilePos(FBaseFile); {$I+}
                 if IoResult = 0 then
                   Close(FBaseFile)
                 else
                   B := -1;
                 Close(FDirFile);
                 Close(DataFile);
                 DirectoryEditor(List[CurPos].FileName);
                 if B <> -1 then begin
                   Reset(FBaseFile);
                   Seek(FBaseFile, B);
                 end;
                 Reset(FDirFile);
                 Reset(DataFile, 1);
                 FullRedraw;
                 DrawPage;
                 if CurPos > ListSize then CurPos := ListSize;
                 AllowArrow := True;
               end;
        end;
      end;
    until False;
    AnsiGotoXY(1, ScreenInfo[3].Y);
    AnsiClrEOL;
    AllowArrow := False;
  end;

  { Print a plain text file listing. }
  function Ascii_List(Mode: Byte; Data: String): Byte;

    { Draw the heading for the listing. }
    procedure DrawHeader;
    begin
      if Found then begin
        PausePosition := 1;
        if Config.FShowHeader or (CurPage = 1) then
          WriteMCI(GetPrompt(41))
        else
          WriteLine('');
      end;
      PageSize := CurrentUser.ScreenLength - PausePosition - 1;
    end;

    { Print a plain text file entry. }
    function ShowAsciiFile: Boolean;
    var
      A: Byte;
      MaxL: LongInt;  { Result of FDir.DescLines }
      Temp: String;
    begin
      ShowAsciiFile := False;
      if not OkFile then Exit;
      if not Found then begin
        Found := True;
        ShowScreen(FBase.DispFile);
        if Mode > 1 then WriteLine('');
        DrawHeader;
      end;
      if BotDesc = 0 then Inc(BotDesc);
      if BotDesc = 1 then SetFileInfo;
      Seek(DataFile, FDir.DescPtr);
      for A := 1 to FDir.DescLines do begin
        BlockRead(DataFile, Temp[0], 1);
        BlockRead(DataFile, Temp[1], Ord(Temp[0]));
        if A < BotDesc then Continue;
        if Mode = 3 then SearchHighlight(Temp);
        PromptInfo[5] := Temp;
        if A = 1 then
          WriteMCI(GetPrompt(42))
        else
          WriteMCI(GetPrompt(43));
        if PausePosition + 1 >= CurrentUser.ScreenLength then begin
          BotPage := FilePos(FDirFile) - 1;
          MaxL := FDir.DescLines;
          if FBase.ShowUL then Inc(MaxL);
          if A < MaxL then
            BotDesc := A + 1
          else begin
            BotDesc := 0;
            if Eof(FDirFile) then
              LastPage := True
            else
              Inc(BotPage);
          end;
          ShowAsciiFile := True;
          Exit;
        end;
      end;
      BotPage := FilePos(FDirFile) - 1;
      if FBase.ShowUL then begin
        if PausePosition + 1 < CurrentUser.ScreenLength then begin
          PromptInfo[1] := FDir.Uploader;
          PromptInfo[2] := strI2S(FDir.DLs);
          WriteMCI(GetPrompt(45));
          BotDesc := 0;
          if PausePosition + 1 >= CurrentUser.ScreenLength then begin
            ShowAsciiFile := True;
            Inc(BotPage);
          end;
        end else begin
          BotDesc := FDir.DescLines + 1;
          ShowAsciiFile := True;
          Exit;
        end;
      end else
        BotDesc := 0;
      if Eof(FDirFile) then LastPage := True;
    end;

    { Render the current page of entries. }
    procedure DrawPage;
    begin
      Seek(FDirFile, TopPage);
      if TopDesc > 1 then Read(FDirFile, FDir);
      BotDesc := TopDesc;
      ListSize := 0;
      repeat
        if Eof(FDirFile) and (BotDesc > 1) then begin
          DrawHeader;
          if ShowAsciiFile then ;
          Exit;
        end else begin
          if Eof(FDirFile) then begin
            LastPage := True;
            Exit;
          end else
            DrawHeader;
          while not Eof(FDirFile) do begin
            if BotDesc < 2 then Read(FDirFile, FDir);
            if ShowAsciiFile then Exit;
          end;
        end;
      until False;
    end;

  var
    A: Byte;
    B: Byte;
    OkSave: Byte;  { Ready to store changes }
  begin
    NextPage;
    DrawPage;
    if not Found then begin
      Ascii_List := 0;
      Exit;
    end;
    repeat
      WritePrompt(GetPrompt(44));
      case ReadChoice(#13'FNPQV', True) of
        'F': begin
               repeat
                 if BatchCount = 99 then begin
                   WriteMCI(GetPrompt(46));
                   Break;
                 end;
                 WritePrompt(GetPrompt(357));
                 A := strS2I(ReadInput(2, 2, 12, ''));
                 if (A < 1) or (A > ListSize) then Break;
                 OkSave := 0;
                 Seek(FDirFile, List[A].RecPos);
                 Read(FDirFile, FDir);
                 for A := 1 to BatchCount do
                   if FDir.FileName = BatchQueue[A].FileName then begin
                     PromptInfo[1] := FDir.FileName;
                     PromptInfo[2] := strComma(BatchQueue[A].Size);
                     WriteMCI(GetPrompt(54));
                     for B := A to BatchCount do
                       BatchQueue[B] := BatchQueue[B + 1];
                     Dec(BatchCount);
                     OkSave := 2;
                   end;
                 if OkSave = 0 then
                   case CheckFileLimits(1, FDir.Size div 1024) of
                     0: OkSave := 1;
                     1: WriteMCI(GetPrompt(224));
                     2: WriteMCI(GetPrompt(58));
                     3: WriteMCI(GetPrompt(211));
                   end;
                 if OkSave = 1 then begin
                   PromptInfo[1] := FDir.FileName;
                   PromptInfo[2] := strComma(FDir.Size);
                   WriteMCI(GetPrompt(50));
                   Inc(BatchCount);
                   BatchQueue[BatchCount].FileName := FDir.FileName;
                   BatchQueue[BatchCount].Size := FDir.Size;
                   if Mode = 1 then
                     BatchQueue[BatchCount].Area := CurrentUser.LastFGroup
                   else
                     BatchQueue[BatchCount].Area := FilePos(FBaseFile);
                 end;
               until False;
               DrawPage;
             end;
        #13, 'N': if LastPage then
                    Break
                  else begin
                    NextPage;
                    DrawPage;
                  end;
        'P': begin
               PrevPage;
               DrawPage;
             end;
        'Q': begin
               Ascii_List := 1;
               Exit;
             end;
        'V': begin
               WritePrompt(GetPrompt(358));
               A := strS2I(ReadInput(2, 2, 12, ''));
               if (A > 0) and (A <= ListSize) then
                 if not ArchiveView(FBase.Path + List[A].FileName) then
                   WriteMCI(GetPrompt(191));
               DrawPage;
             end;
      end;
    until False;
    WriteLine('');
    Ascii_List := 2;
    if not Found then Ascii_List := 0;
  end;

begin
  if FBase.FileName = '' then begin
    WriteMCI(GetPrompt(38));
    Exit;
  end;
  if not CheckACS(FBase.ListACS) then begin
    WriteMCI(GetPrompt(39));
    Exit;
  end;
  if (Mode = 1) and (Data = 'SEARCH') then begin
    WritePrompt(GetPrompt(195));
    Data := ReadInput(12, 12, 12, '*.*');
    if Data = '' then Exit;
  end;
  SetNodeAction(GetPrompt(350));
  Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
  {$I-} Reset(FDirFile); {$I+}
  if IoResult <> 0 then Exit;
  if IoResult <> 0 then begin
    if Mode = 1 then WriteMCI(GetPrompt(40));
    Exit;
  end;
  if Eof(FDirFile) then begin
    if Mode = 1 then WriteMCI(GetPrompt(40));
    Close(FDirFile);
    Exit;
  end;
  Assign(DataFile, Config.DataPath + FBase.FileName + '.DES');
  {$I-} Reset(DataFile, 1); {$I+}
  if IoResult <> 0 then ReWrite(DataFile, 1);
  TopPage := 0;
  BotPage := 0;
  TopDesc := 0;
  BotDesc := 0;
  CurPos := 1;
  CurPage := 0;
  Found := False;
  LastPage := False;
  if (CurrentUser.FileList = 1) and (Graphics > 0) then
    ListFiles := Ansi_List(Mode, Data)
  else
    ListFiles := Ascii_List(Mode, Data);
  Close(FDirFile);
  Close(DataFile);
end;

{ Accept an uploaded file. }
procedure UploadFile;
var
  FileName: String;  { File name }
  A: Byte;
  Old: FBaseRec;  { File area settings }
  TempFile: File;  { Working binary file }
  UnusedFlag: Boolean;
  Temp: String;
  UnusedStr: String;
  D: DirStr;
  N: NameStr;
  E: ExtStr;
begin
  if FBase.FileName = '' then begin
    WriteMCI(GetPrompt(38));
    Exit;
  end;
  if not CheckACS(FBase.ULACS) then begin
    WriteMCI(GetPrompt(68));
    Exit;
  end;
  if FBase.IsCDROM then begin
    WriteMCI(GetPrompt(80));
    Exit;
  end;
  if Config.FreeUL > 0 then begin
    FSplit(FBase.Path, D, N, E);
    if DiskFree(Ord(UpCase(D[1])) - 64) div 1024 < Config.FreeUL then begin
      WriteMCI(GetPrompt(81));
      Exit;
    end;
  end;
  ShowScreen('UPLOAD');
  WritePrompt(GetPrompt(343));
  FileName := ReadInput(12, 12, 12, '');
  if FileName = '' then Exit;
  if (Pos('*', FileName) > 0) or (Pos('?', FileName) > 0) then begin
    WriteMCI(GetPrompt(69));
    Exit;
  end;
  WritePrompt(GetPrompt(70));
  Old := FBase;
  Reset(FBaseFile);
  while not Eof(FBaseFile) do begin
    Read(FBaseFile, FBase);
    Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
    {$I-} Reset(FDirFile); {$I+}
    if IoResult <> 0 then ReWrite(FDirFile);
    while not Eof(FDirFile) do begin
      Read(FDirFile, FDir);
      if (not (ffDeleted in FDir.Flags)) and (FDir.FileName = FileName) then begin
        WriteMCI(GetPrompt(205));
        Close(FDirFile);
        Close(FBaseFile);
        FBase := Old;
        Exit;
      end;
    end;
    Close(FDirFile);
  end;
  Close(FBaseFile);
  FBase := Old;
  WriteMCI(GetPrompt(71));
  PromptInfo[1] := strI2S(Config.MaxFileDesc);
  WriteMCI(GetPrompt(72));
  FDir.DescLines := Config.MaxFileDesc;
  for A := 1 to Config.MaxFileDesc do begin
    PromptInfo[1] := strZero(A);
    WritePrompt(GetPrompt(207));
    MessageState.Lines[A] := ReadInput(45, 45, 11, '');
    if MessageState.Lines[A] = '' then begin
      FDir.DescLines := Pred(A);
      Break;
    end;
  end;
  if Config.UploadBase > 0 then begin
    Reset(FBaseFile);
    {$I-} Seek(FBaseFile, Config.UploadBase - 1); {$I+}
    if IoResult = 0 then begin
      Read(FBaseFile, FBase);
      if not CheckACS(FBase.ListACS) then FBase := Old;
    end;
    Close(FBaseFile);
  end;
  if not LocalMode then begin
    if SelectProtocol(False) then begin
      ExecuteProtocol(FBase.Path + FileName, True);
      PromptInfo[1] := FileName;
      if dszSearch(FileName, True) then begin
        WriteMCI(GetPrompt(83));
        SetEditorStatus('Uploaded: ' + FileName + ' to ' + FBase.Name);
      end else begin
        WriteMCI(GetPrompt(84));
        SetEditorStatus('Failed Upload: ' + FileName + ' to ' + FBase.Name);
        if FileErase(FBase.Path + FileName) then ;
        FBase := Old;
        Exit;
      end;
    end else begin
      FBase := Old;
      Exit;
    end;
  end;
  if Config.ImportDIZ then
    if ImportDIZ(FileName) then ;
  if FDir.DescLines = 0 then begin
    MessageState.Lines[1] := GetPrompt(208);
    FDir.DescLines := 1;
  end;
  Assign(TempFile, Config.DataPath + FBase.FileName + '.DES');
  {$I-} Reset(TempFile, 1); {$I+}
  if IoResult <> 0 then ReWrite(TempFile, 1);
  FDir.DescPtr := FileSize(TempFile);
  Seek(TempFile, FDir.DescPtr);
  for A := 1 to FDir.DescLines do
    BlockWrite(TempFile, MessageState.Lines[A][0], Length(MessageState.Lines[A]) + 1);
  Close(TempFile);
  FDir.FileName := FileName;
  FDir.DateTime := CurDateDos;
  FDir.Uploader := CurrentUser.Handle;
  FDir.Flags := [];
  FDir.DLs := 0;
  Assign(TempFile, FBase.Path + FileName);
  {$I-} Reset(TempFile, 1); {$I+}
  if IoResult = 0 then begin
    FDir.Size := FileSize(TempFile);
    Close(TempFile);
  end else begin
    FDir.Flags := FDir.Flags + [ffOffline];
    FDir.Size := 0;
  end;
  if not CheckACS(Config.ACSValidate) then
    FDir.Flags := FDir.Flags + [ffInvalid];
  if Config.TestUploads and (Config.TestCmdLine <> '') then begin
    WritePrompt(GetPrompt(206));
    Temp := '';
    for A := 1 to Length(Config.TestCmdLine) do
      if Config.TestCmdLine[A] = '%' then begin
        Inc(A);
        if Config.TestCmdLine[A] = '1' then Temp := Temp + strI2S(Modem.ComPort) else
        if Config.TestCmdLine[A] = '2' then Temp := Temp + strI2S(Modem.BaudRate) else
        if Config.TestCmdLine[A] = '3' then Temp := Temp + FBase.Path + FileName;
      end else
        Temp := Temp + Config.TestCmdLine[A];
    if ShellDOS(Temp) <> Config.TestPassLevel then begin
      WriteMCI(GetPrompt(35));
      SetEditorStatus(FileName + ' has failed the upload test');
      FDir.Flags := FDir.Flags + [ffFailed];
    end else
      WriteMCI(GetPrompt(55));
  end;
  Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
  {$I-} Reset(FDirFile); {$I+}
  if IoResult <> 0 then ReWrite(FDirFile);
  Seek(FDirFile, FileSize(FDirFile));
  Write(FDirFile, FDir);
  Close(FDirFile);
  Inc(CurrentUser.ULs);
  Inc(CurrentUser.ULk, FDir.Size div 1024);
  WriteMCI(GetPrompt(75));
  FBase := Old;
end;

{ Check the temporary copy of the file. }
function CopiedToTemp(FName: String): Boolean;
var
  Copied: Boolean;  { Temporary copy created }
  D: DirStr;
  N: NameStr;
  E: ExtStr;
begin
  Copied := False;
  if FBase.IsCDROM then begin
    Copied := True;
    FSplit(TempPath, D, N, E);
    if Config.FreeCDROM > 0 then
      Copied := DiskFree(Ord(UpCase(D[1])) - 64) div 1024 >= Config.FreeCDROM;
    if Copied then
      Copied := DiskFree(Ord(UpCase(D[1])) - 64) >= FDir.Size;
    if Copied then begin
      PromptInfo[1] := FName;
      WriteMCI(GetPrompt(82));
      Copied := FileCopy(FBase.Path + FName, TempPath + FName);
    end;
  end;
  CopiedToTemp := Copied;
end;

{ Process the requested download. }
procedure DownloadFile;
var
  FName: String[12];  { File name }
  Dir: String[40];  { Directory path }
  Min: Integer;  { Argument to GetTransferTime }
  Sec: Byte;  { Argument to GetTransferTime }
begin
  if FBase.FileName = '' then begin
    WriteMCI(GetPrompt(38));
    Exit;
  end;
  if not CheckACS(FBase.DLACS) then begin
    WriteMCI(GetPrompt(76));
    Exit;
  end;
  WritePrompt(GetPrompt(344));
  FName := ReadInput(12, 12, 12, '');
  if FName = '' then Exit;
  WriteMCI(GetPrompt(77));
  Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
  {$I-} Reset(FDirFile); {$I+}
  if IoResult <> 0 then ReWrite(FDirFile);
  while not Eof(FDirFile) do begin
    Read(FDirFile, FDir);
    if (FDir.FileName = FName) and (not (ffDeleted in FDir.Flags)) then begin
      case CheckFileLimits(1, FDir.Size div 1024) of
        0: begin
             PromptInfo[1] := FDir.FileName;
             PromptInfo[2] := strComma(FDir.Size);
             PromptInfo[3] := FDir.Uploader;
             PromptInfo[4] := DateDos2Str(FDir.DateTime, 0);
             PromptInfo[5] := strI2S(FDir.DLs);
             GetTransferTime(FDir.Size, Min, Sec);
             PromptInfo[6] := strI2S(Min);
             PromptInfo[7] := strI2S(Sec);
             WritePrompt(GetPrompt(78));
             if CopiedToTemp(FName) then
               Dir := TempPath
             else
               Dir := FBase.Path;
             if SendFile(Dir + FName) then begin
               SetEditorStatus('Downloaded: ' + FDir.FileName);
               Inc(CurrentUser.DLs);
               Inc(CurrentUser.DLsToday);
               Inc(CurrentUser.DLk, FDir.Size div 1024);
               Inc(CurrentUser.DLkToday, FDir.Size div 1024);
               Inc(FDir.DLs);
               Seek(FDirFile, FilePos(FDirFile) - 1);
               Write(FDirFile, FDir);
             end else
               SetEditorStatus('Download of ' + FDir.FileName + ' FAILED');
             if FileErase(TempPath + FName) then ;
           end;
        1: WriteMCI(GetPrompt(224));
        2: WriteMCI(GetPrompt(58));
        3: WriteMCI(GetPrompt(211));
      end;
      Close(FDirFile);
      Exit;
    end;
  end;
  Close(FDirFile);
  WriteMCI(GetPrompt(51));
end;

{ Send the queued downloads. }
procedure DownloadBatch;
var
  A: Byte;
  K: LongInt;
  M: Integer;
  FL: Text;  { Archive file list }
  Dir: String[40];  { Directory path }
  Old: FBaseRec;  { File area settings }
begin
  K := 0;
  for A := 1 to BatchCount do
    Inc(K, BatchQueue[A].Size);
  GetTransferTime(K, M, A);
  PromptInfo[1] := strI2S(BatchCount);
  PromptInfo[2] := strComma(K);
  PromptInfo[3] := strI2S(M);
  PromptInfo[4] := strI2S(A);
  WriteMCI(GetPrompt(79));
  if not SelectProtocol(True) then Exit;
  Reset(FBaseFile);
  Assign(FL, TempPath + 'BATCH.LST');
  ReWrite(FL);
  for A := 1 to BatchCount do begin
    Seek(FBaseFile, BatchQueue[A].Area - 1);
    Read(FBaseFile, Old);
    FDir.Size := BatchQueue[A].Size;
    if CopiedToTemp(BatchQueue[A].FileName) then
      Dir := TempPath
    else
      Dir := Old.Path;
    WriteLn(FL, Dir + BatchQueue[A].FileName);
  end;
  Close(FBaseFile);
  Close(FL);
  ExecuteProtocol(TempPath + 'BATCH.LST', False);
  Reset(FBaseFile);
  WriteLine('');
  for A := 1 to BatchCount do begin
    PromptInfo[1] := BatchQueue[A].FileName;
    if dszSearch(BatchQueue[A].FileName, False) then begin
      SetEditorStatus('Download: ' + BatchQueue[A].FileName);
      WriteMCI(GetPrompt(83));
      Inc(CurrentUser.DLs);
      Inc(CurrentUser.DLsToday);
      Inc(CurrentUser.DLk, BatchQueue[A].Size div 1024);
      Inc(CurrentUser.DLkToday, BatchQueue[A].Size div 1024);
      Seek(FBaseFile, BatchQueue[A].Area - 1);
      Read(FBaseFile, Old);
      Assign(FDirFile, Config.DataPath + Old.FileName + '.DIR');
      Reset(FDirFile);
      while not Eof(FDirFile) do begin
        Read(FDirFile, FDir);
        if (FDir.FileName = BatchQueue[A].FileName) and (not (ffDeleted in FDir.Flags)) then begin
          Inc(FDir.DLs);
          Seek(FDirFile, FilePos(FDirFile) - 1);
          Write(FDirFile, FDir);
          Break;
        end;
      end;
      Close(FDirFile);
    end else begin
      SetEditorStatus('Download: ' + BatchQueue[A].FileName + ' FAILED');
      WriteMCI(GetPrompt(84));
    end;
  end;
  Close(FBaseFile);
  BatchCount := 0;
  DirClean(TempPath);
end;

{ Search directory entries. }
procedure FileSearch;
var
  Str: String[40];
  Done: Boolean;  { Loop exit flag }
  Found: Boolean;  { Match located }
  All: Boolean;

  { Search the selected file area. }
  procedure Scan_Base;
  begin
    PromptInfo[1] := FBase.Name;
    Backspace(WhereX, True);
    WritePrompt(GetPrompt(87));
    case ListFiles(3, Str) of
      0: Found := False;
      1: begin
           Done := True;
           Found := True;
         end;
      2: Found := True;
    end;
  end;

var
  Old: FBaseRec;  { File area settings }
begin
  Old := FBase;
  Found := False;
  Done := False;
  All := False;
  ShowScreen('FSEARCH');
  WritePrompt(GetPrompt(196));
  Str := ReadInput(40, 40, 12, '');
  if Str = '' then Exit;
  SetEditorStatus('File search: "' + Str + '"');
  All := ReadYesNo(GetPrompt(197), True);
  if All then
    SkipBaseACS := ReadYesNo(GetPrompt(64), True);
  if All then begin
    WriteLine('');
    Reset(FBaseFile);
    while (not Eof(FBaseFile)) and (not Done) do begin
      Found := False;
      Read(FBaseFile, FBase);
      if CheckACS(FBase.ListACS) then Scan_Base;
    end;
    Close(FBaseFile);
  end else begin
    WriteLine('');
    Reset(FBaseFile);
    Scan_Base;
    Close(FBaseFile);
  end;
  if not Found then WriteMCI('|CR');
  WriteMCI(GetPrompt(198));
  FBase := Old;
  SkipBaseACS := False;
end;

{ Scan for files added since the last check. }
procedure NewFileScan(C: Char);
var
  TempFBase: FBaseRec;  { File area settings }
  Found: Boolean;  { Match located }
  Done: Boolean;  { Loop exit flag }
  NewFiles: Boolean;  { Limit to recent files }

  { Scan the active area for new files. }
  procedure Scan_Current_Base;
  begin
    PromptInfo[1] := FBase.Name;
    Backspace(WhereX, True);
    WritePrompt(GetPrompt(87));
    case ListFiles(2, '') of
      0: Found := False;
      1: begin
           Done := True;
           Found := True;
           NewFiles := True;
         end;
      2: begin
           Found := True;
           NewFiles := True;
         end;
    end;
    FScan.Date := CurDateDos;
    SetFileScan;
  end;

var
  Global: Boolean;  { Apply across areas }
begin
  TempFBase := FBase;
  Done := False;
  Found := False;
  NewFiles := False;
  SetEditorStatus('Scan for new files');
  case C of
    'G': Global := True;
    'C': Global := False;
    'A': begin
           Global := True;
           SkipBaseACS := True;
         end;
  else
    Global := ReadYesNo(GetPrompt(86), True);
  end;
  WriteLine('');
  if Global then begin
    Reset(FBaseFile);
    while (not Eof(FBaseFile)) and (not Done) do begin
      Read(FBaseFile, FBase);
      GetFileScan;
      if FScan.Active and CheckACS(FBase.ListACS) then Scan_Current_Base;
    end;
    Close(FBaseFile);
  end else begin
    if FBase.FileName = '' then
      WriteMCI(GetPrompt(38))
    else begin
      GetFileScan;
      Reset(FBaseFile);
      Scan_Current_Base;
      Close(FBaseFile);
    end;
  end;
  if not Found then WriteMCI('|CR');
  if NewFiles then
    WriteMCI(GetPrompt(89))
  else
    WriteMCI(GetPrompt(88));
  SkipBaseACS := False;
  FBase := TempFBase;
end;

{ Edit file directory entries. }
procedure DirectoryEditor(Mask: Str12);

  { Advance to the next directory entry. }
  function Get_Next_File(Back: Boolean): Boolean;
  var
    Old: FDirRec;  { Saved FDir }
    Pos: LongInt;  { Byte offset }
  begin
    Old := FDir;
    Pos := FilePos(FDirFile);
    Get_Next_File := True;
    repeat
      if (EOF(FDirFile) and not Back) or ((FilePos(FDirFile) = 1) and Back) then begin
        FDir := Old;
        Seek(FDirFile, Pos);
        Get_Next_File := False;
        Exit;
      end;
      if Back then Seek(FDirFile, FilePos(FDirFile) - 2);
      Read(FDirFile, FDir);
      if not (ffDeleted in FDir.Flags) and WildcardMatch(Mask, FDir.FileName) then
        Break;
    until False;
  end;

var
  DataFile: File;  { Stream for Config.DataPath }
  DataFile2: File;  { Working binary file }
  A: Integer;
  B: Integer;
  Ch: Char;  { Input character }
  Temp: String;
  Old: FBaseRec;  { File area settings }
  TF: Text;  { Stream for FBase.Path }
begin
  if FBase.FileName = '' then begin
    WriteMCI(GetPrompt(38));
    Exit;
  end;
  if not CheckACS(FBase.SysopACS) then begin
    WriteMCI(GetPrompt(39));
    Exit;
  end;
  if Mask = '' then begin
    WritePrompt(GetPrompt(195));
    Mask := ReadInput(12, 12, 12, '*.*');
  end;
  SetEditorStatus('File DIR editor');
  Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
  {$I-} Reset(FDirFile); {$I+}
  if IOResult <> 0 then begin
    WriteMCI(GetPrompt(40));
    Exit;
  end;
  if EOF(FDirFile) then begin
    WriteMCI(GetPrompt(40));
    Close(FDirFile);
    Exit;
  end;
  Assign(DataFile, Config.DataPath + FBase.FileName + '.DES');
  {$I-} Reset(DataFile, 1); {$I+}
  if IOResult <> 0 then Rewrite(DataFile, 1);
  if Get_Next_File(False) then begin
    repeat
      WritePrompt('|14|CLFile DIR Editor: ' + strI2S(FilePos(FDirFile)) +
        ' of ' + strI2S(FileSize(FDirFile)) + ' [' + Mask + ']' +
        '|CR|CR|03#. File Name : |14');
      Prompt(strPadR(FDir.FileName, 19, ' '));
      WriteMCI('|033. Uploader  : |11' + FDir.Uploader);
      WritePrompt('|031. Size      : |11' + strPadR(strComma(FDir.Size) + ' bytes', 19, ' '));
      WriteMCI('|034. Downloads : |11' + strI2S(FDir.DLs));
      WritePrompt('|032. Date      : |11' + strPadR(DateDos2Str(FDir.DateTime, 0), 19, ' '));
      WritePrompt('|035. Status    : |11');
      Temp := '';
      if ffDeleted in FDir.Flags then
        Temp := '|12DELETED'
      else begin
        if ffInvalid in FDir.Flags then Temp := 'Invalid ';
        if ffOffline in FDir.Flags then Temp := Temp + 'Offline ';
        if ffFailed in FDir.Flags then Temp := Temp + 'Failed ';
        if ffFree in FDir.Flags then Temp := Temp + 'Free';
        if Temp = '' then Temp := 'Normal';
      end;
      WriteMCI(Temp);
      WriteMCI('|CR|03!. Description: '#218'|$D47'#196#191);
      Seek(DataFile, FDir.DescPtr);
      for A := 1 to 11 do begin
        Temp := '';
        if A <= FDir.DescLines then begin
          BlockRead(DataFile, Temp[0], 1);
          BlockRead(DataFile, Temp[1], Ord(Temp[0]));
        end;
        WriteLine(strRep(' ', 16) + #179' ' + strPadR(Temp, 46, ' ') + #179);
      end;
      WriteMCI('|$D16 '#192' Lines: ' + strPadL(strI2S(FDir.DescLines), 2, '0') + ' |$D36'#196#217);
      WritePrompt('|CR|09([) Previous (]) Next         (D) Delete     (I) Import DIZ     (U) Update DIZ' +
        '|CR(M) Move     (V) View Archive (E) Email ULer (Q) Quit: ');
      case ReadChoice('12345[]#DEIMQUV!', True) of
        '#': begin
               Temp := EditInput(16, 3, 12, 12, 12, FDir.FileName);
               if not FBase.IsCDROM then
                 if (Temp <> FDir.FileName) and (Temp <> '') then begin
                   if not FileExist(FBase.Path + Temp) then begin
                     Assign(TF, FBase.Path + FDir.FileName);
                     {$I-} Rename(TF, FBase.Path + Temp); {$I+}
                     if IOResult = 0 then FDir.FileName := Temp;
                   end;
                 end;
             end;
        'D': begin
               if ReadYesNo('|CR|12Delete this entry? |11', False) then begin
                 FDir.Flags := FDir.Flags + [ffDeleted];
                 if FileExist(FBase.Path + FDir.FileName) then
                   if ReadYesNo('|12Delete ' + FBase.Path + FDir.FileName + '? |11', False) then
                     if FileErase(FBase.Path + FDir.FileName) then ;
               end else
                 FDir.Flags := FDir.Flags - [ffDeleted];
               Seek(FDirFile, FilePos(FDirFile) - 1);
               Write(FDirFile, FDir);
             end;
        'E': if ExecuteCommand('MW', FDir.Uploader) then ;
        'I': begin
               WriteMCI('|CR|14Importing FILE_ID.DIZ...');
               if ImportDIZ(FDir.FileName) then begin
                 FDir.DescPtr := FileSize(DataFile);
                 Seek(DataFile, FDir.DescPtr);
                 for A := 1 to FDir.DescLines do
                   BlockWrite(DataFile, MessageState.Lines[A][0], Length(MessageState.Lines[A]) + 1);
               end;
             end;
        'M': begin
               SkipBaseACS := True;
               repeat
                 WritePrompt('|CR|09Move to which base (?/List): ');
                 Temp := ReadInput(4, 4, 12, '');
                 if Temp = '?' then begin
                   Old := FBase;
                   if ListFileAreas(False) = 0 then ;
                   FBase := Old;
                 end else begin
                   Reset(FBaseFile);
                   B := strS2I(Temp);
                   if (B > 0) and (B <= FileSize(FBaseFile)) then begin
                     WritePrompt('|CR|14Moving |15' + FDir.FileName + '|14: ');
                     Old := FBase;
                     Seek(FBaseFile, B - 1);
                     Read(FBaseFile, FBase);
                     if not FileCopy(Old.Path + FDir.FileName, FBase.Path + FDir.FileName) then begin
                       WritePrompt('ERROR|CR|CR|PA');
                       FBase := Old;
                       Break;
                     end;
                     if FileErase(Old.Path + FDir.FileName) then ;
                     A := FilePos(FDirFile);
                     Close(FDirFile);
                     Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
                     {$I-} Reset(FDirFile); {$I+}
                     if IOResult <> 0 then Rewrite(FDirFile);
                     Assign(DataFile2, Config.DataPath + FBase.FileName + '.DES');
                     {$I-} Reset(DataFile2, 1); {$I+}
                     if IOResult <> 0 then Rewrite(DataFile2, 1);
                     Seek(DataFile, FDir.DescPtr);
                     FDir.DescPtr := FileSize(DataFile2);
                     Seek(DataFile2, FDir.DescPtr);
                     for B := 1 to FDir.DescLines do begin
                       BlockRead(DataFile, Temp[0], 1);
                       BlockRead(DataFile, Temp[1], Ord(Temp[0]));
                       BlockWrite(DataFile2, Temp[0], Length(Temp) + 1);
                     end;
                     Close(DataFile2);
                     Seek(FDirFile, FileSize(FDirFile));
                     Write(FDirFile, FDir);
                     Close(FDirFile);
                     FBase := Old;
                     Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
                     Reset(FDirFile);
                     Seek(FDirFile, A - 1);
                     Read(FDirFile, FDir);
                     FDir.Flags := FDir.Flags + [ffDeleted];
                   end;
                   Close(FBaseFile);
                   Break;
                 end;
               until False;
               SkipBaseACS := False;
             end;
        'Q': begin
               Seek(FDirFile, FilePos(FDirFile) - 1);
               Write(FDirFile, FDir);
               Break;
             end;
        'U': begin
               WriteMCI('|CR|14Updating FILE_ID.DIZ...');
               Assign(TF, TempPath + 'FILE_ID.DIZ');
               Rewrite(TF);
               Seek(DataFile, FDir.DescPtr);
               for B := 1 to FDir.DescLines do begin
                 BlockRead(DataFile, Temp[0], 1);
                 BlockRead(DataFile, Temp[1], Ord(Temp[0]));
                 WriteLn(TF, Temp);
               end;
               Close(TF);
               ExecuteArchive(FBase.Path + FDir.FileName, '', TempPath + 'FILE_ID.DIZ', 1);
               if FileErase(TempPath + 'FILE_ID.DIZ') then ;
             end;
        'V': if not ArchiveView(FBase.Path + FDir.FileName) then WriteMCI(GetPrompt(191));
        '[': begin
               Seek(FDirFile, FilePos(FDirFile) - 1);
               Write(FDirFile, FDir);
               if not Get_Next_File(True) then ;
             end;
        ']': begin
               Seek(FDirFile, FilePos(FDirFile) - 1);
               Write(FDirFile, FDir);
               if not Get_Next_File(False) then ;
             end;
        '!': begin
               Seek(DataFile, FDir.DescPtr);
               if FDir.DescLines > Config.MaxFileDesc then FDir.DescLines := Config.MaxFileDesc;
               for A := 1 to FDir.DescLines do begin
                 BlockRead(DataFile, MessageState.Lines[A][0], 1);
                 BlockRead(DataFile, MessageState.Lines[A][1], Ord(MessageState.Lines[A][0]));
               end;
               if Editor(FDir.DescLines, 45, Config.MaxFileDesc, True, False) then begin
                 FDir.DescPtr := FileSize(DataFile);
                 Seek(DataFile, FDir.DescPtr);
                 for A := 1 to FDir.DescLines do
                   BlockWrite(DataFile, MessageState.Lines[A][0], Length(MessageState.Lines[A]) + 1);
               end;
             end;
        '1': begin
               WritePrompt('Size: ');
               FDir.Size := strS2I(ReadInput(8, 8, 12, strI2S(FDir.Size)));
             end;
        '2': FDir.DateTime := DateStr2Dos(EditInput(16, 5, 8, 8, 15, DateDos2Str(FDir.DateTime, 0)));
        '3': FDir.Uploader := EditInput(50, 3, 30, 30, 18, FDir.Uploader);
        '4': FDir.DLs := strS2I(EditInput(50, 4, 4, 4, 12, strI2S(FDir.DLs)));
        '5': begin
               WritePrompt('|CRFlags: F(a)iled, (F)ree, (O)ffline, (U)nvalidated, (Q)uit: ');
               case ReadChoice('AFOUQ', True) of
                 'A': if ffFailed in FDir.Flags then
                        FDir.Flags := FDir.Flags - [ffFailed]
                      else
                        FDir.Flags := FDir.Flags + [ffFailed];
                 'F': if ffFree in FDir.Flags then
                        FDir.Flags := FDir.Flags - [ffFree]
                      else
                        FDir.Flags := FDir.Flags + [ffFree];
                 'O': if ffOffline in FDir.Flags then
                        FDir.Flags := FDir.Flags - [ffOffline]
                      else
                        FDir.Flags := FDir.Flags + [ffOffline];
                 'U': if ffInvalid in FDir.Flags then
                        FDir.Flags := FDir.Flags - [ffInvalid]
                      else
                        FDir.Flags := FDir.Flags + [ffInvalid];
               end;
             end;
      end;
    until False;
  end;
  Close(FDirFile);
  Close(DataFile);
end;

{ Register files in bulk. }
procedure MassUpload;
var
  Done: Boolean;  { Loop exit flag }
  Found: Boolean;  { Match located }

  { Process one file area. }
  procedure Do_Area;
  var
    A: Byte;
    Skip: Boolean;  { Skip this entry }
    DataFile: File;  { Stream for Config.DataPath }
    DirInfo: SearchRec;  { DOS directory search result }
    Old: FBaseRec;  { File area settings }
    AutoArea: Boolean;  { Select area automatically }
  begin
    if FBase.FileName = '' then Exit;
    if Found then WriteLine('');
    AutoArea := False;
    Found := False;
    WriteMCI('|03Processing |14|FB|03...');
    FindFirst(FBase.Path + '*.*', Archive, DirInfo);
    while DosError = 0 do begin
      Skip := False;
      Old := FBase;
      Reset(FBaseFile);
      while not Skip and not EOF(FBaseFile) do begin
        Read(FBaseFile, FBase);
        Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
        {$I-} Reset(FDirFile); {$I+}
        if IOResult <> 0 then Rewrite(FDirFile);
        while not Skip and not EOF(FDirFile) do begin
          Read(FDirFile, FDir);
          if not (ffDeleted in FDir.Flags) and (FDir.FileName = DirInfo.Name) then
            Skip := True;
        end;
        Close(FDirFile);
      end;
      FBase := Old;
      if not Skip then begin
        if not Found then WriteLine('');
        Found := True;
        WritePrompt('|03Upload |14' + strPadR(DirInfo.Name, 12, ' '));
      end;
      if not AutoArea and not Skip then begin
        WritePrompt('|03? (Y)es, (N)o, (A)uto, (S)kip, (Q)uit: ');
        case ReadChoice('YNASQ', True) of
          'A': AutoArea := True;
          'N': Skip := True;
          'Q': begin
                 Done := True;
                 Exit;
               end;
          'S': Exit;
        end;
      end else
        if not Skip then WriteLine('');
      if not Skip then begin
        FDir.FileName := DirInfo.Name;
        FDir.Size := DirInfo.Size;
        FDir.DateTime := CurDateDos;
        FDir.Uploader := CurrentUser.Handle;
        FDir.DLs := 0;
        FDir.Flags := [];
        FDir.DescLines := 0;
        if Config.ImportDIZ then
          if ImportDIZ(DirInfo.Name) then ;
        if FDir.DescLines = 0 then begin
          MessageState.Lines[1] := GetPrompt(208);
          FDir.DescLines := 1;
        end;
        Assign(DataFile, Config.DataPath + FBase.FileName + '.DES');
        {$I-} Reset(DataFile, 1); {$I+}
        if IOResult <> 0 then Rewrite(DataFile, 1);
        FDir.DescPtr := FileSize(DataFile);
        Seek(DataFile, FDir.DescPtr);
        for A := 1 to FDir.DescLines do
          BlockWrite(DataFile, MessageState.Lines[A][0], Length(MessageState.Lines[A]) + 1);
        Close(DataFile);
        Assign(FDirFile, Config.DataPath + FBase.FileName + '.DIR');
        {$I-} Reset(FDirFile); {$I+}
        if IOResult <> 0 then Rewrite(FDirFile);
        Seek(FDirFile, FileSize(FDirFile));
        Write(FDirFile, FDir);
        Close(FDirFile);
      end;
      FindNext(DirInfo);
    end;
  end;

var
  Old: FBaseRec;  { File area settings }
  Pos: LongInt;  { Byte offset }
begin
  SetEditorStatus('Mass upload');
  Old := FBase;
  Done := False;
  Reset(FBaseFile);
  if ReadYesNo('|CR|12Upload files in all directories? |11', True) then begin
    while not Done and not EOF(FBaseFile) do begin
      Read(FBaseFile, FBase);
      Pos := FilePos(FBaseFile);
      Do_Area;
      Seek(FBaseFile, Pos);
    end;
  end else
    Do_Area;
  Close(FBaseFile);
  FBase := Old;
end;

end.
