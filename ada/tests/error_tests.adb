with AUnit.Assertions; use AUnit.Assertions;
with Ada.Text_IO;
with Ricemath_Numconv;

package body Error_Tests is

   package R renames Ricemath_Numconv;

   --  The test runs from the repository root, where Cargo.toml is.
   procedure Version (T : in out Fixture) is
      pragma Unreferenced (T);
      File : Ada.Text_IO.File_Type;
      Line : String (1 .. 256);
      Last : Natural;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, "Cargo.toml");
      loop
         Ada.Text_IO.Get_Line (File, Line, Last);
         exit when Last >= 10 and then Line (1 .. 10) = "version = ";
      end loop;
      Ada.Text_IO.Close (File);
      Assert
        (Line (11 .. Last) = '"' & R.Version & '"',
         "Version differs from Cargo.toml: " & Line (1 .. Last));
   end Version;

   procedure Invalid (T : in out Fixture) is
      pragma Unreferenced (T);
   begin
      Assert
        (R.Error_Text (R.Invalid_Input_Error ("base", "must be 2 to 36"))
         = "base: must be 2 to 36",
         "invalid input text");
   end Invalid;

   procedure Length (T : in out Fixture) is
      pragma Unreferenced (T);
   begin
      Assert
        (R.Error_Text (R.Length_Error ("out", 12, 3))
         = "out: length 3, expected 12",
         "length text");
      Assert
        (R.Error_Text (R.Length_Error ("out", 0, 0))
         = "out: length 0, expected 0",
         "zero length text");
   end Length;

   procedure Overflow (T : in out Fixture) is
      pragma Unreferenced (T);
   begin
      Assert
        (R.Error_Text (R.Overflow_Error ("write_roman"))
         = "write_roman: the value does not fit",
         "overflow text");
   end Overflow;

   procedure Write (T : in out Fixture) is
      pragma Unreferenced (T);
   begin
      Assert
        (R.Error_Text (R.Write_Error) = "the writer reported an error",
         "write text");
   end Write;

end Error_Tests;
