with AUnit.Assertions;       use AUnit.Assertions;
with Ada.Strings.Unbounded;  use Ada.Strings.Unbounded;
with Fixture_Reader;         use Fixture_Reader;
with Ricemath_Numconv;       use Ricemath_Numconv;
with Ricemath_Numconv.Parse; use Ricemath_Numconv.Parse;

package body Parse_Tests is

   --  The tests run from the repository root.
   Values : constant String := "tests/fixtures/values.tsv";

   --  The two UTF-8 bytes of a non-ASCII letter.
   E_Acute : constant String := [Character'Val (195), Character'Val (169)];

   function Is_Text_Error (R : Int_Result) return Boolean
   is (not R.Ok
       and then R.Err.Kind = Invalid_Input
       and then Image (R.Err.Name) = "text"
       and then Image (R.Err.Reason)'Length > 0);

   function Is_Overflow (R : Int_Result) return Boolean
   is (not R.Ok and then R.Err = Overflow_Error ("parse_cardinal"));

   procedure Replay_Rows (T : in out Fixture) is
      pragma Unreferenced (T);
      Tab   : constant Table := Read (Values);
      C_Fn  : constant Natural := Col (Tab, "function");
      C_Ar  : constant Natural := Col (Tab, "args");
      C_Va  : constant Natural := Col (Tab, "value");
      Cards : Natural := 0;
      Errs  : Natural := 0;
   begin
      for R in 1 .. Natural (Tab.Rows.Length) loop
         if Field (Tab, R, C_Fn) = "cardinal" then
            declare
               Got : constant Int_Result :=
                 Parse_Cardinal (Field (Tab, R, C_Va));
            begin
               Cards := Cards + 1;
               Assert
                 (Got.Ok
                  and then Got.Value = Int128'Value (Field (Tab, R, C_Ar)),
                  "cardinal row " & Field (Tab, R, C_Va));
            end;
         elsif Field (Tab, R, C_Fn) = "parse_cardinal" then
            Errs := Errs + 1;
            Assert
              (Field (Tab, R, Col (Tab, "error")) = "invalid"
               and then Is_Text_Error (Parse_Cardinal (Field (Tab, R, C_Ar))),
               "error row " & Field (Tab, R, C_Ar));
         end if;
      end loop;
      Assert (Cards > 0 and then Errs > 0, "rows found");
   end Replay_Rows;

   procedure Examples (T : in out Fixture) is
      pragma Unreferenced (T);
   begin
      Assert (Parse_Cardinal ("zero") = (Ok => True, Value => 0), "zero");
      Assert
        (Parse_Cardinal ("minus one hundred twenty-one")
         = (Ok => True, Value => -121),
         "minus");
      Assert
        (Parse_Cardinal ("one million one") = (Ok => True, Value => 1_000_001),
         "million one");
      Assert
        (Parse_Cardinal ("nine hundred ninety-nine thousand nine hundred")
         = (Ok => True, Value => 999_900),
         "hundred groups");
      Assert
        (Parse_Cardinal ("one undecillion") = (Ok => True, Value => 10**36),
         "undecillion");
   end Examples;

   procedure Broken_Rules (T : in out Fixture) is
      pragma Unreferenced (T);
   begin
      for Item of
        Split
          ("| |  one|one |one  hundred|one"
           & ASCII.HT
           & "hundred|one"
           & ASCII.LF
           & "hundred|One|ONE|one and two|one hundred and one"
           & "|minus zero|minus|minus minus one|negative one|+one|1"
           & "|one-hundred|twenty one|twenty-zero|twenty-ten|twenty--one"
           & "|-one|one-|ten-one|zero one|one zero|zero thousand"
           & "|one thousand zero|hundred|ten hundred|one hundred hundred"
           & "|one hundred one hundred|one one|one million one million"
           & "|one thousand one million|one thousand million"
           & "|one million zero thousand|one millions|one duodecillion"
           & "|first|"
           & E_Acute
           & "|one"
           & ASCII.NUL
           & "|one thousand ",
           '|')
      loop
         declare
            Text : constant String := To_String (Item);
            R    : constant Int_Result := Parse_Cardinal (Text);
         begin
            Assert (Is_Text_Error (R), "must be invalid: " & Text);
            Assert (Error_Text (R.Err) (1 .. 5) = "text:", "text prefix");
         end;
      end loop;
   end Broken_Rules;

   procedure Signed_Overflow (T : in out Fixture) is
      pragma Unreferenced (T);
      Max_Tail : constant String :=
        "seventy undecillion one hundred forty-one decillion"
        & " one hundred eighty-three nonillion four hundred sixty octillion"
        & " four hundred sixty-nine septillion two hundred thirty-one"
        & " sextillion seven hundred thirty-one quintillion six hundred"
        & " eighty-seven quadrillion three hundred three trillion seven"
        & " hundred fifteen billion eight hundred eighty-four million one"
        & " hundred five thousand seven hundred twenty-";
      Max      : constant String := "one hundred " & Max_Tail & "seven";
      Above    : constant String := "one hundred " & Max_Tail & "eight";
      More     : constant String := "one hundred " & Max_Tail & "nine";
   begin
      Assert
        (Parse_Cardinal (Max) = (Ok => True, Value => Int128'Last), "maximum");
      Assert
        (Parse_Cardinal ("minus " & Above)
         = (Ok => True, Value => Int128'First),
         "minimum");
      Assert (Is_Overflow (Parse_Cardinal (Above)), "above maximum");
      Assert (Is_Overflow (Parse_Cardinal (More)), "plus two");
      Assert (Is_Overflow (Parse_Cardinal ("minus " & More)), "below minimum");
      Assert
        (Is_Overflow (Parse_Cardinal ("nine hundred ninety-nine undecillion")),
         "product overflow");
   end Signed_Overflow;

end Parse_Tests;
