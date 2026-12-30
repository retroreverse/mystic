unit Records;

interface

{ Mystic 1.05 on-disk records. Field names follow the later Mystic donor
  where the 1.05 editor and install data agree. }
type
  RecArchive = packed record
    Desc: String[20];
    Ext: String[3];
    Pack, Unpack, View: String[60];
  end;

  RecProtocol = packed record
    Key: Char;
    Desc: String[25];
    Batch: Boolean;
    RecvCmd, SendCmd: String[60];
  end;

  EventRec = packed record
    Active: Boolean;
    Name: String[30];
    Forced: Boolean;
    ErrLevel: Byte;
    ExecTime: Integer;
    Warning: Byte;
    Offhook: Boolean;
    Node: Byte;
    LastRan: LongInt;
  end;

  AccessFlags = set of 'A'..'Z';

  SecurityRec = packed record
    Desc: String[30];
    TimeLimit, CallsPerDay, DownloadsPerDay, DownloadKB, BankMinutes: Integer;
    Ratio: Byte;
    KBRatio: Integer;
    UpgradeFlags: AccessFlags;
    HardUpgrade: Boolean;
    StartMenu: String[8];
  end;

  LanguageRec = packed record
    FileName: String[8];
    Desc: String[30];
    TextPath, MenuPath: String[40];
    LightbarYN: Boolean;
    HighlightYes, HighlightNo: String[60];
    InputColor: Byte;
    EchoChar: Char;
    QuoteColor: Byte;
    InputChar, TagChar: Char;
    AllowASCII, AllowANSI: Boolean;
    FileSearchHi, FileDescLo: Byte;
    Reserved: array[254..340] of Byte;
  end;

  VoteAnswerRec = packed record
    Text: String[40];
    Votes: Integer;
  end;

  VoteRec = packed record
    Votes: Integer;
    AnsNum: Byte;
    User: String[30];
    ACS, AddACS, ForceACS: String[20];
    Question: String[79];
    Answer: array[1..15] of VoteAnswerRec;
  end;

  UserFlag = (ufLockedOut, ufNoRatio, ufDeleted, ufNoKill);
  UserFlags = set of UserFlag;

  { One entry of LASTON.DAT (DS:2770, 104 bytes). }
  LastCallerRec = packed record
    Handle: String[30];
    City: String[25];
    Address: String[30];
    Baud: String[6];
    DateTime: LongInt;
    Node: Byte;
    CallNum: LongInt;
  end;

  EchoAddrRec = packed record
    Zone, Net, Node, Point: Word;
  end;

  { The 1467-byte MYSTIC.DAT record. Data retains the byte view used by
    callers that address configuration settings by their on-disk offsets. }
  ConfigRec = packed record
    case Boolean of
      False: (Data: array[0..$5BA] of Byte);
      True: (
        SystemPath: String[40];
        AttachPath: String[40];
        DataPath: String[40];
        MsgsPath: String[40];
        ProtocolPath: String[40];
        ArchivePath: String[40];
        QWKPath: String[40];
        ScriptPath: String[40];
        LogsPath: String[40];
        BBSName: String[30];
        SysopName: String[30];
        SysopPassword: String[15];
        SystemPassword: String[15];
        MaxNodes: Byte;
        DefStartMenu: String[8];
        DefFallMenu: String[8];
        DefLanguage: String[8];
        LoginTerminalMode: Byte;
        ScreenSaver: Byte;
        InactiveTimeout: Byte;
        ChatStart: Integer;
        ChatEnd: Integer;
        ChatFeedback: Boolean;
        BBSListEditorACS: String[20];
        AllowNewUsers: Boolean;
        NewUserPassword: String[15];
        NewUserSecurity: Integer;
        AskRealName: Boolean;
        AskAlias: Boolean;
        AskStreet: Boolean;
        AskCityState: Boolean;
        AskZipCode: Boolean;
        AskHomePhone: Boolean;
        AskDataPhone: Boolean;
        AskBirthdate: Boolean;
        AskGender: Boolean;
        AskLanguage: Boolean;
        UseUSAPhone: Boolean;
        UserEditorType: Byte;
        UserDateType: Byte;
        UseMatrix: Boolean;
        MatrixMenu: String[8];
        MatrixPassword: String[15];
        MatrixACS: String[20];
        NewUserFeedback: Boolean;
        FCompress: Boolean;
        ImportDIZ: Boolean;
        ACSValidate: String[20];
        ACSSeeUnvalid: String[20];
        ACSDLUnvalid: String[20];
        ACSSeeFailed: String[20];
        ACSDLFailed: String[20];
        TestUploads: Boolean;
        TestPassLevel: Byte;
        TestCmdLine: String[60];
        MaxFileDesc: Byte;
        FreeUL: LongInt;
        FreeCDROM: LongInt;
        MCompress: Boolean;
        QWKBBSID: String[8];
        QWKWelcome: String[8];
        QWKNews: String[8];
        QWKGoodbye: String[8];
        QWKArchive: String[3];
        QWKMaxBase: Integer;
        QWKMaxPacket: Integer;
        NetAddress: array[1..20] of EchoAddrRec;
        Origin: String[50];
        ColorQuote: Byte;
        ColorText: Byte;
        ColorTear: Byte;
        ColorOrigin: Byte;
        TotalCalls: LongInt;
        InvisibleACS: String[20];
        ChatLogging: Boolean;
        StatusLineType: Byte;
        UserFileList: Byte;
        FShowHeader: Boolean;
        F1Macro: String[80];
        F2Macro: String[80];
        F3Macro: String[80];
        F4Macro: String[80];
        UploadBase: Integer;
        MaxAutoSig: Byte;
        FColumns: Byte;
        MColumns: Byte;
        NetCrash: Boolean;
        NetHold: Boolean;
        NetKillsent: Boolean;
        UserNameFormat: Byte;
        MShowHeader: Boolean
      );
  end;

  { One CHATROOM.DAT entry (DS:2570, 169 bytes). }
  RoomRec = packed record
    Name: String[40];
    Reserved: array[41..168] of Byte;
  end;

  UserRec = packed record
    Status: UserFlags;
    Handle: String[30];
    RealName: String[30];
    Password: String[15];
    Address: String[30];
    City: String[25];
    ZipCode: String[9];
    HomePhone: String[15];
    DataPhone: String[15];
    Birthday: LongInt;
    Gender: Char;
    Security: Integer;
    Flags: AccessFlags;
    StartMenu: String[8];
    FirstOn: LongInt;
    LastOn: LongInt;
    Calls: LongInt;
    CallsToday: Integer;
    DLs: Integer;
    DLsToday: Integer;
    DLk: LongInt;
    DLkToday: LongInt;
    ULs: LongInt;
    ULk: LongInt;
    Posts: LongInt;
    Emails: LongInt;
    TimeLeft: LongInt;
    TimeBank: Integer;
    Archive: String[3];
    Unknown250: Byte;
    DateOrder: Byte;
    ScreenLength: Byte;
    Language: String[8];
    LastFGroup: Word;
    LastMGroup: Word;
    LastMBase: Word;
    LastFBase: Word;
    Vote: array[1..20] of Byte;
    EditType: Byte;
    FileList: Byte;
    Unknown292: array[292..292] of Byte;
    SigOffset: LongInt;
    SigLength: Byte;
    Unknown298: array[298..389] of Byte;
  end;

  GroupRec = packed record
    Name: String[30];
    ACS: String[20];
  end;

  MessageLine = String[79];

  MessageStateRec = packed record
    User: UserRec;
    Lines: array[1..200] of MessageLine;
  end;

  ScreenMarker = packed record
    X, Y, Attr: Byte;
  end;

  ChatRec = packed record
    Active: Boolean;
    Name: String[30];
    Action: String[40];
    Location: String[30];
    InRoom: Boolean;
    Channel: Byte;
    Baud: String[6];
  end;

  ConnectRec = packed record
    Baud: LongInt;
    Result: String[20];
  end;

  { NODEn.DAT: per-node modem settings, 624 bytes. }
  ModemRec = packed record
    ComPort: Byte;
    BaudRate: LongInt;
    Unknown5: Byte;
    Unknown6: Byte;
    Unknown7: Byte;
    InitStr: String[40];
    HangupStr: String[40];
    OffhookStr: String[20];
    OkStr: String[20];
    RingStr: String[20];
    AnswerStr: String[20];
    Connect: array[1..18] of ConnectRec;
  end;

  FBaseRec = packed record
    Name: String[40];
    FileName: String[8];
    DispFile: String[8];
    ListACS: String[20];
    SysopACS: String[20];
    ULACS: String[20];
    DLACS: String[20];
    Path: String[40];
    Password: String[15];
    ShowUL: Boolean;
    DefScan: Boolean;
    IsCDROM: Boolean;
    IsFree: Boolean;
  end;

  { 282 bytes; MBASES.DAT record. }
  MBaseRec = packed record
    Name: String[40];
    QWKName: String[13];
    FileName: String[8];
    Path: String[40];
    BaseFormat: Byte;          { 0 = JAM, 1 = Squish }
    NetType: Byte;             { 0 = Local, 1 = EchoMail, 2 = UseNet, 3 = NetMail }
    PostType: Byte;            { 0 = Public, 1 = Private }
    ListACS: String[20];
    ReadACS: String[20];
    PostACS: String[20];
    SysopACS: String[20];
    Password: String[15];
    ColQuote: Byte;
    ColText: Byte;
    ColTear: Byte;
    ColOrigin: Byte;
    NetAddr: Byte;
    Origin: String[50];
    UseReal: Boolean;
    DefNScan: Boolean;
    DefQScan: Boolean;
    MaxMsgs: Word;
    MaxAge: Word;
    Header: String[8];
    Index: Integer;
  end;

  { Menu header as stored in <name>.MNU (572 bytes). }
  MenuRec = packed record
    Header: String[255];
    Prompt: String[255];
    DispCols: Byte;
    ACS: String[20];
    Password: String[15];
    DispFile: String[8];
    Fallback: String[8];
    MenuType: Byte;            { 1 = lightbar }
    DoneX: Byte;
    DoneY: Byte;
    Global: Byte;
  end;

  { One menu command (355 bytes). }
  MenuCmdRec = packed record
    Text: String[79];
    Keys: String[8];
    ACS: String[20];
    Command: String[2];
    Data: String[79];
    X: Byte;
    Y: Byte;
    LText: String[79];
    HText: String[79];
  end;

  FileFlag = (ffOffline, ffInvalid, ffDeleted, ffFailed, ffFree);
  FileFlags = set of FileFlag;

  { One entry in <fbase>.DIR (60 bytes, DS:32C8). }
  FDirRec = packed record
    FileName: String[12];
    Size: LongInt;
    DateTime: LongInt;
    Uploader: String[30];
    Flags: FileFlags;
    DescPtr: LongInt;
    DescLines: Byte;
    DLs: Integer;
  end;

  { One entry in FSCAN.DAT (5 bytes, DS:3420). }
  FileScanRec = packed record
    Active: Boolean;
    Date: LongInt;
  end;

  { One entry in the download batch queue (19 bytes, DS:0F6E). }
  BatchRec = packed record
    FileName: String[12];
    Area: Integer;
    Size: LongInt;
  end;

  ChatMessageRec = packed record
    Node: Byte;
    Sender, Recipient: String[30];
    Text: String[80];
    Mode, Channel: Byte;
  end;

  MessageScanRec = packed record
    NewScan, QwkScan: Boolean;
  end;

implementation

end.
