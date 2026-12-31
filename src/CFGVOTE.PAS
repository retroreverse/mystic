{ Voting booth editor. }
unit CFGVOTE;

{$A+,F+,G+,S-,I-,B-,R-,O+}

interface

procedure Vote_Editor;

implementation

uses MStrings, MCommon, Records;

const
  MaxVoteQuestion = 20;

{ Edit voting topics. }
Procedure Vote_Editor;
var
  A,
  B    : Integer;
  C    : Byte;
  Temp : String[2];
Begin
  SetEditorStatus ('*VOTE EDITOR*');

  Repeat
    WriteMCI ('|CL|14Voting Booth Editor|CR|CR|15##  Question|CR|09--  ---------------------------------------');

    Reset (VoteFile);

    While Not Eof(VoteFile) Do Begin
      Read (VoteFile, Vote);

      WriteMCI ('|15' + strPadR(strI2S(FilePos(VoteFile)), 4, ' ') + '|14' + Vote.Question);
    End;

    WritePrompt ('|CR|09(A)dd, (D)elete, (E)dit, (Q)uit? ');

    Case ReadChoice ('ADEQ', True) of
      'A' : If FileSize(VoteFile) = MaxVoteQuestion Then
              WriteMCI ('|CR|14Max # of questions is ' + strI2S(MaxVoteQuestion))
            Else Begin
              Vote.Votes           := 0;
              Vote.AnsNum          := 1;
              Vote.ACS             := 's999';
              Vote.AddACS          := 's999';
              Vote.ForceACS        := 's999';
              Vote.Question        := 'New Question';
              Vote.Answer[1].Text  := 'New voting answer';
              Vote.Answer[1].Votes := 0;

              Seek  (VoteFile, FileSize(VoteFile));
              Write (VoteFile, Vote);
            End;
      'D' : begin
              Prompt ('Delete which? ');
              a := strS2I(ReadInput(3, 3, 11, ''));
              If (A > 0) And (A <= FileSize(VoteFile)) Then Begin
                WriteMCI ('|CRDeleting...');
                RecordDelete (VoteFile, A, SizeOf(VoteRec));

                Reset (UserFile);
                While Not Eof(UserFile) Do Begin
                  Read (UserFile, TempUser);
                  For C := A To 19 Do
                    TempUser.Vote[C] := TempUser.Vote[C+1];
                  TempUser.Vote[20] := 0;
                  Seek (UserFile, FilePos(UserFile) - 1);
                  Write (UserFile, TempUser);
                End;
                Close (UserFile);
                For C := A to 19 Do
                  CurrentUser.Vote[C] := CurrentUser.Vote[C+1];
                CurrentUser.Vote[20] := 0;
              End;
            end;
    'E'   : begin
              Prompt ('Edit which? ');
              A := strS2I(ReadInput(3, 3, 11, ''));
              If (A > 0) And (A <= FileSize(VoteFile)) then begin
                Seek (VoteFile, A - 1);
                Read (VoteFile, Vote);
                repeat
                  WriteMCI ('|CL|14Question ' + strI2S(FilePos(VoteFile)) + ' of ' + strI2S(FileSize(VoteFile)) + '|CR|03');
                  WriteLine ('A. Question   : ' + strPadR(Vote.Question, 60, ' '));
                  WriteLine ('B. Votes      : ' + strI2S(Vote.Votes));
                  WriteLine ('C. Vote ACS   : ' + Vote.ACS);
                  WriteLine ('E. Add ACS    : ' + Vote.AddACS);
                  WriteLine ('F. Forced ACS : ' + Vote.ForceACS);
                  WriteMCI ('|CR|15## Answer                              ## Answer');
                  WriteMCI ('|09-- ----------------------------------- -- ------------------------------------');

                  For B := 1 to Vote.AnsNum Do Begin
                    WritePrompt ('|11' + strZero(B) + ' |14' + strPadR(Vote.Answer[B].Text, 35, ' ') + ' ');
                    If (B Mod 2 = 0) or (B = Vote.AnsNum) Then WriteLine ('');
                  End;
                  WritePrompt ('|CR|09(D)elete, (I)nsert, (Q)uit: ');
                  Temp := ReadInput(2, 2, 12, '');
                  If Temp = 'A' Then Vote.Question := EditInput(17, 3, 60, 70, 11, Vote.Question) Else
                  If Temp = 'B' Then Vote.Votes    := strS2I(EditInput(17, 4, 5, 5, 12, strI2S(Vote.Votes))) Else
                  If Temp = 'C' Then Vote.ACS      := EditInput(17, 5, 20, 20, 11, Vote.ACS) Else
                  If Temp = 'D' Then Begin
                    WritePrompt ('Delete which answer? ');
                    A := strS2I(ReadInput(2, 2, 12, ''));
                    If (A > 0) and (A <= Vote.AnsNum) Then Begin
                      For C := A to Vote.AnsNum-1 Do
                        Vote.Answer[C] := Vote.Answer[C+1];
                      Dec (Vote.AnsNum);

                      Reset (UserFile);
                      While Not Eof(UserFile) Do Begin
                        Read (UserFile, TempUser);
                        If TempUser.Vote[FilePos(VoteFile)] = A Then Begin
                          TempUser.Vote[FilePos(VoteFile)] := 0;
                          Seek (UserFile, FilePos(UserFile) - 1);
                          Write (UserFile, TempUser);
                        End;
                      End;
                      Close (UserFile);
                      If CurrentUser.Vote[FilePos(VoteFile)] = A Then
                        CurrentUser.Vote[FilePos(VoteFile)] := 0;
                    End;
                  End Else
                  If Temp = 'E' Then Vote.AddACS   := EditInput(17, 6, 20, 20, 11, Vote.AddACS)   Else
                  If Temp = 'F' Then Vote.ForceACS := EditInput(17, 7, 20, 20, 11, Vote.ForceACS) Else
                  If (Temp = 'I') and (Vote.AnsNum < 15) Then Begin
                    Inc (Vote.AnsNum);
                    Vote.Answer[Vote.AnsNum].Text  := '';
                    Vote.Answer[Vote.AnsNum].Votes := 0;
                  End Else
                  If Temp = 'Q' Then Break Else Begin
                    A := strS2I(Temp);
                    If (A > 0) and (A < 21) Then Begin
                      Prompt ('Answer: ');
                      Vote.Answer[A].Text := ReadInput (40, 40, 11, Vote.Answer[A].Text);
                      Prompt ('Votes : ');
                      Vote.Answer[A].Votes := strS2I(ReadInput(5, 5, 12, strI2S(Vote.Answer[A].Votes)));
                    End;
                  End;
                until false;
                seek (VoteFile, filepos(VoteFile)-1);
                write (VoteFile, Vote);
              end;
            end;
      'Q' : break;
    end;

  Until False;

  Close (VoteFile);
End;

End.
