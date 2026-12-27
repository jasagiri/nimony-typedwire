{ The program file is never changed: its main block is already running. }
program host;

{$mode objfpc}{$H+}

uses
  cthreads, SysUtils, Classes, state, cart, shop;

type
  TWorker = class(TThread)
    procedure Execute; override;
  end;

  TTail = class(TThread)
    procedure Execute; override;
  end;

procedure TWorker.Execute;
begin
  RunLoop;
end;

procedure TTail.Execute;
begin
  TailLoop;
end;

begin
  Item := TCart.Create;
  TWorker.Create(False);
  { "host tail": also the loop that calls itself, on a stack of 64 KB }
  if ParamStr(1) = 'tail' then
    TTail.Create(False, 64 * 1024);
  while not FileExists('stop') do
  begin
    Tick;
    Sleep(100);
  end;
  Halt(0);
end.
