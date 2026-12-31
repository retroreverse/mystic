{ Language selection and prompt configuration. }
unit CFGLANG;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Configuration_LanguageEditor;

implementation

uses MCommon, MStrings, Records;

{ Edit language settings. }
procedure Configuration_LanguageEditor;
var
  Pick: Integer;  { Menu selection }
  Scratch: Integer; { Reserved local slot in the 1.05 stack frame. }
  Saved: LanguageRec;  { Saved Language }
begin
  SetEditorStatus('*LANG EDITOR*');
  Saved := Language;
  repeat
    WriteMCI('|CL|14Language Editor|CR|CR|15##  FileName  Description|CR|09--  --------  ------------------------------');
    Reset(LanguageFile);
    while not EOF(LanguageFile) do begin
      Read(LanguageFile, Language);
      WriteMCI('|15' + strPadR(strI2S(FilePos(LanguageFile)), 4, ' ') + '|14' +
               strPadR(Language.FileName, 10, ' ') + '|10' + Language.Desc);
    end;
    Language := Saved;
    WritePrompt('|CR|09(I)nsert, (D)elete, (E)dit, (Q)uit? ');
    case ReadChoice('DIEQ', True) of
      'D': begin
        Prompt('Delete which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if FileSize(LanguageFile) = 1 then WriteMCI('|CR|14You must have at least one language definition.|CR|PA')
        else RecordDelete(LanguageFile, Pick, SizeOf(Language));
      end;
      'I': begin
        Prompt('Insert before? (1-' + strI2S(FileSize(LanguageFile) + 1) + '): ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(LanguageFile) + 1) then begin
          RecordInsert(LanguageFile, Pick, SizeOf(Language));
          Language.FileName := '';
          Language.TextPath := '';
          Language.MenuPath := '';
          Write(LanguageFile, Language);
        end;
      end;
      'E': begin
        Prompt('Edit which? ');
        Pick := strS2I(ReadInput(3, 3, 11, ''));
        if (Pick > 0) and (Pick <= FileSize(LanguageFile)) then begin
          Seek(LanguageFile, Pick - 1);
          Read(LanguageFile, Language);
          repeat
            WriteMCI('|CL|14Language ' + strI2S(FilePos(LanguageFile)) +
                     ' of ' + strI2S(FileSize(LanguageFile)) + '|CR|03');
          WriteLine('A. Description: ' + Language.Desc);
          WriteLine('B. Filename   : ' + Language.FileName);
          WriteLine('C. Text Path  : ' + Language.TextPath);
          WriteLine('D. Menu Path  : ' + Language.MenuPath);
          WriteLine('M. Allow ASCII: ' + YesNo(Language.AllowASCII));
          WriteLine('N. Allow ANSI : ' + YesNo(Language.AllowANSI));
          WriteMCI('|CRE. Use Lightbar Y/N : ' + YesNo(Language.LightbarYN));
          WriteMCI('F. Y/N Highlight Yes: ' + Language.HighlightYes);
          WriteMCI('|03|16G. Y/N Highlight No : ' + Language.HighlightNo);
          WritePrompt('|03|16H. Input Field Color: ');
          WriteColor(Language.InputColor);
          WriteMCI('Test|03|16');
          Prompt('I. Quote Bar Color  : ');
          WriteColor(Language.QuoteColor);
          WriteMCI('Test|03|16');
          WriteLine('J. Echo Character   : ' + Language.EchoChar);
          WriteLine('K. Input Character  : ' + Language.InputChar);
          WriteLine('L. File Tag Char    : ' + Language.TagChar);
          Prompt('O. File Search Hi   : ');
          WriteColor(Language.FileSearchHi);
          WriteMCI('Test|03|16');
          Prompt('P. File Desc. Lo    : ');
          WriteColor(Language.FileDescLo);
          WriteMCI('Test|16');
          WritePrompt('|CR|09Command (Q/Quit): ');
          case ReadChoice('ABCDEFGHIJKLMNOPQ', True) of
            'A': Language.Desc := EditInput(17, 3, 30, 30, 11, Language.Desc);
            'B': Language.FileName := EditInput(17, 4, 8, 8, 12, Language.FileName);
            'C': Language.TextPath := DirSlash(EditInput(17, 5, 40, 40, 12, Language.TextPath));
            'D': Language.MenuPath := DirSlash(EditInput(17, 6, 40, 40, 12, Language.MenuPath));
            'E': Language.LightbarYN := not Language.LightbarYN;
            'F': Language.HighlightYes := EditInput(23, 11, 55, 60, 11, Language.HighlightYes);
            'G': Language.HighlightNo := EditInput(23, 12, 55, 60, 11, Language.HighlightNo);
            'H': Language.InputColor := EditColor(Language.InputColor);
            'I': Language.QuoteColor := EditColor(Language.QuoteColor);
            'J': begin
              Prompt('Char: ');
              Language.EchoChar := BBSReadKey;
            end;
            'K': begin
              Prompt('Char: ');
              Language.InputChar := BBSReadKey;
            end;
            'L': begin
              Prompt('Char: ');
              Language.TagChar := BBSReadKey;
            end;
            'M': Language.AllowASCII := not Language.AllowASCII;
            'N': Language.AllowANSI := not Language.AllowANSI;
            'O': Language.FileSearchHi := EditColor(Language.FileSearchHi);
            'P': Language.FileDescLo := EditColor(Language.FileDescLo);
            'Q': Break;
            end;
          until False;
          Seek(LanguageFile, FilePos(LanguageFile) - 1);
          Write(LanguageFile, Language);
        end;
      end;
      'Q': Break;
    end;
  until False;
  Close(LanguageFile);
  if not LoadLanguage(Saved.FileName) then Language := Saved;
end;

end.
