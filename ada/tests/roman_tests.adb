with AUnit.Assertions;       use AUnit.Assertions;
with Ada.Strings.Fixed;
with Fixture_Reader;         use Fixture_Reader;
with Ricemath_Numconv;       use Ricemath_Numconv;
with Ricemath_Numconv.Roman; use Ricemath_Numconv.Roman;

package body Roman_Tests is

   --  The tests run from the repository root.
   Values : constant String := "tests/fixtures/values.tsv";

   Many_M : constant String := Ada.Strings.Fixed."*" (70_000, 'M');

   type U16_List is array (Positive range <>) of U16;

   Bad_Values : constant U16_List := [0, 4000, U16'Last];

   function Written (V : U16) return String is
      Buf : String (1 .. 32) := [others => '#'];
      R   : Text_Result;
   begin
      Write_Roman (V, Buf, R);
      Assert (R.Ok, "write ok");
      return Buf (1 .. R.Len);
   end Written;

   --  Replays both directions of every `roman` row and every error row.
   procedure Replay_Rows (T : in out Fixture) is
      pragma Unreferenced (T);
      Tab  : constant Table := Read (Values);
      C_Fn : constant Natural := Col (Tab, "function");
      C_Ar : constant Natural := Col (Tab, "args");
      C_Va : constant Natural := Col (Tab, "value");
      C_Er : constant Natural := Col (Tab, "error");
      Rows : Natural := 0;
      Errs : Natural := 0;
   begin
      for R in 1 .. Natural (Tab.Rows.Length) loop
         if Field (Tab, R, C_Fn) = "roman" then
            declare
               N   : constant U16 := U16'Value (Field (Tab, R, C_Ar));
               Got : constant Int_Result := Parse_Roman (Field (Tab, R, C_Va));
            begin
               Rows := Rows + 1;
               Assert
                 (Written (N) = Field (Tab, R, C_Va),
                  "write " & Field (Tab, R, C_Ar));
               Assert
                 (Got = (Ok => True, Value => Int128 (N)),
                  "parse " & Field (Tab, R, C_Va));
            end;
         elsif Field (Tab, R, C_Fn) = "parse_roman" then
            declare
               Got : constant Int_Result := Parse_Roman (Field (Tab, R, C_Ar));
            begin
               Errs := Errs + 1;
               Assert (Field (Tab, R, C_Er) = "invalid", "error kind");
               Assert
                 (not Got.Ok
                  and then Got.Err.Kind = Invalid_Input
                  and then Image (Got.Err.Name) = "text",
                  "error row " & Field (Tab, R, C_Ar));
            end;
         end if;
      end loop;
      Assert (Rows = 3999, "roman rows");
      Assert (Errs = 10, "parse_roman rows");
   end Replay_Rows;

   procedure Input_Rules (T : in out Fixture) is
      pragma Unreferenced (T);
      Buf : String (1 .. 32);
      R   : Text_Result;
   begin
      for V of Bad_Values loop
         Write_Roman (V, Buf, R);
         Assert
           (not R.Ok
            and then R.Err.Kind = Invalid_Input
            and then Image (R.Err.Name) = "value",
            "value out of range");
      end loop;
      Assert (Written (1994) = "MCMXCIV", "1994");
      Assert (Written (3999) = "MMMCMXCIX", "3999");
      Assert (not Parse_Roman (" I").Ok, "leading space");
      Assert (not Parse_Roman ("I ").Ok, "trailing space");
      Assert (not Parse_Roman ("").Ok, "empty");
      Assert (not Parse_Roman (Many_M).Ok, "70000 M");
      Assert (not Parse_Roman ("MMMM").Ok, "MMMM");
      Assert (not Parse_Roman ("IIII").Ok, "IIII");
      Assert (not Parse_Roman ("IC").Ok, "IC");
      Assert (not Parse_Roman ("mcmxciv").Ok, "lower case");
      Assert (Parse_Roman ("MCMXCIV") = (Ok => True, Value => 1994), "parse");
   end Input_Rules;

   procedure Writer_Errors (T : in out Fixture) is
      pragma Unreferenced (T);
      Short : String (1 .. 3) := "abc";
      Exact : String (1 .. 4) := "abcd";
      R     : Text_Result;
   begin
      Write_Roman (1994, Short, R);
      Assert (R = (Ok => False, Err => Write_Error), "short buffer is Write");
      Assert (Short = "abc", "buffer unchanged");
      Write_Roman (8, Exact, R);
      Assert (R = (Ok => True, Len => 4) and then Exact = "VIII", "exact");
   end Writer_Errors;

end Roman_Tests;
