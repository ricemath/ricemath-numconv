--  Fractions, best fractions and mixed numbers. A port of the Rust module
--  `fraction`. A fraction is in lowest terms with a denominator of at least 1.
with Interfaces;

package Ricemath_Numconv.Fraction
  with SPARK_Mode => Off
is

   --  Rust `u64`.
   subtype U64 is Interfaces.Unsigned_64;

   --  Rust `(i128, u128)`.
   type Fraction_Value is record
      Num : Int128 := 0;
      Den : U128 := 1;
   end record;

   type Fraction_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Fraction_Value;

         when False =>
            Err : Error;
      end case;
   end record;

   --  Rust `(i128, i128, u128)`: whole part, numerator with the sign of the
   --  value, denominator.
   type Mixed_Value is record
      Whole : Int128 := 0;
      Num   : Int128 := 0;
      Den   : U128 := 1;
   end record;

   type Mixed_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Mixed_Value;

         when False =>
            Err : Error;
      end case;
   end record;

   type Float_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Long_Float := 0.0;

         when False =>
            Err : Error;
      end case;
   end record;

   type Count_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Value : Natural := 0;

         when False =>
            Err : Error;
      end case;
   end record;

   --  The text is the first Len characters of the output buffer. Exact is
   --  true when the text is the exact value.
   type Decimal_Result (Ok : Boolean := False) is record
      case Ok is
         when True =>
            Len   : Natural := 0;
            Exact : Boolean := False;

         when False =>
            Err : Error;
      end case;
   end record;

   type Rounding is (Half_Even, Half_Up, Toward_Zero);

   --  Reads "-0.75" or "1.5e-3" and gives the exact fraction. Units: none.
   --  Errors: Invalid_Input naming `text`; Overflow when it does not fit.
   function Decimal_Text_To_Fraction (Text : String) return Fraction_Result;

   --  The exact value of a finite double. Example: 0.5 is 1/2.
   --  Errors: Invalid_Input naming `x` (NaN, infinity); Overflow.
   function Float_To_Fraction_Exact (X : Long_Float) return Fraction_Result;

   --  The fraction nearest to Num/Den with a denominator of at most
   --  Max_Denominator. A tie goes to the smaller denominator.
   --  Errors: Invalid_Input naming `den` or `max_denominator`; Overflow.
   function Best_Fraction_Exact
     (Num : Int128; Den : U128; Max_Denominator : U64) return Fraction_Result;

   --  Best_Fraction_Exact of the exact value of X. Pi with 10 gives 22/7.
   function Best_Fraction
     (X : Long_Float; Max_Denominator : U64) return Fraction_Result;

   --  Best_Fraction_Exact of the exact value of a decimal text.
   function Best_Fraction_Text
     (Text : String; Max_Denominator : U64) return Fraction_Result;

   --  Rounds X to a multiple of 1/Denominator (ties to even). Gives the
   --  whole part and the reduced remainder with the sign of X.
   --  Errors: Invalid_Input naming `denominator` or `x`; Overflow.
   function Nearest_Fraction_Of
     (X : Long_Float; Denominator : U64) return Mixed_Result;

   --  X minus its nearest multiple of 1/Denominator.
   function Nearest_Fraction_Error
     (X : Long_Float; Denominator : U64) return Float_Result;

   --  "2 5/16", "-3/4" or "5". Errors: Invalid_Input naming `den`; Length
   --  when Out_Buf is too short (Out_Buf is then unchanged).
   procedure Write_Mixed
     (Num     : Int128;
      Den     : U128;
      Out_Buf : in out String;
      Result  : out Text_Result);

   --  "37/16" or "-5/2" in lowest terms. Errors as Write_Mixed.
   procedure Write_Fraction
     (Num     : Int128;
      Den     : U128;
      Out_Buf : in out String;
      Result  : out Text_Result);

   --  Reads "3/4", "-2 5/16", a vulgar fraction in UTF-8 or a whole number.
   --  Errors: Invalid_Input naming `text` or `den`; Overflow.
   function Parse_Fraction (Text : String) return Fraction_Result;

   --  True when Den is above zero and has only the prime factors 2 and 5.
   function Is_Terminating_Decimal (Den : U128) return Boolean;

   --  The decimal places of 1/Den. Errors: Invalid_Input naming `den`.
   function Decimal_Digits_Needed (Den : U128) return Count_Result;

   --  Num/Den with Decimals places (0 to 100). A result that rounds to zero
   --  has no sign. Errors: Invalid_Input naming `den` or `digits`; Overflow
   --  (Den above 2**128 / 10); Length.
   procedure Fraction_To_Decimal_Text
     (Num      : Int128;
      Den      : U128;
      Decimals : Natural;
      Mode     : Rounding;
      Out_Buf  : in out String;
      Result   : out Decimal_Result);

   --  23.99 with 16 gives `2' 0"`. Errors: as Nearest_Fraction_Of, Length.
   procedure Write_Feet_Inches
     (Total_Inches : Long_Float;
      Denominator  : U64;
      Out_Buf      : in out String;
      Result       : out Text_Result);

end Ricemath_Numconv.Fraction;
