unit cart;

{$mode objfpc}{$H+}

interface

type
  TCart = class
    Price: Single;
    constructor Create;
  end;

{ The fields of a cart as this version reads them. }
function Describe(o: TObject): string;

implementation

uses
  SysUtils;

constructor TCart.Create;
begin
  Price := 5;
end;

function Describe(o: TObject): string;
begin
  Result := 'price=' + FloatToStr(TCart(o).Price);
end;

end.
