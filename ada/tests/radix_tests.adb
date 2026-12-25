with AUnit.Assertions;       use AUnit.Assertions;
with Ada.Characters.Handling;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;  use Ada.Strings.Unbounded;
with Fixture_Reader;         use Fixture_Reader;
with Fixture_Replay;
with Ricemath_Numconv;       use Ricemath_Numconv;
with Ricemath_Numconv.Radix; use Ricemath_Numconv.Radix;

package body Radix_Tests is

   --  The tests run from the repository root.
   Values : constant String := "tests/fixtures/values.tsv";

   Buf_Size : constant := 129;

   type Int_List is array (Positive range <>) of Int128;
   type Base_List is array (Positive range <>) of Base_Type;

   --  The two UTF-8 bytes of a non-ASCII letter.
   E_Acute : constant String := [Character'Val (195), Character'Val (169)];

   function Img (V : Int128) return String
   is (Ada.Strings.Fixed.Trim (Int128'Image (V), Ada.Strings.Left));

   function Kind_Name (E : Error) return String
   is (case E.Kind is
         when Invalid_Input => "invalid",
         when Length        => "length",
         when Overflow      => "overflow",
         when Write         => "write");

   function To_Outcome
     (R : Text_Result; Buf : String) return Fixture_Replay.Outcome is
   begin
      if R.Ok then
         return
           (Failed => False,
            Kind   => Null_Unbounded_String,
            Value  =>
              To_Unbounded_String (Buf (Buf'First .. Buf'First + R.Len - 1)));
      end if;
      return
        (Failed => True,
         Kind   => To_Unbounded_String (Kind_Name (R.Err)),
         Value  => Null_Unbounded_String);
   end To_Outcome;

   function Base_Of (Args : String_Vectors.Vector) return Base_Type
   is (Base_Type'Value (To_String (Args (2))));

   function Value_Of (Args : String_Vectors.Vector) return Int128
   is (Int128'Value (To_String (Args (1))));

   function Radix_Call
     (Args : String_Vectors.Vector) return Fixture_Replay.Outcome
   is
      Buf : String (1 .. Buf_Size);
      R   : Text_Result;
   begin
      Write_Radix (Value_Of (Args), Base_Of (Args), Buf, R);
      return To_Outcome (R, Buf);
   end Radix_Call;

   function Negative_Call
     (Args : String_Vectors.Vector) return Fixture_Replay.Outcome
   is
      Buf : String (1 .. Buf_Size);
      R   : Text_Result;
   begin
      Write_Negative_Radix (Value_Of (Args), Base_Of (Args), Buf, R);
      return To_Outcome (R, Buf);
   end Negative_Call;

   function Ternary_Call
     (Args : String_Vectors.Vector) return Fixture_Replay.Outcome
   is
      Buf : String (1 .. Buf_Size);
      R   : Text_Result;
   begin
      Write_Balanced_Ternary (Value_Of (Args), Buf, R);
      return To_Outcome (R, Buf);
   end Ternary_Call;

   --  Reads each row value back: the parser gives the row argument.
   function Parse_Rows
     (T : Table; Name : String; Parse : String) return Natural
   is
      pragma Unreferenced (Parse);
      C_Fn : constant Natural := Col (T, "function");
      C_Ar : constant Natural := Col (T, "args");
      C_Va : constant Natural := Col (T, "value");
      Bad  : Natural := 0;
      N    : Natural := 0;
   begin
      for R in 1 .. Natural (T.Rows.Length) loop
         if Field (T, R, C_Fn) = Name then
            declare
               Args : constant String_Vectors.Vector :=
                 Split (Field (T, R, C_Ar), ';');
               Text : constant String := Field (T, R, C_Va);
               Want : constant Int128 := Value_Of (Args);
               Got  : Int_Result;
            begin
               N := N + 1;
               if Name = "radix" then
                  Got := Parse_Radix (Text, Base_Of (Args));
               elsif Name = "negative_radix" then
                  Got := Parse_Negative_Radix (Text, Base_Of (Args));
               else
                  Got := Parse_Balanced_Ternary (Text);
               end if;
               if not Got.Ok or else Got.Value /= Want then
                  Bad := Bad + 1;
               end if;
            end;
         end if;
      end loop;
      Assert (N > 0, Name & " has rows");
      return Bad;
   end Parse_Rows;

   procedure Replay_Rows (T : in out Fixture) is
      pragma Unreferenced (T);
      Tab : constant Table := Read (Values);
      R1  : constant Fixture_Replay.Report :=
        Fixture_Replay.Replay (Tab, "radix", Radix_Call'Access, 0.0);
      R2  : constant Fixture_Replay.Report :=
        Fixture_Replay.Replay
          (Tab, "negative_radix", Negative_Call'Access, 0.0);
      R3  : constant Fixture_Replay.Report :=
        Fixture_Replay.Replay
          (Tab, "balanced_ternary", Ternary_Call'Access, 0.0);
   begin
      Assert (R1.Rows > 0 and then R1.Failures = 0, "radix write rows");
      Assert
        (R2.Rows > 0 and then R2.Failures = 0, "negative radix write rows");
      Assert (R3.Rows > 0 and then R3.Failures = 0, "ternary write rows");
      Assert (Parse_Rows (Tab, "radix", "") = 0, "radix parse rows");
      Assert
        (Parse_Rows (Tab, "negative_radix", "") = 0, "negative parse rows");
      Assert
        (Parse_Rows (Tab, "balanced_ternary", "") = 0, "ternary parse rows");
   end Replay_Rows;

   function Upper (S : String) return String
   is (Ada.Characters.Handling.To_Upper (S));

   procedure Check_Value (V : Int128) is
      Buf : String (1 .. Buf_Size);
      R   : Text_Result;
      P   : Int_Result;
   begin
      for B in Base_Type range 2 .. 36 loop
         Write_Radix (V, B, Buf, R);
         Assert (R.Ok, "write_radix " & Img (V));
         P := Parse_Radix (Buf (1 .. R.Len), B);
         Assert (P.Ok and then P.Value = V, "parse_radix " & Img (V));
         P := Parse_Radix (Upper (Buf (1 .. R.Len)), B);
         Assert (P.Ok and then P.Value = V, "parse_radix upper " & Img (V));
         Write_Negative_Radix (V, B, Buf, R);
         Assert (R.Ok, "write_negative_radix " & Img (V));
         P := Parse_Negative_Radix (Buf (1 .. R.Len), B);
         Assert (P.Ok and then P.Value = V, "parse_negative_radix " & Img (V));
         P := Parse_Negative_Radix (Upper (Buf (1 .. R.Len)), B);
         Assert (P.Ok and then P.Value = V, "negative upper " & Img (V));
         Assert (Buf (1) /= '0' or else R.Len = 1, "no leading zero");
      end loop;
      Write_Balanced_Ternary (V, Buf, R);
      Assert (R.Ok, "write_balanced_ternary " & Img (V));
      P := Parse_Balanced_Ternary (Buf (1 .. R.Len));
      Assert (P.Ok and then P.Value = V, "parse_balanced_ternary " & Img (V));
   end Check_Value;

   procedure Round_Trip (T : in out Fixture) is
      pragma Unreferenced (T);
      Shifted : Int128 := 1;
   begin
      for V of
        Int_List'
          [Int128'First,
           Int128'First + 1,
           Int128'Last,
           Int128'Last - 1,
           0,
           1,
           -1]
      loop
         Check_Value (V);
      end loop;
      for V in Int128 range -256 .. 256 loop
         Check_Value (V);
      end loop;
      for Shift in 1 .. 126 loop
         Shifted := Shifted * 2;
         for Offset in Int128 range -1 .. 1 loop
            Check_Value (Shifted + Offset);
            Check_Value (-Shifted + Offset);
         end loop;
      end loop;
   end Round_Trip;

   function Names (R : Int_Result; Name : String) return Boolean
   is (not R.Ok
       and then R.Err.Kind = Invalid_Input
       and then Image (R.Err.Name) = Name);

   procedure Invalid_Inputs (T : in out Fixture) is
      pragma Unreferenced (T);
      Buf : String (1 .. Buf_Size) := [others => '*'];
      R   : Text_Result;
   begin
      for B of Base_List'[0, 1, 37, Base_Type'Last] loop
         Write_Radix (1, B, Buf, R);
         Assert
           (not R.Ok
            and then R.Err.Kind = Invalid_Input
            and then Image (R.Err.Name) = "base",
            "write_radix base");
         Write_Negative_Radix (1, B, Buf, R);
         Assert
           (not R.Ok
            and then R.Err.Kind = Invalid_Input
            and then Image (R.Err.Name) = "base",
            "write_negative base");
         Assert (Names (Parse_Radix ("1", B), "base"), "parse_radix base");
         Assert
           (Names (Parse_Negative_Radix ("1", B), "base"),
            "parse_negative_radix base");
         Assert (Buf = [1 .. Buf_Size => '*'], "buffer unchanged");
      end loop;
      for Item of
        Split ("|-|+1| 1|1 |1_0|" & E_Acute & "|2|--1|1" & ASCII.LF, '|')
      loop
         Assert
           (Names (Parse_Radix (To_String (Item), 2), "text"),
            "parse_radix text");
      end loop;
      for Item of Split ("|-1|+1| 1|1_0|" & E_Acute & "|2", '|') loop
         Assert
           (Names (Parse_Negative_Radix (To_String (Item), 2), "text"),
            "parse_negative_radix text");
      end loop;
      for Item of Split ("|1|2| +|+ |" & E_Acute & "|_|" & ASCII.LF, '|') loop
         Assert
           (Names (Parse_Balanced_Ternary (To_String (Item)), "text"),
            "parse_balanced_ternary text");
      end loop;
   end Invalid_Inputs;

   procedure Short_Buffers (T : in out Fixture) is
      pragma Unreferenced (T);
      Full : String (1 .. Buf_Size);
      R    : Text_Result;
      Len  : Natural;

      procedure Check (Kind : Natural; V : Int128; B : Base_Type) is
      begin
         for Size in 0 .. Len - 1 loop
            declare
               Out_Buf : String (1 .. Size) := [others => '*'];
            begin
               case Kind is
                  when 0      =>
                     Write_Radix (V, B, Out_Buf, R);

                  when 1      =>
                     Write_Negative_Radix (V, B, Out_Buf, R);

                  when others =>
                     Write_Balanced_Ternary (V, Out_Buf, R);
               end case;
               Assert
                 (not R.Ok and then R.Err = Length_Error ("out", Len, Size),
                  "length error");
               Assert (Out_Buf = [1 .. Size => '*'], "buffer unchanged");
            end;
         end loop;
      end Check;
   begin
      for V of Int_List'[Int128'First, Int128'Last, 0, -1, 1] loop
         for B in Base_Type range 2 .. 36 loop
            Write_Radix (V, B, Full, R);
            Len := R.Len;
            Check (0, V, B);
            Write_Negative_Radix (V, B, Full, R);
            Len := R.Len;
            Check (1, V, B);
         end loop;
         Write_Balanced_Ternary (V, Full, R);
         Len := R.Len;
         Check (2, V, 3);
      end loop;
   end Short_Buffers;

   procedure Overflow_Bounds (T : in out Fixture) is
      pragma Unreferenced (T);
      Above : constant String := "170141183460469231731687303715884105728";
      Below : constant String := "-170141183460469231731687303715884105729";
      P     : Int_Result;
      Many  : constant String (1 .. 130) := [others => '1'];
      Zees  : constant String (1 .. 130) := [others => 'z'];
      Plus  : constant String (1 .. 100) := [others => '+'];
      Minus : constant String (1 .. 100) := [others => '-'];
   begin
      P := Parse_Radix (Above, 10);
      Assert (not P.Ok and then P.Err.Kind = Overflow, "above max");
      P := Parse_Radix ("-" & Above, 10);
      Assert (P.Ok and then P.Value = Int128'First, "minimum");
      P := Parse_Radix (Below, 10);
      Assert (not P.Ok and then P.Err.Kind = Overflow, "below minimum");
      for Item of Split (Many & '|' & Zees, '|') loop
         P := Parse_Negative_Radix (To_String (Item), 36);
         Assert (not P.Ok and then P.Err.Kind = Overflow, "negative wide");
         P := Parse_Radix (To_String (Item), 36);
         Assert (not P.Ok and then P.Err.Kind = Overflow, "radix wide");
      end loop;
      for Item of Split (Plus & '|' & Minus, '|') loop
         P := Parse_Balanced_Ternary (To_String (Item));
         Assert (not P.Ok and then P.Err.Kind = Overflow, "ternary wide");
      end loop;
      Assert (Parse_Radix ("0001", 2) = (Ok => True, Value => 1), "zeros");
      Assert
        (Parse_Negative_Radix ("0001", 2) = (Ok => True, Value => 1),
         "negative zeros");
      Assert
        (Parse_Balanced_Ternary ("00+") = (Ok => True, Value => 1),
         "ternary zeros");
      Assert
        (Error_Text (P.Err) = "parse_balanced_ternary: the value does not fit",
         "overflow text");
   end Overflow_Bounds;

end Radix_Tests;
