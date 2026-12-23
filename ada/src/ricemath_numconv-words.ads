--  English number names in the short scale, without `and`.

package Ricemath_Numconv.Words
  with SPARK_Mode => On
is

   --  Longest output: far below this bound.
   Max_Words : constant := 1024;

   --  Writes a whole number in English words: `minus one hundred
   --  twenty-one`. Short scale names through undecillion, hyphens, no
   --  `and`. Units: none.
   --  Errors: Length naming `out` with the needed length and the found
   --  length when `Out_Buf` is too short; `Out_Buf` is then unchanged.
   --  All values are valid.
   procedure Write_Cardinal
     (Value : Int128; Out_Buf : in out String; Result : out Text_Result);

   --  Writes a position in words: `one thousand twenty-first`. Only the
   --  last word changes. Units: none.
   --  Errors: as Write_Cardinal.
   procedure Write_Ordinal
     (Value : U128; Out_Buf : in out String; Result : out Text_Result);

   --  Writes a position as digits with an ending: `21st`, `112th`.
   --  11, 12 and 13 (mod 100) use `th`; else the last digit gives `st`,
   --  `nd`, `rd` or `th`. Units: none.
   --  Errors: as Write_Cardinal.
   procedure Write_Ordinal_Number
     (Value : U128; Out_Buf : in out String; Result : out Text_Result);

end Ricemath_Numconv.Words;
