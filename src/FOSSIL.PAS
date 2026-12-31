{ FOSSIL serial port interface. }
unit Fossil;

{$F+,G-,S+,R-}

interface

type
  PFossil = ^TFossil;
  { Declaration order preserves the original virtual method slots. }
  TFossil = object
    constructor Create;
    destructor Done; virtual;
    function InitPort(Port: Word; BaudRate: LongInt): Boolean; virtual;
    procedure DeinitPort; virtual;
    function CharReady: Boolean; virtual;
    function Carrier: Boolean; virtual;
    function ReadChar: Char; virtual;
    procedure SendChar(Value: Char); virtual;
    procedure PurgeInput; virtual;
    procedure PurgeOutput; virtual;
    procedure SetDTR(Enabled: Boolean); virtual;
    procedure SetFlowControl(CTS, XON: Boolean); virtual;
  end;

var
  FossilPort, FossilBaudRate: Word;  { FOSSIL port number, Configured serial speed }

implementation

{ No initialization required. }
constructor TFossil.Create;
begin
end;

{ No cleanup required. }
destructor TFossil.Done;
begin
end;

{ Initialize the communications port. }
function TFossil.InitPort(Port: Word; BaudRate: LongInt): Boolean;
begin
  asm
    mov ax, Port
    dec ax
    mov FossilPort, ax
    mov ax, word ptr BaudRate
    mov FossilBaudRate, ax
    mov dx, FossilPort
    mov ah, $04
    int $14
    cmp ax, $1954
    mov @Result, 0
    jne @@done
    mov @Result, 1
    cmp FossilBaudRate, 300
    je @@baud300
    cmp FossilBaudRate, 600
    je @@baud600
    cmp FossilBaudRate, 1200
    je @@baud1200
    cmp FossilBaudRate, 2400
    je @@baud2400
    cmp FossilBaudRate, 4800
    je @@baud4800
    cmp FossilBaudRate, 9600
    je @@baud9600
    cmp FossilBaudRate, 19200
    je @@baud19200
    cmp FossilBaudRate, 38400
    je @@baud38400
    jmp @@done
  @@baud300:
    mov al, $43
    jmp @@setBaud
  @@baud600:
    mov al, $63
    jmp @@setBaud
  @@baud1200:
    mov al, $83
    jmp @@setBaud
  @@baud2400:
    mov al, $A3
    jmp @@setBaud
  @@baud4800:
    mov al, $C3
    jmp @@setBaud
  @@baud9600:
    mov al, $E3
    jmp @@setBaud
  @@baud19200:
    mov al, $03
    jmp @@setBaud
  @@baud38400:
    mov al, $23
  @@setBaud:
    mov ah, $00
    mov dx, FossilPort
    int $14
  @@done:
  end;
end;

{ Release the serial port. }
procedure TFossil.DeinitPort;
begin
  asm
    mov ah, $05
    mov dx, FossilPort
    int $14
  end;
end;

{ Test the modem carrier signal. }
function TFossil.Carrier: Boolean;
begin
  asm
    mov ah, $03
    mov dx, FossilPort
    int $14
    and ax, $0080
    cmp ax, $0080
    mov @Result, 0
    jne @@done
    mov @Result, 1
  @@done:
  end;
end;

{ Test for buffered input. }
function TFossil.CharReady: Boolean;
begin
  asm
    mov ah, $03
    mov dx, FossilPort
    int $14
    and ah, $01
    cmp ah, $01
    mov @Result, 0
    jne @@done
    mov @Result, 1
  @@done:
  end;
end;

{ Transmit one character. }
procedure TFossil.SendChar(Value: Char);
begin
  asm
    mov ah, $01
    mov al, Value
    mov dx, FossilPort
    int $14
  end;
end;

{ Receive one character. }
function TFossil.ReadChar: Char;
assembler;
asm
  mov ah, $02
  mov dx, FossilPort
  int $14
end;

{ Discard unread input. }
procedure TFossil.PurgeInput;
begin
  asm
    mov ah, $0A
    mov dx, FossilPort
    int $14
  end;
end;

{ Discard queued output. }
procedure TFossil.PurgeOutput;
begin
  asm
    mov ah, $09
    mov dx, FossilPort
    int $14
  end;
end;

{ Control the modem's data terminal ready signal. }
procedure TFossil.SetDTR(Enabled: Boolean);
begin
  asm
    mov ah, $06
    mov al, Enabled
    mov dx, FossilPort
    int $14
  end;
end;

{ Configure serial handshaking. }
procedure TFossil.SetFlowControl(CTS, XON: Boolean);
begin
  asm
    mov al, 0
    cmp CTS, 1
    jne @@checkXON
    add al, 2
  @@checkXON:
    cmp XON, 1
    jne @@setFlow
    add al, 9
  @@setFlow:
    mov ah, $0F
    mov dx, FossilPort
    int $14
  end;
end;

end.
