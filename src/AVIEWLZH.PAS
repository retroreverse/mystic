{ LZH headers and member enumeration. }
Unit aviewlzh;

{$F+,O+,G+,A-,S-,I-}

Interface

Uses      Dos,aview;

Type      LFHeader=Packed Record
                     Headsize,Headchk          :byte;  { +0x00 Header size in bytes, Header checksum }
                     HeadID                    :packed Array[1..5] of char;  { +0x02 Format identifier }
                     Packsize,Origsize,Filetime:longint;  { Compressed byte count, Uncompressed byte count, Packed DOS timestamp }
                     Attr                      :word;  { Member attributes }
                     Filename                  :string[12];  { Archive member name }
                     f32                       :pathstr;  { Member path }
                     dt                        :DateTime;  { Date and time stamp }
                   end;


type      PLzhArchive=^TLzhArchive;
          TLzhArchive=object(TGeneralArchive)
                        constructor Init;
                        procedure FindFirst(var sr:ArcSearchRec);virtual;
                        procedure FindNext(var sr:ArcSearchRec);virtual;
                      private
                        _FHdr:LFHeader;  { Current member header }
                        _SL:longint;  { Archive search position }
                        procedure GetHeader(var sr:ArcSearchRec);
                      end;


Implementation


{ Initialize the archive reader. }
constructor TLzhArchive.Init;
begin
  _SL:=0;
  FillChar(_FHdr,sizeof(_FHdr),0);
end;


{ Read the next archive member header. }
procedure TLzhArchive.GetHeader(var sr:ArcSearchRec);
Var
  {$IFDEF MSDOS}
  NR : Word;
  {$ELSE}
  NR : LongInt;
  {$ENDIF}
begin
  fillchar(sr,sizeof(sr),0);
  seek(ArcFile,_SL);
  if eof(ArcFile) then Exit;
  blockread(ArcFile,_FHdr,sizeof(LFHeader),nr);
  if _FHdr.headsize=0 then exit;
  inc(_SL,_FHdr.headsize);
  inc(_SL,2);
  inc(_SL,_FHdr.packsize);
  if _FHdr.headsize<>0 then
    UnPackTime(_FHdr.FileTime,_FHdr.DT);
  sr.Name:=_FHdr.FileName;
  sr.Size:=_FHdr.OrigSize;
  sr.Time:=_FHdr.FileTime;
end;


{ Start enumerating archive members. }
procedure TLzhArchive.FindFirst(var sr:ArcSearchRec);
begin
  _SL:=0;
  GetHeader(sr);
end;


{ Advance to the next archive member. }
procedure TLzhArchive.FindNext(var sr:ArcSearchRec);
begin
  GetHeader(sr);
end;


end.

{ CUT ----------------------------------------------------------- }
