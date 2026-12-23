--  Roman numerals from 1 to 3999 in the standard subtractive form.
with Interfaces;

package Ricemath_Numconv.Roman
  with SPARK_Mode => On
is

   --  Rust `u16`.
   subtype U16 is Interfaces.Unsigned_16;

   --  Longest numeral (3888 is MMMDCCCLXXXVIII).
   Max_Roman : constant := 15;

   --  Writes `Value` in upper case, greedy over the table M CM D CD C XC L
   --  XL X IX V IV I; 1994 is `MCMXCIV`. Units: none.
   --  Errors: Invalid_Input naming `value` when it is 0 or above 3999;
   --  Write when `Out_Buf` is too short (Rust: the writer fails). An
   --  error leaves `Out_Buf` unchanged.
   procedure Write_Roman
     (Value : U16; Out_Buf : in out String; Result : out Text_Result);

   --  Reads a standard Roman numeral in upper case: the parts are summed,
   --  the sum is written again, and the two texts are compared. `IIII` and
   --  `IC` are errors. Units: none.
   --  Errors: Invalid_Input naming `text`.
   function Parse_Roman (Text : String) return Int_Result;

end Ricemath_Numconv.Roman;
