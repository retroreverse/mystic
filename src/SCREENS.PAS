unit Screens;

{$F+,G+,S-}

interface

type
  ScreenImage = packed record
    X, Y, Attr: Byte;
    Cells: array[0..3999] of Byte;
  end;

procedure SaveScreen(var Image: ScreenImage);
procedure RestoreScreen(var Image: ScreenImage);

implementation

uses Crt;

procedure SaveScreen(var Image: ScreenImage);
begin
  Image.X := WhereX;
  Image.Y := WhereY;
  Image.Attr := TextAttr;
  Move(Mem[$B800:0], Image.Cells, SizeOf(Image.Cells));
end;

procedure RestoreScreen(var Image: ScreenImage);
begin
  Move(Image.Cells, Mem[$B800:0], SizeOf(Image.Cells));
  GotoXY(Image.X, Image.Y);
  TextAttr := Image.Attr;
end;

end.
