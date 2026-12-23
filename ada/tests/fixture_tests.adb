with AUnit.Assertions; use AUnit.Assertions;
with Ada.Exceptions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fixture_Reader; use Fixture_Reader;
with Fixture_Replay;

package body Fixture_Tests is

   --  The tests run from the repository root.
   Values : constant String := "tests/fixtures/values.tsv";

   --  The row counts that the Go reader gives for the same file.
   Go_Rows       : constant := 4641;
   Go_Roman_Rows : constant := 3999;

   function Count (T : Table; Name : String) return Natural is
      C : constant Natural := Col (T, "function");
      N : Natural := 0;
   begin
      for R in 1 .. Natural (T.Rows.Length) loop
         if Field (T, R, C) = Name then
            N := N + 1;
         end if;
      end loop;
      return N;
   end Count;

   procedure Row_Counts (T : in out Fixture) is
      pragma Unreferenced (T);
      Tab : constant Table := Read (Values);
   begin
      Assert (Natural (Tab.Columns.Length) = 5, "five columns");
      Assert (Col (Tab, "scale") = 5, "scale is column 5");
      Assert (Col (Tab, "nothing") = 0, "absent column");
      Assert (Natural (Tab.Rows.Length) = Go_Rows, "row count");
      Assert (Count (Tab, "roman") = Go_Roman_Rows, "roman row count");
   end Row_Counts;

   procedure Bad_Row (T : in out Fixture) is
      pragma Unreferenced (T);
      Path : constant String := "target/ada/bad_row.tsv";
      File : Ada.Text_IO.File_Type;
      Seen : Boolean := False;
   begin
      Ada.Text_IO.Create (File, Ada.Text_IO.Out_File, Path);
      Ada.Text_IO.Put_Line (File, "# comment");
      Ada.Text_IO.Put_Line (File, "a" & ASCII.HT & "b");
      Ada.Text_IO.Put_Line (File, "1" & ASCII.HT & "2");
      Ada.Text_IO.Put_Line (File, "3");
      Ada.Text_IO.Close (File);
      begin
         declare
            Tab : constant Table := Read (Path);
         begin
            Assert (Tab.Rows.Is_Empty, "must not read");
         end;
      exception
         when E : Fixture_Error =>
            Seen := True;
            Assert
              (Ada.Exceptions.Exception_Message (E)
               = Path & ":4: 1 fields, expected 2",
               "message names the line");
      end;
      Assert (Seen, "bad row raises");
   end Bad_Row;

   function Echo (Args : String_Vectors.Vector) return Fixture_Replay.Outcome
   is
   begin
      return
        (Failed => False,
         Kind   => Null_Unbounded_String,
         Value  => Args (1));
   end Echo;

   function Always_Error
     (Args : String_Vectors.Vector) return Fixture_Replay.Outcome
   is
      pragma Unreferenced (Args);
   begin
      return
        (Failed => True,
         Kind   => To_Unbounded_String ("invalid"),
         Value  => Null_Unbounded_String);
   end Always_Error;

   procedure Replay_Rules (T : in out Fixture) is
      pragma Unreferenced (T);
      Tab : constant Table := Read (Values);
      Err : constant Fixture_Replay.Report :=
        Fixture_Replay.Replay (Tab, "roman", Always_Error'Access, 0.0);
      Tight : constant Fixture_Replay.Report :=
        Fixture_Replay.Replay (Tab, "roman", Echo'Access, 0.5);
      Loose : constant Fixture_Replay.Report :=
        Fixture_Replay.Replay (Tab, "roman", Echo'Access, 1.0);
   begin
      Assert (Err.Rows = Go_Roman_Rows, "replay row count");
      Assert (Err.Failures = Go_Roman_Rows, "errors on value rows fail");
      Assert (Tight.Failures = Go_Roman_Rows, "tolerance 0.5 rejects");
      Assert (Loose.Failures = 0, "tolerance 1.0 accepts");
      Assert (Loose.Worst = 1.0, "worst error");
   end Replay_Rules;

   procedure Rel_Error_Rules (T : in out Fixture) is
      pragma Unreferenced (T);
      use Fixture_Replay;
   begin
      Assert (Rel_Error ("abc", "abc") = 0.0, "equal text");
      Assert (Rel_Error ("abc", "abd") = 1.0, "other text");
      Assert (Rel_Error ("1.0", "1") = 0.0, "equal numbers");
      Assert (abs (Rel_Error ("1.5", "1.0") - 0.5) < 1.0e-12, "relative");
      Assert (Rel_Error ("0.25", "0") = 0.25, "zero want");
      Assert (Rel_Error ("", "1") = 1.0, "empty field");
   end Rel_Error_Rules;

end Fixture_Tests;
