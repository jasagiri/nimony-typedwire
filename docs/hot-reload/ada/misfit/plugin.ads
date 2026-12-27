with System;
with Interfaces.C.Strings;

package Plugin is

   --  Count is state of the host, Calls is state of this library.
   function Step (Count : access Integer; Calls : access Integer) return Integer
     with Export, Convention => C, External_Name => "plugin_step";

   function Make_Cart return System.Address
     with Export, Convention => C, External_Name => "plugin_make_cart";

   --  The price of a cart as this version reads it.
   function Price (Cart : System.Address) return Interfaces.C.Strings.chars_ptr
     with Export, Convention => C, External_Name => "plugin_price";

   --  The size of a cart of this version, in bytes.
   function Cart_Size return Integer
     with Export, Convention => C, External_Name => "plugin_cart_size";

   procedure Run_Loop (Word : access Integer)
     with Export, Convention => C, External_Name => "plugin_loop";

end Plugin;
