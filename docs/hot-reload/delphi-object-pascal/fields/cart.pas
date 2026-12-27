unit cart;

{$mode objfpc}{$H+}

interface

type
  TCart = class
    Price: Integer;
    Discount: Integer;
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
  Discount := 1;
end;

function Describe(o: TObject): string;
begin
  Result := 'price=' + IntToStr(TCart(o).Price) + ',discount=' + IntToStr(TCart(o).Discount);
end;

end.
