--  Digits in positive bases, negative bases, and balanced ternary.
with Interfaces;

package Ricemath_Numconv.Radix
  with SPARK_Mode => On
is

   --  Rust `u32` for a base.
   subtype Base_Type is Interfaces.Unsigned_32;

   --  Writes `Value` in a base from 2 through 36, digits `0-9` and `a-z`.
   --  Negative values have a leading `-`; zero is `0`.
   --  Errors: Invalid_Input naming `base` outside 2 .. 36; Length naming
   --  `out` for a short buffer. An error leaves `Out_Buf` unchanged.
   procedure Write_Radix
     (Value   : Int128;
      Base    : Base_Type;
      Out_Buf : in out String;
      Result  : out Text_Result);

   --  Reads digits in a base from 2 through 36, upper or lower case.
   --  A leading `-` and leading zeroes are accepted; `+`, spaces and empty
   --  digits are not.
   --  Errors: Invalid_Input naming `base` or `text`; Overflow of
   --  `parse_radix` when the value does not fit in Int128.
   function Parse_Radix (Text : String; Base : Base_Type) return Int_Result;

   --  Writes `Value` in the base `-Base` (2 .. 36), with no minus sign and
   --  no leading zeroes except for zero.
   --  Errors: as Write_Radix.
   procedure Write_Negative_Radix
     (Value   : Int128;
      Base    : Base_Type;
      Out_Buf : in out String;
      Result  : out Text_Result);

   --  Reads signless digits in the base `-Base`; `1011` in base 2 is -9.
   --  Errors: Invalid_Input naming `base` or `text`; Overflow of
   --  `parse_negative_radix`.
   function Parse_Negative_Radix
     (Text : String; Base : Base_Type) return Int_Result;

   --  Writes balanced ternary: digits `-`, `0`, `+` worth -1, 0, 1.
   --  Errors: Length naming `out` for a short buffer.
   procedure Write_Balanced_Ternary
     (Value   : Int128;
      Out_Buf : in out String;
      Result  : out Text_Result);

   --  Reads balanced ternary text; `+-` is 2. Leading zeroes are accepted.
   --  Errors: Invalid_Input naming `text`; Overflow of
   --  `parse_balanced_ternary`.
   function Parse_Balanced_Ternary (Text : String) return Int_Result;

end Ricemath_Numconv.Radix;
