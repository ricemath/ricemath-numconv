--  Numbers as text and back. An error is a value, not an exception.

package Ricemath_Numconv
  with SPARK_Mode => On
is

   Version : constant String := "0.1.0";

   --  The Rust i128 and u128.
   type Int128 is range -(2**127) .. 2**127 - 1;
   type U128 is mod 2**128;

   type Error_Kind is (Invalid_Input, Length, Overflow, Write);

   Max_Label : constant := 96;

   --  A name or a rule: the Rust `&'static str` of an error.
   type Label is record
      Len  : Natural range 0 .. Max_Label := 0;
      Text : String (1 .. Max_Label) := [others => ' '];
   end record;

   function To_Label (S : String) return Label
   with Pre => S'Length <= Max_Label;

   function Image (L : Label) return String
   with Post => Image'Result'Length = L.Len;

   type Error (Kind : Error_Kind := Write) is record
      case Kind is
         when Invalid_Input =>
            Name   : Label;
            Reason : Label;

         when Length =>
            Length_Name : Label;
            Expected    : Natural;
            Found       : Natural;

         when Overflow =>
            Fn : Label;

         when Write =>
            null;
      end case;
   end record;

   --  The Rust `Result<i128, Error>`.
   type Int_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Int128 := 0;

         when False =>
            Err : Error;
      end case;
   end record;

   --  The Rust `Result<&str, Error>` of a writer: the text is the first
   --  Len characters of the output buffer.
   type Text_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Len : Natural := 0;

         when False =>
            Err : Error;
      end case;
   end record;

   --  The Rust `Display` text of an error.
   function Error_Text (E : Error) return String;

   function Invalid_Input_Error (Name, Reason : String) return Error
   with Pre => Name'Length <= Max_Label and then Reason'Length <= Max_Label;

   function Length_Error
     (Name : String; Expected, Found : Natural) return Error
   with Pre => Name'Length <= Max_Label;

   function Overflow_Error (Function_Name : String) return Error
   with Pre => Function_Name'Length <= Max_Label;

   function Write_Error return Error;

end Ricemath_Numconv;
