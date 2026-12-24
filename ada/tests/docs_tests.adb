with AUnit.Assertions; use AUnit.Assertions;
with Ada.Containers.Indefinite_Vectors;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Numconv_Example;

package body Docs_Tests is

   package Line_Vectors is new
     Ada.Containers.Indefinite_Vectors (Positive, String);
   use Line_Vectors;

   --  The tests run from the repository root.
   Doc : constant String := "docs/ada.md";

   Fence : constant String := "```";

   Output : Vector;

   function Number (N : Natural) return String
   is (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Left));

   function Read_Lines (Path : String) return Vector is
      File  : Ada.Text_IO.File_Type;
      Lines : Vector;
   begin
      Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Line : constant String := Ada.Text_IO.Get_Line (File);
         begin
            Lines.Append (Line);
         end;
      end loop;
      Ada.Text_IO.Close (File);
      return Lines;
   end Read_Lines;

   --  The index of the first line from From that equals Text, or 0.
   function Find (Lines : Vector; Text : String; From : Positive) return Natural
   is
   begin
      for I in From .. Natural (Lines.Length) loop
         if Lines (I) = Text then
            return I;
         end if;
      end loop;
      return 0;
   end Find;

   function Has (Text, Part : String) return Boolean
   is (Ada.Strings.Fixed.Index (Text, Part) > 0);

   function Starts (Text, Prefix : String) return Boolean
   is (Text'Length >= Prefix'Length
       and then Text (Text'First .. Text'First + Prefix'Length - 1) = Prefix);

   procedure Say (Line : String) is
   begin
      Output.Append (Line);
   end Say;

   --  The code of the example, without its 6 spaces of indent.
   function Example_Code return Vector is
      Body_Lines : constant Vector :=
        Read_Lines ("ada/examples/numconv_example.adb");
      First      : constant Natural :=
        Find (Body_Lines, "      --  Example begin", 1);
      Last       : constant Natural :=
        Find (Body_Lines, "      --  Example end", 1);
      Result     : Vector;
   begin
      Assert (First > 0 and then Last > First, "example markers");
      for I in First + 1 .. Last - 1 loop
         declare
            L : constant String := Body_Lines (I);
         begin
            if Starts (L, "      ") then
               Result.Append (L (L'First + 6 .. L'Last));
            else
               Result.Append (L);
            end if;
         end;
      end loop;
      return Result;
   end Example_Code;

   --  Each expected line must be equal to the line of the document after
   --  the fence at Fence_At. The failure names the line of the document.
   procedure Compare
     (Lines : Vector; Fence_At : Natural; Expected : Vector; What : String) is
   begin
      Assert (Fence_At > 0, What & ": no block in " & Doc);
      for I in 1 .. Natural (Expected.Length) loop
         Assert
           (Fence_At + I <= Natural (Lines.Length)
            and then Lines (Fence_At + I) = Expected (I),
            Doc & " line " & Number (Fence_At + I) & ": " & What
            & " differs from the example");
      end loop;
      Assert
        (Lines (Fence_At + Natural (Expected.Length) + 1) = Fence,
         Doc & " line " & Number (Fence_At + Natural (Expected.Length) + 1)
         & ": " & What & " has extra lines");
   end Compare;

   procedure Example_Equals_Doc (T : in out Fixture) is
      pragma Unreferenced (T);
      Lines   : constant Vector := Read_Lines (Doc);
      Section : constant Natural := Find (Lines, "## Example", 1);
      Marker  : constant Natural :=
        Find
          (Lines,
           "<!-- expected output of ada/examples/numconv_example.adb -->",
           1);
   begin
      Assert (Section > 0 and then Marker > Section, "example section");
      Output.Clear;
      Numconv_Example.Run (Say'Access);
      Compare
        (Lines, Find (Lines, Fence & "ada", Section), Example_Code, "code");
      Compare
        (Lines, Find (Lines, Fence & "text", Marker), Output, "printed output");
   end Example_Equals_Doc;

   --  Every subprogram of the four public packages has a section.
   procedure Every_Function_Documented (T : in out Fixture) is
      pragma Unreferenced (T);
      Lines : constant Vector := Read_Lines (Doc);
      Specs : constant array (1 .. 4) of access constant String :=
        [new String'("ada/src/ricemath_numconv-parse.ads"),
         new String'("ada/src/ricemath_numconv-radix.ads"),
         new String'("ada/src/ricemath_numconv-roman.ads"),
         new String'("ada/src/ricemath_numconv-words.ads")];
      Found : Natural := 0;
   begin
      for Spec of Specs loop
         for L of Read_Lines (Spec.all) loop
            for Kind of [new String'("   procedure "),
                         new String'("   function ")]
            loop
               if Starts (L, Kind.all) then
                  declare
                     Rest : constant String := L (L'First + Kind'Length .. L'Last);
                     Stop : constant Natural :=
                       Ada.Strings.Fixed.Index (Rest & " ", " ");
                     Name : constant String := Rest (Rest'First .. Stop - 1);
                  begin
                     Found := Found + 1;
                     Assert
                       (Find (Lines, "### `" & Name & "`", 1) > 0,
                        Doc & " has no section for " & Name);
                  end;
               end if;
            end loop;
         end loop;
      end loop;
      Assert (Found = 12, "the specs hold 12 public subprograms");
   end Every_Function_Documented;

   function Key_Line (Lines : Vector; Key : String) return String is
   begin
      for L of Lines loop
         if Starts (L, Key & " = ") then
            return L;
         end if;
      end loop;
      return "";
   end Key_Line;

   procedure Alire_Fields (T : in out Fixture) is
      pragma Unreferenced (T);
      Lines : constant Vector := Read_Lines ("ada/alire.toml");
      Desc  : constant String := Key_Line (Lines, "description");
   begin
      for Key of [new String'("description"), new String'("long-description"),
                  new String'("website"), new String'("authors"),
                  new String'("maintainers"),
                  new String'("maintainers-logins"),
                  new String'("licenses"), new String'("tags")]
      loop
         Assert (Key_Line (Lines, Key.all) /= "", "alire.toml has " & Key.all);
      end loop;
      --  The text is `description = "..."`: 15 characters, 2 quotes.
      Assert (Desc'Length - 15 <= 72, "description has at most 72 characters");
      declare
         Tags   : constant String := Key_Line (Lines, "tags");
         Start  : Natural := 0;
         In_Tag : Boolean := False;
      begin
         for I in Tags'Range loop
            if Tags (I) = '"' then
               if In_Tag then
                  Assert (I - Start - 1 <= 15, "each tag has at most 15 characters");
               else
                  Start := I;
               end if;
               In_Tag := not In_Tag;
            end if;
         end loop;
      end;
      Assert
        (Has (Key_Line (Lines, "maintainers"), "Kevin J. Rice <info@ricemath.com>"),
         "maintainer");
      Assert (Has (Key_Line (Lines, "maintainers-logins"), "justanyone"), "login");
   end Alire_Fields;

end Docs_Tests;
