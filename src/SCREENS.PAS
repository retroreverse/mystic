{ Text screen capture and restoration. }
unit Screens;

{$F+,G+,S-}

interface

type
  ScreenImage = packed record
    X, Y, Attr: Byte;  { +0x00 Screen column, Screen row, Display or file attributes }
    Cells: array[0..3999] of Byte;  { +0x03 Saved text and attribute pairs }
  end;

procedure SaveScreen(var Image: ScreenImage);
procedure RestoreScreen(var Image: ScreenImage);

implementation

uses Crt;

{ Save the current text screen. }
procedure SaveScreen(var Image: ScreenImage);
begin
  Image.X := WhereX;
  Image.Y := WhereY;
  Image.Attr := TextAttr;
  Move(Mem[$B800:0], Image.Cells, SizeOf(Image.Cells));
end;

{ Restore the saved text screen. }
procedure RestoreScreen(var Image: ScreenImage);
begin
  Move(Image.Cells, Mem[$B800:0], SizeOf(Image.Cells));
  GotoXY(Image.X, Image.Y);
  TextAttr := Image.Attr;
end;

end.
