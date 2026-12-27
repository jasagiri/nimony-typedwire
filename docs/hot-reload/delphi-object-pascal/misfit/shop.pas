unit shop;

{$mode objfpc}{$H+}

interface

procedure Tick;
procedure RunLoop;
procedure TailLoop;

implementation

uses
  SysUtils, state, cart;

{ A counter that this unit, which is replaced, starts at 0. }
var
  Calls: Integer = 0;

{ The loop as a call of itself in tail position. }
procedure TailLoop;
begin
  TailMark := 'misfit';
  Sleep(1);
  TailLoop;
end;

procedure Tick;
var
  f: TextFile;
  fresh: TCart;
begin
  Inc(Count);
  Inc(Calls);
  fresh := TCart.Create;
  AssignFile(f, 'app.log');
  if FileExists('app.log') then
    Append(f)
  else
    Rewrite(f);
  { pid;word;counter;old object;new object;loop;counter of this unit;tail loop }
  WriteLn(f, GetProcessID, ';', 'misfit', ';', Count, ';', Describe(Item), ';', Describe(fresh), ';', LoopWord, ';', Calls, ';', TailMark);
  CloseFile(f);
  fresh.Free;
end;

procedure RunLoop;
begin
  while True do
  begin
    LoopWord := 'misfit';
    Sleep(10);
  end;
end;

end.
