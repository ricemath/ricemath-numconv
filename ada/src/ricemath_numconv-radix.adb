package body Ricemath_Numconv.Radix
  with SPARK_Mode => Off
is
   --  SPARK off: 128-bit checked arithmetic with no useful proof bound.

   use type Interfaces.Unsigned_32;

   Max_Digits : constant := 129;

   Half : constant U128 := 2**127;

   subtype Digit_Text is String (1 .. Max_Digits);

   function Text_Error return Error
   is (Invalid_Input_Error
         ("text", "must contain digits permitted by the base and sign rule"));

   function Base_Error return Error
   is (Invalid_Input_Error ("base", "must be from 2 to 36"));

   function Push_Error return Error
   is (Overflow_Error ("radix digits"));

   function Fail (E : Error) return Int_Result
   is ((Ok => False, Err => E));

   function Magnitude (V : Int128) return U128
   is (if V < 0 then U128 (-(V + 1)) + 1 else U128 (V));

   function Signed
     (Mag : U128; Negative : Boolean; Overflow : Error) return Int_Result is
   begin
      if Negative and then Mag = Half then
         return (Ok => True, Value => Int128'First);
      elsif Mag >= Half then
         return Fail (Overflow);
      else
         return
           (Ok    => True,
            Value => (if Negative then -Int128 (Mag) else Int128 (Mag)));
      end if;
   end Signed;

   --  Combines multiplication and addition before checking the signed bound.
   function Step
     (Value, Base, Digit : Int128; Overflow : Error) return Int_Result
   is
      Negative : constant Boolean := (Value < 0) /= (Base < 0);
      Mag_V    : constant U128 := Magnitude (Value);
      Mag_B    : constant U128 := Magnitude (Base);
      Dig      : constant U128 := Magnitude (Digit);
      Mag      : U128;
   begin
      if Mag_V /= 0 and then Mag_B > U128'Last / Mag_V then
         return Fail (Overflow);
      end if;
      Mag := Mag_V * Mag_B;
      if Negative = (Digit < 0) then
         if Mag > U128'Last - Dig then
            return Fail (Overflow);
         end if;
         return Signed (Mag + Dig, Negative, Overflow);
      elsif Mag >= Dig then
         return Signed (Mag - Dig, Negative, Overflow);
      else
         return Signed (Dig - Mag, not Negative, Overflow);
      end if;
   end Step;

   --  The value of a digit below Base, or -1 for any other character.
   function Digit_Value (C : Character; Base : Base_Type) return Integer is
      V : Integer;
   begin
      case C is
         when '0' .. '9' =>
            V := Character'Pos (C) - Character'Pos ('0');

         when 'a' .. 'z' =>
            V := Character'Pos (C) - Character'Pos ('a') + 10;

         when 'A' .. 'Z' =>
            V := Character'Pos (C) - Character'Pos ('A') + 10;

         when others     =>
            return -1;
      end case;
      return (if Base_Type (V) < Base then V else -1);
   end Digit_Value;

   function Symbol (V : Natural) return Character
   is (if V < 10
       then Character'Val (Character'Pos ('0') + V)
       else Character'Val (Character'Pos ('a') + V - 10));

   --  Adds a character to the reversed digits; the buffer holds 129.
   procedure Push
     (Digits_Buf : in out Digit_Text;
      Length     : in out Natural;
      C          : Character;
      Ok         : out Boolean) is
   begin
      Ok := Length < Max_Digits;
      if Ok then
         Length := Length + 1;
         Digits_Buf (Length) := C;
      end if;
   end Push;

   --  Writes the reversed digits only after the output length is checked.
   procedure Copy_Digits
     (Digits_Buf : Digit_Text;
      Length     : Natural;
      Out_Buf    : in out String;
      Result     : out Text_Result) is
   begin
      if Out_Buf'Length < Length then
         Result :=
           (Ok => False, Err => Length_Error ("out", Length, Out_Buf'Length));
         return;
      end if;
      for I in 1 .. Length loop
         Out_Buf (Out_Buf'First + I - 1) := Digits_Buf (Length - I + 1);
      end loop;
      Result := (Ok => True, Len => Length);
   end Copy_Digits;

   procedure Write_Radix
     (Value   : Int128;
      Base    : Base_Type;
      Out_Buf : in out String;
      Result  : out Text_Result)
   is
      Buf    : Digit_Text := [others => ' '];
      Length : Natural := 0;
      Mag    : U128 := Magnitude (Value);
      B      : constant U128 := U128 (Base);
      Ok     : Boolean := True;
   begin
      if Base not in 2 .. 36 then
         Result := (Ok => False, Err => Base_Error);
         return;
      end if;
      loop
         Push (Buf, Length, Symbol (Natural (Mag mod B)), Ok);
         Mag := Mag / B;
         exit when Mag = 0 or else not Ok;
      end loop;
      if Ok and then Value < 0 then
         Push (Buf, Length, '-', Ok);
      end if;
      if not Ok then
         Result := (Ok => False, Err => Push_Error);
         return;
      end if;
      Copy_Digits (Buf, Length, Out_Buf, Result);
   end Write_Radix;

   function Parse_Radix (Text : String; Base : Base_Type) return Int_Result is
      Negative : Boolean;
      First    : Integer;
      Mag      : U128 := 0;
      Overflow : constant Error := Overflow_Error ("parse_radix");
      B        : constant U128 := U128 (Base);
   begin
      if Base not in 2 .. 36 then
         return Fail (Base_Error);
      end if;
      Negative := Text'Length > 0 and then Text (Text'First) = '-';
      First := (if Negative then Text'First + 1 else Text'First);
      if First > Text'Last then
         return Fail (Text_Error);
      end if;
      for I in First .. Text'Last loop
         declare
            D : constant Integer := Digit_Value (Text (I), Base);
         begin
            if D < 0 then
               return Fail (Text_Error);
            end if;
            if Mag > U128'Last / B then
               return Fail (Overflow);
            end if;
            Mag := Mag * B;
            if Mag > U128'Last - U128 (D) then
               return Fail (Overflow);
            end if;
            Mag := Mag + U128 (D);
         end;
      end loop;
      return Signed (Mag, Negative, Overflow);
   end Parse_Radix;

   procedure Write_Negative_Radix
     (Value   : Int128;
      Base    : Base_Type;
      Out_Buf : in out String;
      Result  : out Text_Result)
   is
      Buf    : Digit_Text := [others => ' '];
      Length : Natural := 0;
      V      : Int128 := Value;
      B      : constant Int128 := Int128 (Base);
      Ok     : Boolean := True;
   begin
      if Base not in 2 .. 36 then
         Result := (Ok => False, Err => Base_Error);
         return;
      end if;
      loop
         declare
            R : constant Int128 := V mod B;
         begin
            Push (Buf, Length, Symbol (Natural (R)), Ok);
            V := -(V / B - (if V < 0 and then R /= 0 then 1 else 0));
         end;
         exit when V = 0 or else not Ok;
      end loop;
      if not Ok then
         Result := (Ok => False, Err => Push_Error);
         return;
      end if;
      Copy_Digits (Buf, Length, Out_Buf, Result);
   end Write_Negative_Radix;

   function Parse_Negative_Radix
     (Text : String; Base : Base_Type) return Int_Result
   is
      Overflow : constant Error := Overflow_Error ("parse_negative_radix");
      Value    : Int128 := 0;
   begin
      if Base not in 2 .. 36 then
         return Fail (Base_Error);
      end if;
      if Text'Length = 0 then
         return Fail (Text_Error);
      end if;
      for C of Text loop
         declare
            D : constant Integer := Digit_Value (C, Base);
         begin
            if D < 0 then
               return Fail (Text_Error);
            end if;
            declare
               R : constant Int_Result :=
                 Step (Value, -Int128 (Base), Int128 (D), Overflow);
            begin
               if not R.Ok then
                  return R;
               end if;
               Value := R.Value;
            end;
         end;
      end loop;
      return (Ok => True, Value => Value);
   end Parse_Negative_Radix;

   procedure Write_Balanced_Ternary
     (Value : Int128; Out_Buf : in out String; Result : out Text_Result)
   is
      Buf    : Digit_Text := [others => ' '];
      Length : Natural := 0;
      V      : Int128 := Value;
      Ok     : Boolean := True;
   begin
      loop
         declare
            R : constant Int128 := V mod 3;
            C : Character;
         begin
            V := V / 3 - (if V < 0 and then R /= 0 then 1 else 0);
            if R = 0 then
               C := '0';
            elsif R = 1 then
               C := '+';
            else
               V := V + 1;
               C := '-';
            end if;
            Push (Buf, Length, C, Ok);
         end;
         exit when V = 0 or else not Ok;
      end loop;
      if not Ok then
         Result := (Ok => False, Err => Push_Error);
         return;
      end if;
      Copy_Digits (Buf, Length, Out_Buf, Result);
   end Write_Balanced_Ternary;

   function Parse_Balanced_Ternary (Text : String) return Int_Result is
      Overflow : constant Error := Overflow_Error ("parse_balanced_ternary");
      Value    : Int128 := 0;
      D        : Int128;
   begin
      if Text'Length = 0 then
         return Fail (Text_Error);
      end if;
      for C of Text loop
         case C is
            when '-'    =>
               D := -1;

            when '0'    =>
               D := 0;

            when '+'    =>
               D := 1;

            when others =>
               return Fail (Text_Error);
         end case;
         declare
            R : constant Int_Result := Step (Value, 3, D, Overflow);
         begin
            if not R.Ok then
               return R;
            end if;
            Value := R.Value;
         end;
      end loop;
      return (Ok => True, Value => Value);
   end Parse_Balanced_Ternary;

end Ricemath_Numconv.Radix;
