--  The host of the plug-in pattern: it keeps running, unloads the library, which
--  finalizes it, and loads the new one, which initializes itself.
--  "host loop-unload" shows what unloading does while a loop of the plug-in runs.
with Ada.Command_Line;
with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Text_IO;              use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Interfaces.C;             use Interfaces.C;
with Interfaces.C.Strings;     use Interfaces.C.Strings;
with System;                   use System;

procedure Host is

   function Dlopen (File : char_array; Mode : int) return Address
     with Import, Convention => C, External_Name => "dlopen";
   function Dlsym (Handle : Address; Name : char_array) return Address
     with Import, Convention => C, External_Name => "dlsym";
   function Dlclose (Handle : Address) return int
     with Import, Convention => C, External_Name => "dlclose";

   RTLD_NOW    : constant := 2;
   RTLD_NOLOAD : constant := 4;

   type Step_Fn is access function (Count, Calls : access Integer) return Integer with Convention => C;
   type Make_Fn is access function return Address with Convention => C;
   type Price_Fn is access function (Cart : Address) return chars_ptr with Convention => C;
   type Size_Fn is access function return Integer with Convention => C;
   type Loop_Fn is access procedure (Word : access Integer) with Convention => C;

   function To_Step is new Ada.Unchecked_Conversion (Address, Step_Fn);
   function To_Make is new Ada.Unchecked_Conversion (Address, Make_Fn);
   function To_Price is new Ada.Unchecked_Conversion (Address, Price_Fn);
   function To_Size is new Ada.Unchecked_Conversion (Address, Size_Fn);
   function To_Loop is new Ada.Unchecked_Conversion (Address, Loop_Fn);

   File : constant String := "./libplugin.so";
   Lib  : Address := Null_Address;

   Step  : Step_Fn;
   Price : Price_Fn;
   Size  : Size_Fn;

   Count : aliased Integer := 0;
   Calls : aliased Integer := 0;
   Word  : aliased Integer := 0;

   function Img (N : Integer) return String is (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Both));

   function Name (W : Integer) return String is
     (case W is when 1 => "old", when 2 => "new", when 3 => "misfit", when others => "nothing");

   procedure Say (Key, Answer, Saw : String) is
   begin
      Put_Line (Key & ASCII.HT & Answer & ASCII.HT & Saw);
      Flush;
   end Say;

   procedure Load (Version : String) is
   begin
      Ada.Directories.Copy_File ("out/" & Version & "/libplugin.so", File);
      Lib := Dlopen (To_C (File), RTLD_NOW);
      if Lib = Null_Address then
         raise Program_Error with "cannot load " & Version;
      end if;
      Step := To_Step (Dlsym (Lib, To_C ("plugin_step")));
      Price := To_Price (Dlsym (Lib, To_C ("plugin_price")));
      Size := To_Size (Dlsym (Lib, To_C ("plugin_cart_size")));
   end Load;

   procedure Swap (Version : String; Expect : Integer) is
      Got : Integer;
   begin
      if not Ada.Environment_Variables.Exists ("NOSWAP") then
         if Dlclose (Lib) /= 0 or else Dlopen (To_C (File), RTLD_NOW + RTLD_NOLOAD) /= Null_Address then
            raise Program_Error with "the library was not unloaded";
         end if;
         Ada.Directories.Delete_File (File);
         Load (Version);
      end if;
      Got := Step (Count'Access, Calls'Access);
      if Got /= Expect then
         raise Program_Error with "the new code did not arrive: " & Version;
      end if;
   end Swap;

begin
   Load ("v1");
   if Ada.Command_Line.Argument_Count > 0 then
      declare
         Run : constant Loop_Fn := To_Loop (Dlsym (Lib, To_C ("plugin_loop")));
         task Worker;
         task body Worker is
         begin
            Run (Word'Access);
         end Worker;
      begin
         delay 0.3;
         Put_Line ("unload: the loop writes " & Name (Word) & ", unloading the library");
         Flush;
         Put_Line ("unload: dlclose returned " & Img (Integer (Dlclose (Lib))));
         Flush;
         delay 0.3;
         Put_Line ("unload: still running");
         Flush;
         abort Worker;
      end;
      return;
   end if;

   declare
      Cart    : constant Address := To_Make (Dlsym (Lib, To_C ("plugin_make_cart"))).all;
      Made_As : constant Integer := Size.all;
      Before, Before_Calls, Got : Integer;
   begin
      for I in 1 .. 3 loop
         Got := Step (Count'Access, Calls'Access);
      end loop;
      Before := Count;
      Before_Calls := Calls;

      Swap ("v2", 2);
      Say ("keeps-state",
           (if Count = Before + 1 and then Value (Price (Cart)) = String'(" 5") then "partly" else "no"),
           "only what the host and the heap hold: the counter of the host went on from " & Img (Before) & " to "
           & Img (Count) & " and the object has price" & Value (Price (Cart)) & ", the counter of the library went from "
           & Img (Before_Calls) & " to " & Img (Calls));
      Say ("new-fields", (if Size.all > Made_As then "no" else "yes"),
           "the object made before stays " & Img (Made_As) & " bytes, a cart of the new version has "
           & Img (Size.all) & "; nothing converts it");

      Before := Count;
      Swap ("misfit", 3);
      Say ("refuses-misfit", "no",
           "accepted: the new code reads the price 5 of the old object as" & Value (Price (Cart)));

      Before := Count;
      Swap ("v1", 1);
      Say ("way-back", (if Count = Before + 1 then "partly" else "no"),
           "no command for it: loading the first library again runs the old code, the counter of the host goes on from "
           & Img (Before) & " to " & Img (Count) & ", the counter of the library starts again at " & Img (Calls));
   end;

   --  The loop: the pattern unloads first, which "loop-unload" shows. Here the
   --  new library is loaded beside the old one, under another name.
   declare
      Run : constant Loop_Fn := To_Loop (Dlsym (Lib, To_C ("plugin_loop")));
      task Worker;
      task body Worker is
      begin
         Run (Word'Access);
      end Worker;
      Second : Address;
   begin
      delay 0.3;
      Ada.Directories.Copy_File ("out/v2/libplugin.so", "./libplugin2.so");
      Second := Dlopen (To_C ("./libplugin2.so"), RTLD_NOW);
      Got_Second : declare
         New_Step : constant Step_Fn := To_Step (Dlsym (Second, To_C ("plugin_step")));
      begin
         if New_Step (Count'Access, Calls'Access) /= 2 then
            raise Program_Error with "the new code did not arrive: loop";
         end if;
      end Got_Second;
      delay 0.3;
      Say ("loop-moves-on", (if Word = 2 then "yes" else "no"),
           "beside the loaded new library the running loop writes " & Name (Word));
      abort Worker;
   end;
end Host;
