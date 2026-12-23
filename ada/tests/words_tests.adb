with AUnit.Assertions; use AUnit.Assertions;
with Ada.Strings.Fixed;
with Fixture_Reader; use Fixture_Reader;
with Ricemath_Numconv; use Ricemath_Numconv;
with Ricemath_Numconv.Words; use Ricemath_Numconv.Words;

package body Words_Tests is

   --  The tests run from the repository root.
   Values : constant String := "tests/fixtures/values.tsv";

   type Kind is (Cardinal, Ordinal, Number);

   function Write (K : Kind; Arg : String; Buf : in out String)
     return Text_Result
   is
      R : Text_Result;
   begin
      case K is
         when Cardinal => Write_Cardinal (Int128'Value (Arg), Buf, R);
         when Ordinal => Write_Ordinal (U128'Value (Arg), Buf, R);
         when Number => Write_Ordinal_Number (U128'Value (Arg), Buf, R);
      end case;
      return R;
   end Write;

   procedure Replay_Rows (T : in out Fixture) is
      pragma Unreferenced (T);
      Tab  : constant Table := Read (Values);
      C_Fn : constant Natural := Col (Tab, "function");
      C_Ar : constant Natural := Col (Tab, "args");
      C_Va : constant Natural := Col (Tab, "value");
      Seen : array (Kind) of Natural := [others => 0];
   begin
      for R in 1 .. Natural (Tab.Rows.Length) loop
         for K in Kind loop
            if Field (Tab, R, C_Fn)
              = (case K is
                   when Cardinal => "cardinal",
                   when Ordinal => "ordinal",
                   when Number => "ordinal_number")
            then
               declare
                  Buf : String (1 .. 1024);
                  Got : constant Text_Result :=
                    Write (K, Field (Tab, R, C_Ar), Buf);
               begin
                  Seen (K) := Seen (K) + 1;
                  Assert
                    (Got.Ok and then Buf (1 .. Got.Len) = Field (Tab, R, C_Va),
                     Kind'Image (K) & " " & Field (Tab, R, C_Ar));
               end;
            end if;
         end loop;
      end loop;
      Assert (Seen (Cardinal) = 141, "cardinal rows");
      Assert (Seen (Ordinal) = 139, "ordinal rows");
      Assert (Seen (Number) = 139, "ordinal_number rows");
   end Replay_Rows;

   procedure Check_Spacing (Text : String) is
   begin
      Assert (Text'Length > 0, "empty");
      Assert (Text (Text'First) /= ' ' and then Text (Text'Last) /= ' ',
              "trimmed");
      Assert (Ada.Strings.Fixed.Index (Text, "  ") = 0, "double space");
      Assert (Ada.Strings.Fixed.Index (Text, " and ") = 0, "and");
      Assert (Text (Text'Last) /= '-', "ends with hyphen");
   end Check_Spacing;

   procedure Clean_Spacing (T : in out Fixture) is
      pragma Unreferenced (T);
      Buf   : String (1 .. 1024);
      R     : Text_Result;
      Value : U128 := U128'Last;
   begin
      for I in 1 .. 4096 loop
         declare
            Signed : constant Int128 :=
              (if Value >= 2**127 then -Int128 (U128'Last - Value) - 1
               else Int128 (Value));
         begin
            Write_Ordinal (Value, Buf, R);
            Assert (R.Ok, "ordinal");
            Check_Spacing (Buf (1 .. R.Len));
            Write_Ordinal_Number (Value, Buf, R);
            Assert (R.Ok, "number");
            Check_Spacing (Buf (1 .. R.Len));
            Write_Cardinal (Signed, Buf, R);
            Assert (R.Ok, "cardinal");
            Check_Spacing (Buf (1 .. R.Len));
         end;
         Value := Value * 6_364_136_223_846_793_005 + 1;
      end loop;
      Write_Cardinal (Int128'First, Buf, R);
      Check_Spacing (Buf (1 .. R.Len));
      Write_Cardinal (Int128'Last, Buf, R);
      Check_Spacing (Buf (1 .. R.Len));
   end Clean_Spacing;

   --  Every short length gives the Length error and keeps the buffer.
   procedure Check_Short (K : Kind; Arg : String) is
      Full : String (1 .. 1024);
      R    : constant Text_Result := Write (K, Arg, Full);
   begin
      Assert (R.Ok, "full write");
      for L in 0 .. R.Len - 1 loop
         declare
            Short : String (1 .. L) := [others => Character'Val (165)];
            Got   : constant Text_Result := Write (K, Arg, Short);
         begin
            Assert
              (not Got.Ok
               and then Got.Err = Length_Error ("out", R.Len, L),
               "length error " & Arg);
            Assert
              (Short = String'(1 .. L => Character'Val (165)), "unchanged");
         end;
      end loop;
      declare
         Extra : String (1 .. R.Len + 3) := [others => Character'Val (165)];
         Got   : constant Text_Result := Write (K, Arg, Extra);
      begin
         Assert (Got = R, "extra room");
         Assert (Extra (1 .. R.Len) = Full (1 .. R.Len), "text");
         Assert
           (Extra (R.Len + 1 .. R.Len + 3) = String'(1 .. 3 => Character'Val (165)),
            "tail unchanged");
      end;
   end Check_Short;

   type Arg_List is array (Positive range <>) of access constant String;

   Z   : aliased constant String := "0";
   One : aliased constant String := "1";
   M1  : aliased constant String := "-1";
   T21 : aliased constant String := "21";
   H   : aliased constant String := "100";
   K   : aliased constant String := "1000";
   K1  : aliased constant String := "1001";
   Umx : aliased constant String :=
     "340282366920938463463374607431768211455";
   Imn : aliased constant String :=
     "-170141183460469231731687303715884105728";
   Imx : aliased constant String :=
     "170141183460469231731687303715884105727";

   Unsigned_Args : constant Arg_List := [Z'Access, One'Access, T21'Access,
                                         H'Access, K'Access, K1'Access,
                                         Umx'Access];
   Signed_Args   : constant Arg_List := [Z'Access, M1'Access, T21'Access,
                                         Imn'Access, Imx'Access];

   procedure Short_Buffers (T : in out Fixture) is
      pragma Unreferenced (T);
   begin
      for Arg of Unsigned_Args loop
         Check_Short (Ordinal, Arg.all);
         Check_Short (Number, Arg.all);
      end loop;
      for Arg of Signed_Args loop
         Check_Short (Cardinal, Arg.all);
      end loop;
   end Short_Buffers;

end Words_Tests;
