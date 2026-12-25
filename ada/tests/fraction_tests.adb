with AUnit.Assertions;          use AUnit.Assertions;
with Ada.Strings.Unbounded;     use Ada.Strings.Unbounded;
with Fixture_Reader;            use Fixture_Reader;
with Ricemath_Numconv;          use Ricemath_Numconv;
with Ricemath_Numconv.Fraction; use Ricemath_Numconv.Fraction;

package body Fraction_Tests is

   --  The tests run from the repository root.
   Path : constant String := "tests/fixtures/fraction.tsv";

   function Img (V : Int128) return String is
      S : constant String := Int128'Image (V);
   begin
      return (if S (S'First) = ' ' then S (S'First + 1 .. S'Last) else S);
   end Img;

   function Img (V : U128) return String is
      S : constant String := U128'Image (V);
   begin
      return S (S'First + 1 .. S'Last);
   end Img;

   function Show (R : Fraction_Result) return String
   is (if R.Ok then Img (R.Value.Num) & "/" & Img (R.Value.Den) else "error");

   type Text_List is array (Positive range <>) of access constant String;

   Bad_1 : aliased constant String := "";
   Bad_2 : aliased constant String := ".";
   Bad_3 : aliased constant String := "e5";
   Bad_4 : aliased constant String := "1e";
   Bad_5 : aliased constant String := "1.2.3";
   Bad_6 : aliased constant String := "abc";
   Bad_7 : aliased constant String := "--1";
   Bad_8 : aliased constant String := "1e+";
   Bad_9 : aliased constant String := " 1";

   Bad_Texts : constant Text_List :=
     [Bad_1'Access,
      Bad_2'Access,
      Bad_3'Access,
      Bad_4'Access,
      Bad_5'Access,
      Bad_6'Access,
      Bad_7'Access,
      Bad_8'Access,
      Bad_9'Access];

   Not_A_Number : constant Long_Float :=
     Long_Float'Value ("0.0") / Long_Float'Value ("0.0");

   function Limit (S : String) return U64
   is (U64'Value (S));

   function Contains (Alternatives, Item : String) return Boolean is
      First : Positive := Alternatives'First;
   begin
      for I in Alternatives'Range loop
         if Alternatives (I) = '|' then
            if Alternatives (First .. I - 1) = Item then
               return True;
            end if;
            First := I + 1;
         end if;
      end loop;
      return Alternatives (First .. Alternatives'Last) = Item;
   end Contains;

   function Close (Got, Want, X : Long_Float) return Boolean
   is (abs (Got - Want) <= 1.0e-15 * abs X + 1.0e-300);

   --  Replays every row of tests/fixtures/fraction.tsv.
   procedure Replay_Rows (T : in out Fixture) is
      pragma Unreferenced (T);
      Tab  : constant Table := Read (Path);
      C_Fn : constant Natural := Col (Tab, "function");
      C_Ar : constant Natural := Col (Tab, "args");
      C_Er : constant Natural := Col (Tab, "error");
      C_Va : constant Natural := Col (Tab, "value");
      C_Sc : constant Natural := Col (Tab, "scale");
      Seen : Natural := 0;
   begin
      for R in 1 .. Natural (Tab.Rows.Length) loop
         declare
            Fn   : constant String := Field (Tab, R, C_Fn);
            Args : constant String_Vectors.Vector :=
              Split (Field (Tab, R, C_Ar), ';');
            Want : constant String := Field (Tab, R, C_Va);
            Err  : constant String := Field (Tab, R, C_Er);
            Buf  : String (1 .. 200) := [others => '#'];
            Txt  : Text_Result;
            Dec  : Decimal_Result;
            A1   : constant String := To_String (Args (1));
            function A (I : Positive) return String
            is (To_String (Args (I)));
         begin
            Seen := Seen + 1;
            if Fn = "decimal_text_to_fraction" then
               Assert (Show (Decimal_Text_To_Fraction (A1)) = Want, Fn & A1);
            elsif Fn = "float_to_fraction_exact" then
               Assert
                 (Show (Float_To_Fraction_Exact (Long_Float'Value (A1)))
                  = Want,
                  Fn & A1);
            elsif Fn = "best_fraction" then
               declare
                  X   : constant Long_Float := Long_Float'Value (A1);
                  Got : constant Fraction_Result :=
                    Best_Fraction (X, Limit (A (2)));
               begin
                  Assert (Got.Ok, Fn & A1);
                  Assert (Contains (Want, Show (Got)), Fn & A1 & " " & A (2));
               end;
            elsif Fn = "best_fraction_text" then
               Assert
                 (Show (Best_Fraction_Text (A1, Limit (A (2)))) = Want,
                  Fn & A1);
            elsif Fn = "nearest_fraction_of" then
               declare
                  M : constant Mixed_Result :=
                    Nearest_Fraction_Of (Long_Float'Value (A1), Limit (A (2)));
               begin
                  Assert (M.Ok, Fn & A1);
                  Assert
                    (Img (M.Value.Whole)
                     & ","
                     & Img (M.Value.Num)
                     & ","
                     & Img (M.Value.Den)
                     = Want,
                     Fn & A1 & " " & A (2));
               end;
            elsif Fn = "nearest_fraction_error" then
               declare
                  X   : constant Long_Float := Long_Float'Value (A1);
                  Got : constant Float_Result :=
                    Nearest_Fraction_Error (X, Limit (A (2)));
               begin
                  Assert (Got.Ok, Fn & A1);
                  Assert
                    (Close (Got.Value, Long_Float'Value (Want), X), Fn & A1);
               end;
            elsif Fn = "write_feet_inches" then
               Write_Feet_Inches
                 (Long_Float'Value (A1), Limit (A (2)), Buf, Txt);
               Assert (Txt.Ok and then Buf (1 .. Txt.Len) = Want, Fn & A1);
            elsif Fn = "fraction_to_decimal_text" then
               Fraction_To_Decimal_Text
                 (Int128'Value (A1),
                  U128'Value (A (2)),
                  Natural'Value (A (3)),
                  (if A (4) = "half-even"
                   then Half_Even
                   elsif A (4) = "half-up"
                   then Half_Up
                   else Toward_Zero),
                  Buf,
                  Dec);
               Assert
                 (Dec.Ok
                  and then Buf (1 .. Dec.Len) = Want
                  and then Dec.Exact = (Field (Tab, R, C_Sc) = "exact"),
                  Fn & A1 & " " & A (2) & " " & A (3));
            elsif Fn = "write_mixed" then
               Write_Mixed (Int128'Value (A1), U128'Value (A (2)), Buf, Txt);
               Assert (Txt.Ok and then Buf (1 .. Txt.Len) = Want, Fn & A1);
            elsif Fn = "parse_fraction" then
               if Err = "" then
                  Assert (Show (Parse_Fraction (A1)) = Want, Fn & A1);
               else
                  Assert (not Parse_Fraction (A1).Ok, Fn & A1);
               end if;
            elsif Fn = "is_terminating_decimal" then
               Assert
                 (Is_Terminating_Decimal (U128'Value (A1)) = (Want = "true"),
                  Fn & A1);
            elsif Fn = "decimal_digits_needed" then
               declare
                  Got : constant Count_Result :=
                    Decimal_Digits_Needed (U128'Value (A1));
               begin
                  Assert
                    (Got.Ok and then Natural'Image (Got.Value) = " " & Want,
                     Fn & A1);
               end;
            else
               Seen := Seen - 1;
            end if;
         end;
      end loop;
      Assert (Seen > 1000, "fixture rows replayed");
   end Replay_Rows;

   procedure Invalid_Inputs (T : in out Fixture) is
      pragma Unreferenced (T);
      Buf : String (1 .. 3) := "xyz";
      Big : String (1 .. 200);
      Txt : Text_Result;
      Dec : Decimal_Result;
   begin
      Assert (not Best_Fraction (0.5, 0).Ok, "max_denominator 0");
      Assert (not Best_Fraction_Exact (1, 0, 5).Ok, "den 0");
      Assert (not Best_Fraction (Not_A_Number, 5).Ok, "NaN");
      Assert (not Nearest_Fraction_Of (1.0, 0).Ok, "denominator 0");
      Assert
        (Float_To_Fraction_Exact (1.0e300)
         = (Ok => False, Err => Overflow_Error ("float_to_fraction_exact")),
         "overflow big");
      Assert
        (Float_To_Fraction_Exact (1.0e-300).Err.Kind = Overflow,
         "overflow tiny");
      Assert (Decimal_Text_To_Fraction ("1e40").Err.Kind = Overflow, "1e40");
      for Bad of Bad_Texts loop
         Assert (not Decimal_Text_To_Fraction (Bad.all).Ok, "bad " & Bad.all);
      end loop;
      Write_Mixed (1, 0, Big, Txt);
      Assert (not Txt.Ok, "write_mixed den 0");
      Write_Mixed (37, 16, Buf, Txt);
      Assert
        (not Txt.Ok and then Txt.Err.Kind = Length and then Buf = "xyz",
         "short buffer leaves out unchanged");
      Fraction_To_Decimal_Text (1, 3, 101, Half_Up, Big, Dec);
      Assert (not Dec.Ok, "101 digits");
      Fraction_To_Decimal_Text (1, 3, 100, Half_Up, Big, Dec);
      Assert (Dec.Ok, "100 digits");
      Assert (not Decimal_Digits_Needed (3).Ok, "3");
      Assert (not Is_Terminating_Decimal (0), "0");
   end Invalid_Inputs;

   procedure Examples (T : in out Fixture) is
      pragma Unreferenced (T);
      Buf  : String (1 .. 64);
      Txt  : Text_Result;
      Half : constant String :=
        "2" & Character'Val (16#C2#) & Character'Val (16#BD#);
   begin
      Assert (Show (Best_Fraction (3.141592653589793, 10)) = "22/7", "pi");
      Assert (Show (Best_Fraction (0.5, 1)) = "0/1", "tie");
      Assert (Show (Best_Fraction (-2.5, 1)) = "-2/1", "tie negative");
      Assert (Show (Parse_Fraction (Half)) = "5/2", "vulgar");
      Assert
        (Show (Float_To_Fraction_Exact (0.1))
         = "3602879701896397/36028797018963968",
         "0.1");
      Write_Feet_Inches (23.99, 16, Buf, Txt);
      Assert (Txt.Ok and then Buf (1 .. Txt.Len) = "2' 0""", "feet carry");
      Write_Mixed (37, 16, Buf, Txt);
      Assert (Txt.Ok and then Buf (1 .. Txt.Len) = "2 5/16", "mixed");
   end Examples;

end Fraction_Tests;
