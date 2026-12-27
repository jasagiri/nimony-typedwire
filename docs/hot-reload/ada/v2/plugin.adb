with System.Address_To_Access_Conversions;

package body Plugin is

   type Cart_Type is record
      Price : Integer := 5;
      Discount : Integer := 1;
   end record;

   package Carts is new System.Address_To_Access_Conversions (Cart_Type);

   type Cart_Access is access Cart_Type;

   Made : Integer := 0;

   function Step (Count : access Integer; Calls : access Integer) return Integer is
   begin
      Count.all := Count.all + 1;
      Made := Made + 1;
      Calls.all := Made;
      return 2;
   end Step;

   function Make_Cart return System.Address is
      C : constant Cart_Access := new Cart_Type;
   begin
      return C.all'Address;
   end Make_Cart;

   function Price (Cart : System.Address) return Interfaces.C.Strings.chars_ptr is
      C : constant Carts.Object_Pointer := Carts.To_Pointer (Cart);
   begin
      return Interfaces.C.Strings.New_String (Integer'Image (C.Price));
   end Price;

   function Cart_Size return Integer is
   begin
      return Cart_Type'Size / 8;
   end Cart_Size;

   procedure Run_Loop (Word : access Integer) is
   begin
      loop
         Word.all := 2;
         delay 0.01;
      end loop;
   end Run_Loop;

end Plugin;
