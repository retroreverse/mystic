{ Shared record layouts and limits. }
unit Records;

interface

{ Mystic 1.05 on-disk records. Field names follow the later Mystic donor
  where the 1.05 editor and install data agree. }
type
  RecArchive = packed record
    Desc: String[20];  { +0x00 Descriptive text }
    Ext: String[3];  { +0x15 File extension }
    Pack, Unpack, View: String[60];  { +0x19 Archive command template }
  end;

  RecProtocol = packed record
    Key: Char;  { +0x00 Selection key }
    Desc: String[25];  { +0x01 Descriptive text }
    Batch: Boolean;  { +0x1B Batch transfer support }
    RecvCmd, SendCmd: String[60];  { +0x1C Transfer command template }
  end;

  EventRec = packed record
    Active: Boolean;  { +0x00 Enabled flag }
    Name: String[30];  { +0x01 Display name }
    Forced: Boolean;  { +0x20 Force event during a call }
    ErrLevel: Byte;  { +0x21 Process exit status }
    ExecTime: Integer;  { +0x22 Scheduled start time }
    Warning: Byte;  { +0x24 Advance warning interval }
    Offhook: Boolean;  { +0x25 Take modem off hook }
    Node: Byte;  { +0x26 Node number }
    LastRan: LongInt;  { +0x27 Last execution date }
  end;

  AccessFlags = set of 'A'..'Z';

  SecurityRec = packed record
    Desc: String[30];  { +0x00 Descriptive text }
    TimeLimit, CallsPerDay, DownloadsPerDay, DownloadKB, BankMinutes: Integer;  { Daily call, transfer and time limits }
    Ratio: Byte;  { +0x29 Transfer ratio requirement }
    KBRatio: Integer;  { +0x2A Transfer ratio requirement }
    UpgradeFlags: AccessFlags;  { +0x2C Flags assigned on promotion }
    HardUpgrade: Boolean;  { +0x30 Apply fixed promotion settings }
    StartMenu: String[8];  { +0x31 Initial menu }
  end;

  LanguageRec = packed record
    FileName: String[8];  { +0x00 File name }
    Desc: String[30];  { +0x09 Descriptive text }
    TextPath, MenuPath: String[40];  { +0x28 Text directory, Menu directory }
    LightbarYN: Boolean;  { +0x7A Highlight yes or no choices }
    HighlightYes, HighlightNo: String[60];  { +0x7B Highlighted answer text }
    InputColor: Byte;  { +0xF5 Input field attribute }
    EchoChar: Char;  { +0xF6 Password masking character }
    QuoteColor: Byte;  { +0xF7 Quoted text attribute }
    InputChar, TagChar: Char;  { +0xF8 Field fill character, Batch selection marker }
    AllowASCII, AllowANSI: Boolean;  { +0xFA Available terminal modes }
    FileSearchHi, FileDescLo: Byte;  { +0xFC Highlight for search matches, File description attribute }
    Reserved: array[254..340] of Byte;  { +0xFE Reserved space }
  end;

  VoteAnswerRec = packed record
    Text: String[40];  { +0x00 Text to display }
    Votes: Integer;  { +0x29 Ballot count }
  end;

  VoteRec = packed record
    Votes: Integer;  { +0x00 Ballot count }
    AnsNum: Byte;  { +0x02 Answer number }
    User: String[30];  { +0x03 Caller account }
    ACS, AddACS, ForceACS: String[20];  { +0x22 Access condition, Access condition for add, Access condition for force }
    Question: String[79];  { +0x61 Ballot prompt }
    Answer: array[1..15] of VoteAnswerRec;  { +0xB1 Ballot choice }
  end;

  UserFlag = (ufLockedOut, ufNoRatio, ufDeleted, ufNoKill);
  UserFlags = set of UserFlag;

  { One entry of LASTON.DAT (DS:2770, 104 bytes). }
  LastCallerRec = packed record
    Handle: String[30];  { +0x00 Caller alias }
    City: String[25];  { +0x1F City or locality }
    Address: String[30];  { +0x39 Street address }
    Baud: String[6];  { +0x58 Connection rate }
    DateTime: LongInt;  { +0x5F Date and time stamp }
    Node: Byte;  { +0x63 Node number }
    CallNum: LongInt;  { +0x64 Call sequence number }
  end;

  EchoAddrRec = packed record
    Zone, Net, Node, Point: Word;  { +0x00 FidoNet zone number, FidoNet network number, Node number, FidoNet point number }
  end;

  { The 1467-byte MYSTIC.DAT record. Data retains the byte view used by
    callers that address configuration settings by their on-disk offsets. }
  ConfigRec = packed record
    case Boolean of
      False: (Data: array[0..$5BA] of Byte);  { Payload bytes }
      True: (
        SystemPath: String[40];  { +0x00 System directory }
        AttachPath: String[40];  { +0x29 Attachment directory }
        DataPath: String[40];  { +0x52 Data directory }
        MsgsPath: String[40];  { +0x7B Message directory }
        ProtocolPath: String[40];  { +0xA4 Protocol directory }
        ArchivePath: String[40];  { +0xCD Archive directory }
        QWKPath: String[40];  { +0xF6 QWK directory }
        ScriptPath: String[40];  { +0x11F Script directory }
        LogsPath: String[40];  { +0x148 Logs directory }
        BBSName: String[30];  { +0x171 Board name }
        SysopName: String[30];  { +0x190 Operator name }
        SysopPassword: String[15];  { +0x1AF Operator password }
        SystemPassword: String[15];  { +0x1BF System access password }
        MaxNodes: Byte;  { +0x1CF Concurrent node limit }
        DefStartMenu: String[8];  { +0x1D0 Initial menu for new accounts }
        DefFallMenu: String[8];  { +0x1D9 Fallback menu name }
        DefLanguage: String[8];  { +0x1E2 Default prompt language }
        LoginTerminalMode: Byte;  { +0x1EB Initial terminal mode }
        ScreenSaver: Byte;  { +0x1EC Console blanking setting }
        InactiveTimeout: Byte;  { +0x1ED Idle session limit }
        ChatStart: Integer;  { +0x1EE Sysop availability boundary }
        ChatEnd: Integer;  { +0x1F0 Sysop availability boundary }
        ChatFeedback: Boolean;  { +0x1F2 Offer feedback after paging }
        BBSListEditorACS: String[20];  { +0x1F3 Permission to edit the BBS directory }
        AllowNewUsers: Boolean;  { +0x208 Permit self-registration }
        NewUserPassword: String[15];  { +0x209 Registration password }
        NewUserSecurity: Integer;  { +0x219 Initial access level }
        AskRealName: Boolean;  { +0x21B Request real name at signup }
        AskAlias: Boolean;  { +0x21C Request alias at signup }
        AskStreet: Boolean;  { +0x21D Request street at signup }
        AskCityState: Boolean;  { +0x21E Request city state at signup }
        AskZipCode: Boolean;  { +0x21F Request zip code at signup }
        AskHomePhone: Boolean;  { +0x220 Request home phone at signup }
        AskDataPhone: Boolean;  { +0x221 Request data phone at signup }
        AskBirthdate: Boolean;  { +0x222 Request birthdate at signup }
        AskGender: Boolean;  { +0x223 Request gender at signup }
        AskLanguage: Boolean;  { +0x224 Request language at signup }
        UseUSAPhone: Boolean;  { +0x225 Use US telephone formatting }
        UserEditorType: Byte;  { +0x226 Default message editor }
        UserDateType: Byte;  { +0x227 Default date ordering }
        UseMatrix: Boolean;  { +0x228 Enable the login matrix }
        MatrixMenu: String[8];  { +0x229 Pre-login menu }
        MatrixPassword: String[15];  { +0x232 Login matrix password }
        MatrixACS: String[20];  { +0x242 Access condition for matrix }
        NewUserFeedback: Boolean;  { +0x257 Request introductory feedback }
        FCompress: Boolean;  { +0x258 File area archive format }
        ImportDIZ: Boolean;  { +0x259 Extract embedded file descriptions }
        ACSValidate: String[20];  { +0x25A Permission to validate uploads }
        ACSSeeUnvalid: String[20];  { +0x26F Permission to list unvalidated files }
        ACSDLUnvalid: String[20];  { +0x284 Permission to download unvalidated files }
        ACSSeeFailed: String[20];  { +0x299 Permission to list failed uploads }
        ACSDLFailed: String[20];  { +0x2AE Permission to download failed uploads }
        TestUploads: Boolean;  { +0x2C3 Run the upload checker }
        TestPassLevel: Byte;  { +0x2C4 Successful checker exit level }
        TestCmdLine: String[60];  { +0x2C5 Upload checker command }
        MaxFileDesc: Byte;  { +0x302 Description length limit }
        FreeUL: LongInt;  { +0x303 Exempt uploads from charges }
        FreeCDROM: LongInt;  { +0x307 Allow free CD-ROM transfers }
        MCompress: Boolean;  { +0x30B Mail archive format }
        QWKBBSID: String[8];  { +0x30C Board identifier in offline packets }
        QWKWelcome: String[8];  { +0x315 Optional packet text file }
        QWKNews: String[8];  { +0x31E Optional packet text file }
        QWKGoodbye: String[8];  { +0x327 Optional packet text file }
        QWKArchive: String[3];  { +0x330 Offline packet archiver }
        QWKMaxBase: Integer;  { +0x334 Per-area packet limit }
        QWKMaxPacket: Integer;  { +0x336 Total packet limit }
        NetAddress: array[1..20] of EchoAddrRec;  { +0x338 FidoNet address }
        Origin: String[50];  { +0x3D8 Network origin line }
        ColorQuote: Byte;  { +0x40B Quote attribute }
        ColorText: Byte;  { +0x40C Message body attribute }
        ColorTear: Byte;  { +0x40D Tear line attribute }
        ColorOrigin: Byte;  { +0x40E Origin line attribute }
        TotalCalls: LongInt;  { +0x40F Cumulative calls }
        InvisibleACS: String[20];  { +0x413 Permission to hide node activity }
        ChatLogging: Boolean;  { +0x428 Keep chat transcripts }
        StatusLineType: Byte;  { +0x429 Operator panel format }
        UserFileList: Byte;  { +0x42A Default file listing style }
        FShowHeader: Boolean;  { +0x42B Show the file area heading }
        F1Macro: String[80];  { +0x42C Function key expansion }
        F2Macro: String[80];  { +0x47D Function key expansion }
        F3Macro: String[80];  { +0x4CE Function key expansion }
        F4Macro: String[80];  { +0x51F Function key expansion }
        UploadBase: Integer;  { +0x570 Incoming file area }
        MaxAutoSig: Byte;  { +0x572 Signature line limit }
        FColumns: Byte;  { +0x573 Area listing columns }
        MColumns: Byte;  { +0x574 Area listing columns }
        NetCrash: Boolean;  { +0x575 Immediate netmail delivery }
        NetHold: Boolean;  { +0x576 Hold mail for pickup }
        NetKillsent: Boolean;  { +0x577 Remove mail after transmission }
        UserNameFormat: Byte;  { +0x578 Caller name display style }
        MShowHeader: Boolean  { +0x579 Show the message area heading }
      );
  end;

  { One CHATROOM.DAT entry (DS:2570, 169 bytes). }
  RoomRec = packed record
    Name: String[40];  { +0x00 Display name }
    Reserved: array[41..168] of Byte;  { +0x29 Reserved space }
  end;

  UserRec = packed record
    Status: UserFlags;  { +0x00 Account state }
    Handle: String[30];  { +0x01 Caller alias }
    RealName: String[30];  { +0x20 Caller name on record }
    Password: String[15];  { +0x3F Access password }
    Address: String[30];  { +0x4F Street address }
    City: String[25];  { +0x6E City or locality }
    ZipCode: String[9];  { +0x88 Postal code }
    HomePhone: String[15];  { +0x92 Voice number }
    DataPhone: String[15];  { +0xA2 Modem number }
    Birthday: LongInt;  { +0xB2 Date of birth }
    Gender: Char;  { +0xB6 Caller gender }
    Security: Integer;  { +0xB7 Account access level }
    Flags: AccessFlags;  { +0xB9 Attribute flags }
    StartMenu: String[8];  { +0xBD Initial menu }
    FirstOn: LongInt;  { +0xC6 First login date }
    LastOn: LongInt;  { +0xCA Most recent login date }
    Calls: LongInt;  { +0xCE Total calls }
    CallsToday: Integer;  { +0xD2 Calls today }
    DLs: Integer;  { +0xD4 Download count }
    DLsToday: Integer;  { +0xD6 Downloads today }
    DLk: LongInt;  { +0xD8 Total KB downloaded }
    DLkToday: LongInt;  { +0xDC KB downloaded today }
    ULs: LongInt;  { +0xE0 Upload count }
    ULk: LongInt;  { +0xE4 Total KB uploaded }
    Posts: LongInt;  { +0xE8 Public posts }
    Emails: LongInt;  { +0xEC Private messages }
    TimeLeft: LongInt;  { +0xF0 Remaining session time }
    TimeBank: Integer;  { +0xF4 Banked minutes }
    Archive: String[3];  { +0xF6 Archive format }
    Unknown250: Byte;  { +0xFA Unidentified bytes }
    DateOrder: Byte;  { +0xFB Preferred date format }
    ScreenLength: Byte;  { +0xFC Rows before paging }
    Language: String[8];  { +0xFD Prompt language }
    LastFGroup: Word;  { +0x106 Previous area group }
    LastMGroup: Word;  { +0x108 Previous area group }
    LastMBase: Word;  { +0x10A Previous area selection }
    LastFBase: Word;  { +0x10C Previous area selection }
    Vote: array[1..20] of Byte;  { +0x10E Voting selection }
    EditType: Byte;  { +0x122 Preferred editor }
    FileList: Byte;  { +0x123 Preferred file listing style }
    Unknown292: array[292..292] of Byte;  { +0x124 Unidentified bytes }
    SigOffset: LongInt;  { +0x125 Signature file position }
    SigLength: Byte;  { +0x129 Signature byte count }
    Unknown298: array[298..389] of Byte;  { +0x12A Unidentified bytes }
  end;

  GroupRec = packed record
    Name: String[30];  { +0x00 Display name }
    ACS: String[20];  { +0x1F Access condition }
  end;

  MessageLine = String[79];

  MessageStateRec = packed record
    User: UserRec;  { +0x00 Caller account }
    Lines: array[1..200] of MessageLine;  { Message body lines }
  end;

  ScreenMarker = packed record
    X, Y, Attr: Byte;  { +0x00 Screen column, Screen row, Display or file attributes }
  end;

  ChatRec = packed record
    Active: Boolean;  { +0x00 Enabled flag }
    Name: String[30];  { +0x01 Display name }
    Action: String[40];  { +0x20 Node activity }
    Location: String[30];  { +0x49 Caller location }
    InRoom: Boolean;  { +0x68 Current chat membership }
    Channel: Byte;  { +0x69 Chat channel number }
    Baud: String[6];  { +0x6A Connection rate }
  end;

  ConnectRec = packed record
    Baud: LongInt;  { +0x00 Connection rate }
    Result: String[20];  { +0x04 Operation result }
  end;

  { NODEn.DAT: per-node modem settings, 624 bytes. }
  ModemRec = packed record
    ComPort: Byte;  { +0x00 Serial port number }
    BaudRate: LongInt;  { +0x01 Connection rate }
    Unknown5: Byte;  { +0x05 Unidentified bytes }
    Unknown6: Byte;  { +0x06 Unidentified bytes }
    Unknown7: Byte;  { +0x07 Unidentified bytes }
    InitStr: String[40];  { +0x08 Modem init string }
    HangupStr: String[40];  { +0x31 Modem hangup string }
    OffhookStr: String[20];  { +0x5A Modem offhook string }
    OkStr: String[20];  { +0x6F Modem ok string }
    RingStr: String[20];  { +0x84 Modem ring string }
    AnswerStr: String[20];  { +0x99 Modem answer string }
    Connect: array[1..18] of ConnectRec;  { +0xAE Connection result codes }
  end;

  FBaseRec = packed record
    Name: String[40];  { +0x00 Display name }
    FileName: String[8];  { +0x29 File name }
    DispFile: String[8];  { +0x32 Screen file to display }
    ListACS: String[20];  { +0x3B Access required to list the area }
    SysopACS: String[20];  { +0x50 Area management access }
    ULACS: String[20];  { +0x65 Upload access condition }
    DLACS: String[20];  { +0x7A Download access condition }
    Path: String[40];  { +0x8F Directory path }
    Password: String[15];  { +0xB8 Access password }
    ShowUL: Boolean;  { +0xC8 Show uploader in listings }
    DefScan: Boolean;  { +0xC9 Initial new item scan choice }
    IsCDROM: Boolean;  { +0xCA Files reside on CD-ROM }
    IsFree: Boolean;  { +0xCB Exempt from transfer charges }
  end;

  { 282 bytes; MBASES.DAT record. }
  MBaseRec = packed record
    Name: String[40];  { +0x00 Display name }
    QWKName: String[13];  { +0x29 Area name in offline packets }
    FileName: String[8];  { +0x37 File name }
    Path: String[40];  { +0x40 Directory path }
    BaseFormat: Byte;          { 0 = JAM, 1 = Squish }
    NetType: Byte;             { 0 = Local, 1 = EchoMail, 2 = UseNet, 3 = NetMail }
    PostType: Byte;            { 0 = Public, 1 = Private }
    ListACS: String[20];  { +0x6C Access required to list the area }
    ReadACS: String[20];  { +0x81 Read access condition }
    PostACS: String[20];  { +0x96 Posting access condition }
    SysopACS: String[20];  { +0xAB Area management access }
    Password: String[15];  { +0xC0 Access password }
    ColQuote: Byte;  { +0xD0 Quote attribute }
    ColText: Byte;  { +0xD1 Message body attribute }
    ColTear: Byte;  { +0xD2 Tear line attribute }
    ColOrigin: Byte;  { +0xD3 Origin line attribute }
    NetAddr: Byte;  { +0xD4 FidoNet address }
    Origin: String[50];  { +0xD5 Network origin line }
    UseReal: Boolean;  { +0x108 Use real names }
    DefNScan: Boolean;  { +0x109 Initial new item scan choice }
    DefQScan: Boolean;  { +0x10A Initial offline scan choice }
    MaxMsgs: Word;  { +0x10B Message retention limit }
    MaxAge: Word;  { +0x10D Retention period in days }
    Header: String[8];  { +0x10F Header data }
    Index: Integer;  { +0x118 Current entry number }
  end;

  { Menu header as stored in <name>.MNU (572 bytes). }
  MenuRec = packed record
    Header: String[255];  { +0x00 Header data }
    Prompt: String[255];  { +0x100 Menu input prompt }
    DispCols: Byte;  { +0x200 Menu columns }
    ACS: String[20];  { +0x201 Access condition }
    Password: String[15];  { +0x216 Access password }
    DispFile: String[8];  { +0x226 Screen file to display }
    Fallback: String[8];  { +0x22F Return menu }
    MenuType: Byte;            { 1 = lightbar }
    DoneX: Byte;  { +0x239 Cursor position on completion }
    DoneY: Byte;  { +0x23A Cursor position on completion }
    Global: Byte;  { +0x23B Apply across areas }
  end;

  { One menu command (355 bytes). }
  MenuCmdRec = packed record
    Text: String[79];  { +0x00 Text to display }
    Keys: String[8];  { +0x50 Accepted keystrokes }
    ACS: String[20];  { +0x59 Access condition }
    Command: String[2];  { +0x6E Menu action code }
    Data: String[79];  { +0x71 Payload bytes }
    X: Byte;  { +0xC1 Screen column }
    Y: Byte;  { +0xC2 Screen row }
    LText: String[79];  { +0xC3 Normal menu label }
    HText: String[79];  { +0x113 Highlighted menu label }
  end;

  FileFlag = (ffOffline, ffInvalid, ffDeleted, ffFailed, ffFree);
  FileFlags = set of FileFlag;

  { One entry in <fbase>.DIR (60 bytes, DS:32C8). }
  FDirRec = packed record
    FileName: String[12];  { +0x00 File name }
    Size: LongInt;  { +0x0D File size in bytes }
    DateTime: LongInt;  { +0x11 Date and time stamp }
    Uploader: String[30];  { +0x15 Upload credit recipient }
    Flags: FileFlags;  { +0x34 Attribute flags }
    DescPtr: LongInt;  { +0x35 Extended description pointer }
    DescLines: Byte;  { +0x39 Description line count }
    DLs: Integer;  { +0x3A Download count }
  end;

  { One entry in FSCAN.DAT (5 bytes, DS:3420). }
  FileScanRec = packed record
    Active: Boolean;  { +0x00 Enabled flag }
    Date: LongInt;  { +0x01 Calendar date }
  end;

  { One entry in the download batch queue (19 bytes, DS:0F6E). }
  BatchRec = packed record
    FileName: String[12];  { +0x00 File name }
    Area: Integer;  { +0x0D Area number }
    Size: LongInt;  { +0x0F File size in bytes }
  end;

  ChatMessageRec = packed record
    Node: Byte;  { +0x00 Node number }
    Sender, Recipient: String[30];  { +0x01 Originating caller, Intended caller }
    Text: String[80];  { +0x3F Text to display }
    Mode, Channel: Byte;  { +0x90 Access mode, Chat channel number }
  end;

  MessageScanRec = packed record
    NewScan, QwkScan: Boolean;  { +0x00 Include in new item scans, Include in offline packets }
  end;

implementation

end.
