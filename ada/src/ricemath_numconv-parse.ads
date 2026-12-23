--  Strict English cardinal names in the short scale.

package Ricemath_Numconv.Parse
  with SPARK_Mode => On
is

   --  Reads English number words and gives the number: `minus one hundred
   --  twenty-one` is -121. It reads exactly the English form of the
   --  cardinal writer: lowercase short scale names through undecillion,
   --  single spaces, hyphens in compound tens, and an optional `minus `
   --  prefix. It does not accept `and`, extra zero groups or `minus zero`.
   --  Errors: Invalid_Input naming `text` and the failed rule; Overflow of
   --  `parse_cardinal` when the value does not fit in Int128. Each
   --  arithmetic step is checked.
   function Parse_Cardinal (Text : String) return Int_Result;

end Ricemath_Numconv.Parse;
