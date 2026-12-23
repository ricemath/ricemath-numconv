--  Reader for the tab separated fixture files of tests/fixtures.
--  Test code: it raises Fixture_Error, the library gives errors as values.
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded;

package Fixture_Reader is

   package String_Vectors is new
     Ada.Containers.Vectors
       (Positive,
        Ada.Strings.Unbounded.Unbounded_String,
        Ada.Strings.Unbounded."=");

   package Row_Vectors is new
     Ada.Containers.Vectors
       (Positive,
        String_Vectors.Vector,
        String_Vectors."=");

   type Table is record
      Columns : String_Vectors.Vector;
      Rows    : Row_Vectors.Vector;
   end record;

   --  The message names the file and the line: "path:line: text".
   Fixture_Error : exception;

   --  Skips lines that start with '#'. The first other line holds the
   --  column names. A row with another field count raises Fixture_Error.
   function Read (Path : String) return Table;

   --  The index of a column, or 0 when it is absent.
   function Col (T : Table; Name : String) return Natural;

   --  The text of one field.
   function Field (T : Table; Row, Column : Positive) return String;

   --  The Go strings.Split: an empty text gives one empty item.
   function Split
     (Text : String; Sep : Character) return String_Vectors.Vector;

end Fixture_Reader;
