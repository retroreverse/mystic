unit M_Date;

{$A+,F+,G+,S-}

interface

uses Dos;

function DateG2J(DT: DateTime): LongInt;
procedure DateJ2G(Julian: LongInt; var Year, Month, Day: Word);
procedure UnixToDateTime(Stamp: LongInt; var DT: DateTime);
function DateTimeToUnix(DT: DateTime): LongInt;
function DosToUnix(Stamp: LongInt): LongInt;

implementation

const
  JulianDay0 = 1461;
  JulianDay1 = 146097;
  JulianDay2 = 1721119;
  UnixEpoch = 2440588;
  DaySeconds = 86400;

{ Julian calendar formulas from the Mystic MDL m_datetime donor. }
function DateG2J(DT: DateTime): LongInt;
var
  Century, XYear: LongInt;
  Day: LongInt; { Reserved local slot in the 1.05 stack frame. }
  Month: LongInt;
begin
  Month := DT.Month;
  if Month <= 2 then begin
    Dec(DT.Year);
    Inc(Month, 12);
  end;
  Dec(Month, 3);
  Century := DT.Year div 100;
  XYear := DT.Year mod 100;
  Century := (Century * JulianDay1) shr 2;
  XYear := (XYear * JulianDay0) shr 2;
  DateG2J := DT.Day + ((Month * 153 + 2) div 5) + JulianDay2 + XYear + Century;
end;

procedure DateJ2G(Julian: LongInt; var Year, Month, Day: Word);
var
  Temp, XYear: LongInt;
  YYear, YMonth, YDay: Integer;
begin
  Temp := ((Julian - JulianDay2) shl 2) - 1;
  XYear := (Temp mod JulianDay1) or 3;
  Julian := Temp div JulianDay1;
  YYear := XYear div JulianDay0;
  Temp := (((XYear mod JulianDay0) + 4) shr 2) * 5 - 3;
  YMonth := Temp div 153;
  if YMonth >= 10 then begin
    YYear := YYear + 1;
    YMonth := YMonth - 12;
  end;
  YMonth := YMonth + 3;
  YDay := Temp mod 153;
  YDay := (YDay + 5) div 5;
  Year := YYear + Julian * 100;
  Month := YMonth;
  Day := YDay;
end;

procedure UnixToDateTime(Stamp: LongInt; var DT: DateTime);
var
  Julian: LongInt;
  Year, Month, Day: Word; { Reserved local slots in the 1.05 stack frame. }
begin
  Julian := Stamp div DaySeconds + UnixEpoch;
  DateJ2G(Julian, DT.Year, DT.Month, DT.Day);
  Stamp := Stamp mod DaySeconds;
  DT.Hour := Stamp div 3600;
  Stamp := Stamp mod 3600;
  DT.Min := Stamp div 60;
  DT.Sec := Stamp mod 60;
end;

function DateTimeToUnix(DT: DateTime): LongInt;
var
  Stamp, Julian: LongInt;
begin
  Julian := DateG2J(DT) - UnixEpoch;
  Stamp := Julian * DaySeconds;
  Stamp := Stamp + LongInt(DT.Hour) * 3600 + DT.Min * 60 + DT.Sec;
  DateTimeToUnix := Stamp;
end;

function DosToUnix(Stamp: LongInt): LongInt;
var
  DT: DateTime;
begin
  UnpackTime(Stamp, DT);
  DosToUnix := DateTimeToUnix(DT);
end;

end.
