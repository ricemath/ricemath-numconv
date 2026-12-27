package body Ricemath_Numconv.Fraction
  with SPARK_Mode => Off
is
   --  SPARK off: the text building has no useful length bound to prove.

   use type Interfaces.Unsigned_64;

   Two_127 : constant U128 := 2**127;

   function Den_Zero return Error
   is (Invalid_Input_Error ("den", "must not be zero"));

   function Text_Error return Error
   is (Invalid_Input_Error
         ("text", "must be a decimal number, a fraction or a mixed number"));

   function Not_Finite return Error
   is (Invalid_Input_Error ("x", "must be finite"));

   function Fail (E : Error) return Fraction_Result
   is (Ok => False, Err => E);

   function Mul_Ok (A, B : U128) return Boolean
   is (A = 0 or else B <= U128'Last / A);

   function Add_Ok (A, B : U128) return Boolean
   is (A <= U128'Last - B);

   function GCD (A, B : U128) return U128 is
      X : U128 := A;
      Y : U128 := B;
      T : U128;
   begin
      while Y /= 0 loop
         T := X mod Y;
         X := Y;
         Y := T;
      end loop;
      return X;
   end GCD;

   function Magnitude (V : Int128) return U128
   is (if V = Int128'First
       then Two_127
       elsif V < 0
       then U128 (-V)
       else U128 (V));

   --  Gives +-M as an Int128. Ok is false when it does not fit.
   procedure Signed
     (Negative : Boolean; M : U128; Value : out Int128; Ok : out Boolean) is
   begin
      Value := 0;
      Ok := True;
      if Negative and then M = Two_127 then
         Value := Int128'First;
      elsif M >= Two_127 then
         Ok := False;
      elsif Negative then
         Value := -Int128 (M);
      else
         Value := Int128 (M);
      end if;
   end Signed;

   function Reduce
     (Negative : Boolean; N, D : U128; Fn : String) return Fraction_Result
   is
      G  : U128;
      V  : Int128;
      Ok : Boolean;
   begin
      if D = 0 then
         return Fail (Den_Zero);
      end if;
      G := GCD (N, D);
      Signed (Negative, N / G, V, Ok);
      if not Ok then
         return Fail (Overflow_Error (Fn));
      end if;
      return (Ok => True, Value => (Num => V, Den => D / G));
   end Reduce;

   --  Splits a finite double into sign, mantissa and exponent: X = M * 2**E.
   procedure Decompose
     (X        : Long_Float;
      Negative : out Boolean;
      M        : out U64;
      E        : out Integer;
      Ok       : out Boolean) is
   begin
      Negative := Long_Float'Copy_Sign (1.0, X) < 0.0;
      M := 0;
      E := 0;
      Ok := X = X and then abs X <= Long_Float'Last;
      if Ok and then X /= 0.0 then
         M :=
           U64 (Long_Float'Truncation (abs Long_Float'Fraction (X) * 2.0**53));
         E := Long_Float'Exponent (X) - 53;
      end if;
   end Decompose;

   function Bits (V : U128) return Natural is
      R : Natural := 0;
      T : U128 := V;
   begin
      while T /= 0 loop
         T := T / 2;
         R := R + 1;
      end loop;
      return R;
   end Bits;

   --  Rust `to_f64`: four 32-bit chunks.
   function To_Float (V : U128) return Long_Float is
      Sum : Long_Float := 0.0;
   begin
      for Shift in reverse 0 .. 3 loop
         Sum :=
           Sum
           * 4_294_967_296.0
           + Long_Float ((V / U128 (2)**(32 * Shift)) mod 2**32);
      end loop;
      return Sum;
   end To_Float;

   --  The text builder.
   subtype Buffer is String (1 .. 256);

   procedure Put (Buf : in out Buffer; Len : in out Natural; S : String) is
   begin
      Buf (Len + 1 .. Len + S'Length) := S;
      Len := Len + S'Length;
   end Put;

   procedure Put_Number (Buf : in out Buffer; Len : in out Natural; V : U128)
   is
      Digits_Buf : String (1 .. 40);
      Start      : Natural := Digits_Buf'Last + 1;
      T          : U128 := V;
   begin
      loop
         Start := Start - 1;
         Digits_Buf (Start) :=
           Character'Val (Character'Pos ('0') + Natural (T mod 10));
         T := T / 10;
         exit when T = 0;
      end loop;
      Put (Buf, Len, Digits_Buf (Start .. Digits_Buf'Last));
   end Put_Number;

   procedure Emit
     (Buf     : Buffer;
      Len     : Natural;
      Out_Buf : in out String;
      Result  : out Text_Result) is
   begin
      if Out_Buf'Length < Len then
         Result :=
           (Ok => False, Err => Length_Error ("out", Len, Out_Buf'Length));
      else
         Out_Buf (Out_Buf'First .. Out_Buf'First + Len - 1) := Buf (1 .. Len);
         Result := (Ok => True, Len => Len);
      end if;
   end Emit;

   function Digits_Only (S : String) return Boolean
   is (for all C of S => C in '0' .. '9');

   --  Splits an optional sign off the front of T.
   procedure Split_Sign
     (T : String; Negative : out Boolean; First : out Positive) is
   begin
      Negative := T'Length > 0 and then T (T'First) = '-';
      First :=
        (if T'Length > 0 and then T (T'First) in '-' | '+'
         then T'First + 1
         else T'First);
   end Split_Sign;

   function Pow10 (Exponent : Long_Long_Integer) return U128
   is (U128 (10)**Natural (Exponent));

   --  Reads the exponent of a decimal text, clamped to 1_000_000.
   procedure Exponent_Of
     (S : String; Value : out Long_Long_Integer; Ok : out Boolean)
   is
      Negative : Boolean;
      First    : Positive;
   begin
      Value := 0;
      Split_Sign (S, Negative, First);
      Ok := First <= S'Last and then Digits_Only (S (First .. S'Last));
      if Ok then
         for C of S (First .. S'Last) loop
            Value :=
              Long_Long_Integer'Min
                (Value * 10 + Long_Long_Integer (Character'Pos (C) - 48),
                 1_000_000);
         end loop;
         if Negative then
            Value := -Value;
         end if;
      end if;
   end Exponent_Of;

   function Find (S : String; A, B : Character) return Natural is
   begin
      for I in S'Range loop
         if S (I) = A or else S (I) = B then
            return I;
         end if;
      end loop;
      return 0;
   end Find;

   function Decimal_Text_To_Fraction (Text : String) return Fraction_Result is
      Name     : constant String := "decimal_text_to_fraction";
      T        : constant String (1 .. Text'Length) := Text;
      Negative : Boolean;
      First    : Positive;
      E_At     : Natural;
      Exponent : Long_Long_Integer := 0;
      Ok       : Boolean;
      Value    : U128 := 0;
      Scale    : Long_Long_Integer;
   begin
      Split_Sign (T, Negative, First);
      E_At := Find (T (First .. T'Last), 'e', 'E');
      declare
         Last_M   : constant Natural :=
           (if E_At = 0 then T'Last else E_At - 1);
         Mantissa : constant String := T (First .. Last_M);
         Dot      : constant Natural := Find (Mantissa, '.', '.');
         Whole    : constant String :=
           (if Dot = 0
            then Mantissa
            else Mantissa (Mantissa'First .. Dot - 1));
         Fraction : constant String :=
           (if Dot = 0 then "" else Mantissa (Dot + 1 .. Mantissa'Last));
         Last_F   : Natural := Fraction'Last;
      begin
         if E_At /= 0 then
            Exponent_Of (T (E_At + 1 .. T'Last), Exponent, Ok);
            if not Ok then
               return Fail (Text_Error);
            end if;
         end if;
         if Whole'Length + Fraction'Length = 0
           or else not Digits_Only (Whole)
           or else not Digits_Only (Fraction)
         then
            return Fail (Text_Error);
         end if;
         while Last_F >= Fraction'First and then Fraction (Last_F) = '0' loop
            Last_F := Last_F - 1;
         end loop;
         declare
            Trimmed    : constant String :=
              Fraction (Fraction'First .. Last_F);
            Digits_All : constant String := Whole & Trimmed;
         begin
            for C of Digits_All loop
               if not Mul_Ok (Value, 10)
                 or else not Add_Ok (Value * 10, U128 (Character'Pos (C) - 48))
               then
                  return Fail (Overflow_Error (Name));
               end if;
               Value := Value * 10 + U128 (Character'Pos (C) - 48);
            end loop;
            if Value = 0 then
               return (Ok => True, Value => (Num => 0, Den => 1));
            end if;
            Scale := Exponent - Long_Long_Integer (Trimmed'Length);
         end;
      end;
      while Value mod 10 = 0 loop
         Value := Value / 10;
         Scale := Scale + 1;
      end loop;
      if Scale >= 0 then
         if Scale > 38 or else not Mul_Ok (Value, Pow10 (Scale)) then
            return Fail (Overflow_Error (Name));
         end if;
         return Reduce (Negative, Value * Pow10 (Scale), 1, Name);
      end if;
      if Scale < -38 then
         return Fail (Overflow_Error (Name));
      end if;
      return Reduce (Negative, Value, Pow10 (-Scale), Name);
   end Decimal_Text_To_Fraction;

   function Float_To_Fraction_Exact (X : Long_Float) return Fraction_Result is
      Name     : constant String := "float_to_fraction_exact";
      Negative : Boolean;
      M        : U64;
      E        : Integer;
      Ok       : Boolean;
      V        : Int128;
   begin
      Decompose (X, Negative, M, E, Ok);
      if not Ok then
         return Fail (Not_Finite);
      end if;
      if M = 0 then
         return (Ok => True, Value => (Num => 0, Den => 1));
      end if;
      while M mod 2 = 0 loop
         M := M / 2;
         E := E + 1;
      end loop;
      if E >= 0 then
         if Bits (U128 (M)) + E >= 128 then
            return Fail (Overflow_Error (Name));
         end if;
         Signed (Negative, U128 (M) * U128 (2)**E, V, Ok);
         if not Ok then
            return Fail (Overflow_Error (Name));
         end if;
         return (Ok => True, Value => (Num => V, Den => 1));
      end if;
      if -E > 127 then
         return Fail (Overflow_Error (Name));
      end if;
      Signed (Negative, U128 (M), V, Ok);
      if not Ok then
         return Fail (Overflow_Error (Name));
      end if;
      return (Ok => True, Value => (Num => V, Den => U128 (2)**(-E)));
   end Float_To_Fraction_Exact;

   --  The 256-bit product of A and B as (High, Low).
   procedure Mul_Wide (A, B : U128; High, Low : out U128) is
      Two_64 : constant U128 := 2**64;
      A1     : constant U128 := A / Two_64;
      A0     : constant U128 := A mod Two_64;
      B1     : constant U128 := B / Two_64;
      B0     : constant U128 := B mod Two_64;
      Mid    : constant U128 := A0 * B1 + (A0 * B0) / Two_64;
      Mid2   : constant U128 := A1 * B0 + Mid mod Two_64;
   begin
      High := A1 * B1 + Mid / Two_64 + Mid2 / Two_64;
      Low := A * B;
   end Mul_Wide;

   procedure Best_Magnitude
     (N, D : U128; Max : U64; P, Q : out U128; Ok : out Boolean)
   is
      Limit     : constant U128 := U128 (Max);
      P0        : U128 := 0;
      Q0        : U128 := 1;
      P1        : U128 := 1;
      Q1        : U128 := 0;
      Nn        : U128 := N;
      Dd        : U128 := D;
      A, P2, Q2 : U128;
      K         : U128;
      LH, LL    : U128;
      RH, RL    : U128;
      Use_Conv  : Boolean;

      function Candidate_Ok return Boolean
      is (Mul_Ok (K, P1) and then Add_Ok (K * P1, P0));
   begin
      P := 0;
      Q := 1;
      Ok := True;
      loop
         exit when Dd = 0;
         A := Nn / Dd;
         exit when not Mul_Ok (A, Q1) or else not Add_Ok (A * Q1, Q0);
         Q2 := A * Q1 + Q0;
         exit when Q2 > Limit;
         if not Mul_Ok (A, P1) or else not Add_Ok (A * P1, P0) then
            Ok := False;
            return;
         end if;
         P2 := A * P1 + P0;
         P0 := P1;
         Q0 := Q1;
         P1 := P2;
         Q1 := Q2;
         Q2 := Nn - A * Dd;
         Nn := Dd;
         Dd := Q2;
      end loop;
      K := (Limit - Q0) / Q1;
      --  The tail is Nn/Dd. The convergent is nearer when
      --  Dd (Q0 + 2 K Q1) < Q1 Nn.
      Mul_Wide (Dd, Q0 + 2 * K * Q1, LH, LL);
      Mul_Wide (Q1, Nn, RH, RL);
      Use_Conv := LH < RH or else (LH = RH and then LL < RL);
      if not Use_Conv and then not Candidate_Ok then
         Ok := False;
         return;
      end if;
      if LH = RH and then LL = RL then
         Use_Conv := Q1 <= Q0 + K * Q1;
      end if;
      if Use_Conv then
         P := P1;
         Q := Q1;
      else
         P := K * P1 + P0;
         Q := Q0 + K * Q1;
      end if;
   end Best_Magnitude;

   function Best_Fraction_Exact
     (Num : Int128; Den : U128; Max_Denominator : U64) return Fraction_Result
   is
      Name : constant String := "best_fraction_exact";
      R    : Fraction_Result;
      P, Q : U128;
      Ok   : Boolean;
   begin
      if Max_Denominator < 1 then
         return
           Fail
             (Invalid_Input_Error ("max_denominator", "must be at least 1"));
      end if;
      R := Reduce (False, Magnitude (Num), Den, Name);
      if not R.Ok then
         return R;
      end if;
      if R.Value.Den <= U128 (Max_Denominator) then
         return Reduce (Num < 0, U128 (R.Value.Num), R.Value.Den, Name);
      end if;
      Best_Magnitude
        (U128 (R.Value.Num), R.Value.Den, Max_Denominator, P, Q, Ok);
      if not Ok then
         return Fail (Overflow_Error (Name));
      end if;
      return Reduce (Num < 0, P, Q, Name);
   end Best_Fraction_Exact;

   function Best_Fraction
     (X : Long_Float; Max_Denominator : U64) return Fraction_Result
   is
      F : constant Fraction_Result := Float_To_Fraction_Exact (X);
   begin
      if not F.Ok then
         return F;
      end if;
      return Best_Fraction_Exact (F.Value.Num, F.Value.Den, Max_Denominator);
   end Best_Fraction;

   function Best_Fraction_Text
     (Text : String; Max_Denominator : U64) return Fraction_Result
   is
      F : constant Fraction_Result := Decimal_Text_To_Fraction (Text);
   begin
      if not F.Ok then
         return F;
      end if;
      return Best_Fraction_Exact (F.Value.Num, F.Value.Den, Max_Denominator);
   end Best_Fraction_Text;

   procedure Nearest_Scaled
     (X           : Long_Float;
      Denominator : U64;
      Negative    : out Boolean;
      Units       : out U128;
      Err         : out Error;
      Ok          : out Boolean)
   is
      M       : U64;
      E       : Integer;
      Product : U128;
      Down    : Natural;
      Quot    : U128;
      Rest    : U128;
      Half    : U128;
   begin
      Negative := False;
      Units := 0;
      Err := Write_Error;
      Ok := False;
      if Denominator < 1 then
         Err := Invalid_Input_Error ("denominator", "must be at least 1");
         return;
      end if;
      Decompose (X, Negative, M, E, Ok);
      if not Ok then
         Err := Not_Finite;
         return;
      end if;
      Product := U128 (M) * U128 (Denominator);
      if E >= 0 then
         if Bits (Product) + E >= 128 then
            Err := Overflow_Error ("nearest_fraction_of");
            Ok := False;
            return;
         end if;
         Units := Product * U128 (2)**E;
         return;
      end if;
      Down := -E;
      if Down >= 128 then
         return;
      end if;
      Quot := Product / U128 (2)**Down;
      Rest := Product mod U128 (2)**Down;
      Half := U128 (2)**(Down - 1);
      Units := Quot;
      if Rest > Half or else (Rest = Half and then Quot mod 2 = 1) then
         Units := Quot + 1;
      end if;
   end Nearest_Scaled;

   --  The double nearest to Num / Den * 2**Scale, with one rounding.
   --  Needs Num > 0 and Den >= 1. Long division gives 64 significant bits
   --  and a sticky bit. The result is rounded to 53 bits, or to the
   --  subnormal grid when the value is below 2**(-1022).
   --  A tie goes to the even significand.
   function Quotient_To_Float
     (Num, Den : U128; Scale : Integer) return Long_Float
   is
      Q      : constant U128 := Num / Den;
      R      : U128 := Num mod Den;
      M      : U128;
      E      : Integer := Scale;
      Sticky : Boolean := False;
      Extra  : Natural;
      Bit    : U128;
      Top    : Integer;
      Keep   : Integer;
      Drop   : Integer;
      Kept   : U128;
      Low    : U128;
      Half   : U128;
      Up     : Boolean;
      Sig    : U128;
   begin
      if Q >= U128 (2)**64 then
         Extra := Bits (Q) - 64;
         Sticky := Q mod U128 (2)**Extra /= 0;
         M := Q / U128 (2)**Extra;
         E := E + Extra;
      else
         M := Q;
         while M < U128 (2)**63 loop
            R := R * 2;
            Bit := 0;
            if R >= Den then
               R := R - Den;
               Bit := 1;
            end if;
            M := M * 2 + Bit;
            E := E - 1;
         end loop;
      end if;
      Sticky := Sticky or else R /= 0;
      Top := 63 + E;
      if Top >= -1022 then
         Keep := 53;
      else
         Keep := Top + 1075;
      end if;
      Drop := 64 - Keep;
      if Drop > 64 then
         return 0.0;
      end if;
      Kept := M / U128 (2)**Drop;
      Low := M mod U128 (2)**Drop;
      Half := U128 (2)**(Drop - 1);
      Up :=
        Low > Half
        or else (Low = Half and then (Sticky or else Kept mod 2 = 1));
      Sig := Kept + (if Up then 1 else 0);
      return Long_Float'Scaling (To_Float (Sig), E + Drop);
   end Quotient_To_Float;

   function Nearest_Fraction_Of
     (X : Long_Float; Denominator : U64) return Mixed_Result
   is
      Name     : constant String := "nearest_fraction_of";
      Negative : Boolean;
      Units    : U128;
      Err      : Error;
      Ok       : Boolean;
      D        : constant U128 := U128 (Denominator);
      R        : Fraction_Result;
      Whole    : Int128;
   begin
      Nearest_Scaled (X, Denominator, Negative, Units, Err, Ok);
      if not Ok then
         return (Ok => False, Err => Err);
      end if;
      R := Reduce (False, Units mod D, D, Name);
      Signed (Negative, Units / D, Whole, Ok);
      if not Ok then
         return (Ok => False, Err => Overflow_Error (Name));
      end if;
      return
        (Ok    => True,
         Value =>
           (Whole => Whole,
            Num   => (if Negative then -R.Value.Num else R.Value.Num),
            Den   => R.Value.Den));
   end Nearest_Fraction_Of;

   function Nearest_Fraction_Error
     (X : Long_Float; Denominator : U64) return Float_Result
   is
      Negative  : Boolean;
      Units     : U128;
      Err       : Error;
      Ok        : Boolean;
      M         : U64;
      E         : Integer;
      Dec_Ok    : Boolean;
      D         : constant U128 := U128 (Denominator);
      Product   : U128;
      K         : Natural;
      Quot      : U128;
      Rest      : U128;
      Half      : U128;
      Up        : Boolean;
      Distance  : U128;
      Magnitude : Long_Float;
   begin
      --  The same checks and overflow errors as Nearest_Fraction_Of.
      Nearest_Scaled (X, Denominator, Negative, Units, Err, Ok);
      if not Ok then
         return (Ok => False, Err => Err);
      end if;
      Decompose (X, Negative, M, E, Dec_Ok);
      if M = 0 or else E >= 0 then
         --  X is 0, or X is a whole number of units: the error is exactly 0.
         return (Ok => True, Value => 0.0);
      end if;
      K := Natural (-E);
      if K >= 128 then
         --  Every unit is larger than X, so the nearest multiple is 0.
         return (Ok => True, Value => X);
      end if;
      --  X = Product / 2**K / D, exactly. Product < 2**117.
      Product := U128 (M) * D;
      Quot := Product / U128 (2)**K;
      Rest := Product mod U128 (2)**K;
      Half := U128 (2)**(K - 1);
      Up := Rest > Half or else (Rest = Half and then Quot mod 2 = 1);
      --  X - n/D in units of 1/(2**K * D): Rest if rounded down,
      --  2**K - Rest if rounded up.
      Distance := (if Up then U128 (2)**K - Rest else Rest);
      if Distance = 0 then
         return (Ok => True, Value => 0.0);
      end if;
      Magnitude := Quotient_To_Float (Distance, D, -K);
      return
        (Ok    => True,
         Value => (if Negative = Up then Magnitude else -Magnitude));
   end Nearest_Fraction_Error;

   procedure Put_Fraction
     (Buf : in out Buffer; Len : in out Natural; N, D : U128) is
   begin
      Put_Number (Buf, Len, N);
      Put (Buf, Len, "/");
      Put_Number (Buf, Len, D);
   end Put_Fraction;

   procedure Write_Mixed
     (Num     : Int128;
      Den     : U128;
      Out_Buf : in out String;
      Result  : out Text_Result)
   is
      R   : constant Fraction_Result :=
        Reduce (False, Magnitude (Num), Den, "write_mixed");
      Buf : Buffer;
      Len : Natural := 0;
   begin
      if not R.Ok then
         Result := (Ok => False, Err => R.Err);
         return;
      end if;
      declare
         N : constant U128 := U128 (R.Value.Num);
         D : constant U128 := R.Value.Den;
      begin
         if Num < 0 then
            Put (Buf, Len, "-");
         end if;
         if N mod D = 0 or else N >= D then
            Put_Number (Buf, Len, N / D);
         end if;
         if N mod D /= 0 then
            if N >= D then
               Put (Buf, Len, " ");
            end if;
            Put_Fraction (Buf, Len, N mod D, D);
         end if;
      end;
      Emit (Buf, Len, Out_Buf, Result);
   end Write_Mixed;

   procedure Write_Fraction
     (Num     : Int128;
      Den     : U128;
      Out_Buf : in out String;
      Result  : out Text_Result)
   is
      R   : constant Fraction_Result :=
        Reduce (False, Magnitude (Num), Den, "write_fraction");
      Buf : Buffer;
      Len : Natural := 0;
   begin
      if not R.Ok then
         Result := (Ok => False, Err => R.Err);
         return;
      end if;
      if Num < 0 then
         Put (Buf, Len, "-");
      end if;
      Put_Fraction (Buf, Len, U128 (R.Value.Num), R.Value.Den);
      Emit (Buf, Len, Out_Buf, Result);
   end Write_Fraction;

   --  Reads a number of at most 128 bits from digits.
   procedure Number_Of
     (S : String; Value : out U128; Err : out Error; Ok : out Boolean) is
   begin
      Value := 0;
      Err := Text_Error;
      Ok := S'Length > 0 and then Digits_Only (S);
      if not Ok then
         return;
      end if;
      for C of S loop
         if not Mul_Ok (Value, 10)
           or else not Add_Ok (Value * 10, U128 (Character'Pos (C) - 48))
         then
            Err := Overflow_Error ("parse_fraction");
            Ok := False;
            return;
         end if;
         Value := Value * 10 + U128 (Character'Pos (C) - 48);
      end loop;
   end Number_Of;

   --  The 18 vulgar fractions, as UTF-8 text.
   procedure Vulgar (S : String; N, D : out U128; Found : out Boolean) is
      Table : constant array (0 .. 14) of U128 :=
        [1, 1, 1, 1, 2, 1, 2, 3, 4, 1, 5, 1, 3, 5, 7];
      Below : constant array (0 .. 14) of U128 :=
        [7, 9, 10, 3, 3, 5, 5, 5, 5, 6, 6, 8, 8, 8, 8];
      B1    : Natural;
   begin
      N := 0;
      D := 1;
      Found := False;
      if S'Length = 2
        and then Character'Pos (S (S'First)) = 16#C2#
        and then Character'Pos (S (S'Last)) in 16#BC# .. 16#BE#
      then
         Found := True;
         case Character'Pos (S (S'Last)) is
            when 16#BC# =>
               N := 1;
               D := 4;

            when 16#BD# =>
               N := 1;
               D := 2;

            when others =>
               N := 3;
               D := 4;
         end case;
      elsif S'Length = 3
        and then Character'Pos (S (S'First)) = 16#E2#
        and then Character'Pos (S (S'First + 1)) = 16#85#
        and then Character'Pos (S (S'Last)) in 16#90# .. 16#9E#
      then
         B1 := Character'Pos (S (S'Last)) - 16#90#;
         N := Table (B1);
         D := Below (B1);
         Found := True;
      end if;
   end Vulgar;

   procedure Fraction_Part
     (S : String; N, D : out U128; Err : out Error; Ok : out Boolean)
   is
      Slash : Natural := 0;
      Found : Boolean;
   begin
      N := 0;
      D := 1;
      Err := Text_Error;
      Vulgar (S, N, D, Found);
      if Found then
         Ok := True;
         return;
      end if;
      for I in S'Range loop
         if S (I) = '/' then
            Slash := I;
            exit;
         end if;
      end loop;
      Ok := False;
      if Slash = 0 then
         return;
      end if;
      Number_Of (S (Slash + 1 .. S'Last), D, Err, Ok);
      if not Ok then
         return;
      end if;
      if D = 0 then
         Err := Den_Zero;
         Ok := False;
         return;
      end if;
      Number_Of (S (S'First .. Slash - 1), N, Err, Ok);
   end Fraction_Part;

   function Parse_Fraction (Text : String) return Fraction_Result is
      Name     : constant String := "parse_fraction";
      T        : constant String (1 .. Text'Length) := Text;
      Negative : Boolean;
      First    : Positive;
      Split    : Positive;
      Whole    : U128 := 0;
      N        : U128 := 0;
      D        : U128 := 1;
      Err      : Error;
      Ok       : Boolean;
   begin
      Split_Sign (T, Negative, First);
      Split := First;
      while Split <= T'Last and then T (Split) in '0' .. '9' loop
         Split := Split + 1;
      end loop;
      declare
         Whole_S : constant String := T (First .. Split - 1);
         Rest    : constant String := T (Split .. T'Last);
      begin
         if Rest'Length = 0 then
            Number_Of (Whole_S, Whole, Err, Ok);
         elsif Whole_S'Length = 0 then
            Fraction_Part (Rest, N, D, Err, Ok);
         elsif Rest (Rest'First) = '/' then
            Fraction_Part (T (First .. T'Last), N, D, Err, Ok);
         else
            Number_Of (Whole_S, Whole, Err, Ok);
            if Ok then
               Fraction_Part
                 ((if Rest (Rest'First) = ' '
                   then Rest (Rest'First + 1 .. Rest'Last)
                   else Rest),
                  N,
                  D,
                  Err,
                  Ok);
            end if;
         end if;
      end;
      if not Ok then
         return Fail (Err);
      end if;
      if not Mul_Ok (Whole, D) or else not Add_Ok (Whole * D, N) then
         return Fail (Overflow_Error (Name));
      end if;
      return Reduce (Negative, Whole * D + N, D, Name);
   end Parse_Fraction;

   procedure Factors (Den : U128; Twos, Fives : out Natural; Ok : out Boolean)
   is
      D : U128 := Den;
   begin
      Twos := 0;
      Fives := 0;
      Ok := Den /= 0;
      if not Ok then
         return;
      end if;
      while D mod 2 = 0 loop
         D := D / 2;
         Twos := Twos + 1;
      end loop;
      while D mod 5 = 0 loop
         D := D / 5;
         Fives := Fives + 1;
      end loop;
      Ok := D = 1;
   end Factors;

   function Is_Terminating_Decimal (Den : U128) return Boolean is
      Twos, Fives : Natural;
      Ok          : Boolean;
   begin
      Factors (Den, Twos, Fives, Ok);
      return Ok;
   end Is_Terminating_Decimal;

   function Decimal_Digits_Needed (Den : U128) return Count_Result is
      Twos, Fives : Natural;
      Ok          : Boolean;
   begin
      if Den = 0 then
         return (Ok => False, Err => Den_Zero);
      end if;
      Factors (Den, Twos, Fives, Ok);
      if not Ok then
         return
           (Ok  => False,
            Err =>
              Invalid_Input_Error
                ("den", "must have only the prime factors 2 and 5"));
      end if;
      return (Ok => True, Value => Natural'Max (Twos, Fives));
   end Decimal_Digits_Needed;

   type Place_Array is array (1 .. 100) of Natural;

   function Rounds_Up
     (Mode : Rounding; Twice : U128; Den : U128; Last_Odd : Boolean)
      return Boolean is
   begin
      case Mode is
         when Toward_Zero =>
            return False;

         when Half_Up     =>
            return Twice >= Den;

         when Half_Even   =>
            return Twice > Den or else (Twice = Den and then Last_Odd);
      end case;
   end Rounds_Up;

   procedure Add_One_Place
     (Places : in out Place_Array; Decimals : Natural; Carry : out Boolean) is
   begin
      Carry := True;
      for I in reverse 1 .. Decimals loop
         if Places (I) = 9 then
            Places (I) := 0;
         else
            Places (I) := Places (I) + 1;
            Carry := False;
            exit;
         end if;
      end loop;
   end Add_One_Place;

   procedure Fraction_To_Decimal_Text
     (Num      : Int128;
      Den      : U128;
      Decimals : Natural;
      Mode     : Rounding;
      Out_Buf  : in out String;
      Result   : out Decimal_Result)
   is
      Name     : constant String := "fraction_to_decimal_text";
      Places   : Place_Array := [others => 0];
      Whole    : U128;
      Rest     : U128;
      Twice    : U128;
      Exact    : Boolean;
      Last_Odd : Boolean;
      Up       : Boolean;
      Carry    : Boolean;
      Buf      : Buffer;
      Len      : Natural := 0;
      Plain    : Text_Result;
      Nonzero  : Boolean;
   begin
      if Den = 0 then
         Result := (Ok => False, Err => Den_Zero);
         return;
      end if;
      if Decimals > 100 then
         Result :=
           (Ok  => False,
            Err => Invalid_Input_Error ("digits", "must be at most 100"));
         return;
      end if;
      Whole := Magnitude (Num) / Den;
      Rest := Magnitude (Num) mod Den;
      for I in 1 .. Decimals loop
         if not Mul_Ok (Rest, 10) then
            Result := (Ok => False, Err => Overflow_Error (Name));
            return;
         end if;
         Rest := Rest * 10;
         Places (I) := Natural (Rest / Den);
         Rest := Rest mod Den;
      end loop;
      Exact := Rest = 0;
      if not Mul_Ok (Rest, 2) then
         Result := (Ok => False, Err => Overflow_Error (Name));
         return;
      end if;
      Twice := Rest * 2;
      Last_Odd :=
        (if Decimals = 0
         then Whole mod 2 = 1
         else Places (Decimals) mod 2 = 1);
      Up := Rounds_Up (Mode, Twice, Den, Last_Odd);
      Carry := False;
      if Up then
         Add_One_Place (Places, Decimals, Carry);
      end if;
      if Carry then
         if Whole = U128'Last then
            Result := (Ok => False, Err => Overflow_Error (Name));
            return;
         end if;
         Whole := Whole + 1;
      end if;
      Nonzero := Whole /= 0;
      for I in 1 .. Decimals loop
         Nonzero := Nonzero or else Places (I) /= 0;
      end loop;
      if Num < 0 and then Nonzero then
         Put (Buf, Len, "-");
      end if;
      Put_Number (Buf, Len, Whole);
      if Decimals > 0 then
         Put (Buf, Len, ".");
         for I in 1 .. Decimals loop
            Put (Buf, Len, [1 => Character'Val (48 + Places (I))]);
         end loop;
      end if;
      Emit (Buf, Len, Out_Buf, Plain);
      if Plain.Ok then
         Result := (Ok => True, Len => Plain.Len, Exact => Exact);
      else
         Result := (Ok => False, Err => Plain.Err);
      end if;
   end Fraction_To_Decimal_Text;

   procedure Write_Feet_Inches
     (Total_Inches : Long_Float;
      Denominator  : U64;
      Out_Buf      : in out String;
      Result       : out Text_Result)
   is
      M     : constant Mixed_Result :=
        Nearest_Fraction_Of (Total_Inches, Denominator);
      Buf   : Buffer;
      Len   : Natural := 0;
      Whole : U128;
   begin
      if not M.Ok then
         Result := (Ok => False, Err => M.Err);
         return;
      end if;
      Whole := Magnitude (M.Value.Whole);
      if Total_Inches < 0.0 and then (Whole /= 0 or else M.Value.Num /= 0) then
         Put (Buf, Len, "-");
      end if;
      if Whole >= 12 then
         Put_Number (Buf, Len, Whole / 12);
         Put (Buf, Len, "' ");
      end if;
      Put_Number (Buf, Len, Whole mod 12);
      if M.Value.Num /= 0 then
         Put (Buf, Len, " ");
         Put_Fraction (Buf, Len, Magnitude (M.Value.Num), M.Value.Den);
      end if;
      Put (Buf, Len, """");
      Emit (Buf, Len, Out_Buf, Result);
   end Write_Feet_Inches;

end Ricemath_Numconv.Fraction;
