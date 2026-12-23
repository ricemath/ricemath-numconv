with Ada.Text_IO;

package body Fixture_Reader is

   use Ada.Strings.Unbounded;
   use type Ada.Containers.Count_Type;

   function Split
     (Text : String; Sep : Character) return String_Vectors.Vector
   is
      Result : String_Vectors.Vector;
      Start  : Positive := Text'First;
   begin
      for I in Text'Range loop
         if Text (I) = Sep then
            Result.Append (To_Unbounded_String (Text (Start .. I - 1)));
            Start := I + 1;
         end if;
      end loop;
      Result.Append (To_Unbounded_String (Text (Start .. Text'Last)));
      return Result;
   end Split;

   function Image (N : Natural) return String is
      Text : constant String := Natural'Image (N);
   begin
      return Text (Text'First + 1 .. Text'Last);
   end Image;

   function Read (Path : String) return Table is
      File    : Ada.Text_IO.File_Type;
      Result  : Table;
      Line_No : Natural := 0;
   begin
      begin
         Ada.Text_IO.Open (File, Ada.Text_IO.In_File, Path);
      exception
         when Ada.Text_IO.Name_Error | Ada.Text_IO.Use_Error =>
            raise Fixture_Error with Path & ":0: cannot open the file";
      end;
      while not Ada.Text_IO.End_Of_File (File) loop
         declare
            Raw  : constant String := Ada.Text_IO.Get_Line (File);
            Last : constant Natural :=
              (if Raw'Length > 0 and then Raw (Raw'Last) = ASCII.CR
               then Raw'Last - 1
               else Raw'Last);
         begin
            Line_No := Line_No + 1;
            if Last < Raw'First or else Raw (Raw'First) /= '#' then
               declare
                  Fields : constant String_Vectors.Vector :=
                    Split (Raw (Raw'First .. Last), ASCII.HT);
               begin
                  if Result.Columns.Is_Empty then
                     Result.Columns := Fields;
                  elsif Fields.Length /= Result.Columns.Length then
                     Ada.Text_IO.Close (File);
                     raise Fixture_Error
                       with
                         Path
                         & ":"
                         & Image (Line_No)
                         & ": "
                         & Image (Natural (Fields.Length))
                         & " fields, expected "
                         & Image (Natural (Result.Columns.Length));
                  else
                     Result.Rows.Append (Fields);
                  end if;
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (File);
      return Result;
   end Read;

   function Col (T : Table; Name : String) return Natural is
   begin
      for I in 1 .. Natural (T.Columns.Length) loop
         if To_String (T.Columns (I)) = Name then
            return I;
         end if;
      end loop;
      return 0;
   end Col;

   function Field (T : Table; Row, Column : Positive) return String is
   begin
      return To_String (T.Rows (Row) (Column));
   end Field;

end Fixture_Reader;
