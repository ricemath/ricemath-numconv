with Ada.Strings.Fixed;

package body Ricemath_Numconv.Words
  with SPARK_Mode => Off
is
   --  SPARK off: text building has no useful length bound to prove.

   subtype Name is String (1 .. 12);

   type Name_List is array (Natural range <>) of Name;

   Small : constant Name_List (0 .. 19) :=
     ["zero        ",
      "one         ",
      "two         ",
      "three       ",
      "four        ",
      "five        ",
      "six         ",
      "seven       ",
      "eight       ",
      "nine        ",
      "ten         ",
      "eleven      ",
      "twelve      ",
      "thirteen    ",
      "fourteen    ",
      "fifteen     ",
      "sixteen     ",
      "seventeen   ",
      "eighteen    ",
      "nineteen    "];

   Tens : constant Name_List (2 .. 9) :=
     ["twenty      ",
      "thirty      ",
      "forty       ",
      "fifty       ",
      "sixty       ",
      "seventy     ",
      "eighty      ",
      "ninety      "];

   Scales : constant Name_List (1 .. 12) :=
     ["thousand    ",
      "million     ",
      "billion     ",
      "trillion    ",
      "quadrillion ",
      "quintillion ",
      "sextillion  ",
      "septillion  ",
      "octillion   ",
      "nonillion   ",
      "decillion   ",
      "undecillion "];

   --  Output under construction.
   type Sink is record
      Len  : Natural := 0;
      Text : String (1 .. Max_Words) := [others => ' '];
   end record;

   function Trim (N : Name) return String
   is (Ada.Strings.Fixed.Trim (N, Ada.Strings.Right));

   procedure Emit (S : in out Sink; Text : String) is
   begin
      S.Text (S.Len + 1 .. S.Len + Text'Length) := Text;
      S.Len := S.Len + Text'Length;
   end Emit;

   --  One word, with an ordinal ending if this is the last word.
   procedure Word (S : in out Sink; Text : String; Ordinal : Boolean) is
   begin
      if not Ordinal then
         Emit (S, Text);
      elsif Text = "one" then
         Emit (S, "first");
      elsif Text = "two" then
         Emit (S, "second");
      elsif Text = "three" then
         Emit (S, "third");
      elsif Text = "five" then
         Emit (S, "fifth");
      elsif Text = "eight" then
         Emit (S, "eighth");
      elsif Text = "nine" then
         Emit (S, "ninth");
      elsif Text = "twelve" then
         Emit (S, "twelfth");
      elsif Text (Text'Last) = 'y' then
         Emit (S, Text (Text'First .. Text'Last - 1));
         Emit (S, "ieth");
      else
         Emit (S, Text);
         Emit (S, "th");
      end if;
   end Word;

   --  A group below one thousand.
   procedure Group (S : in out Sink; Group_Value : U128; Ordinal : Boolean) is
      Value : U128 := Group_Value;
   begin
      if Value >= 100 then
         Emit (S, Trim (Small (Natural (Value / 100))));
         Emit (S, " ");
         Value := Value mod 100;
         Word (S, "hundred", Ordinal and then Value = 0);
         if Value = 0 then
            return;
         end if;
         Emit (S, " ");
      end if;
      if Value >= 20 then
         Word
           (S,
            Trim (Tens (Natural (Value / 10))),
            Ordinal and then Value mod 10 = 0);
         Value := Value mod 10;
         if Value = 0 then
            return;
         end if;
         Emit (S, "-");
      end if;
      Word (S, Trim (Small (Natural (Value))), Ordinal);
   end Group;

   --  Nonzero groups from the largest scale to the units.
   procedure Number (S : in out Sink; Number_Value : U128; Ordinal : Boolean)
   is
      Value   : U128 := Number_Value;
      Size    : U128 := 10**36;
      Leading : U128;
   begin
      for Scale in reverse Scales'Range loop
         Leading := Value / Size;
         Value := Value mod Size;
         if Leading /= 0 then
            Group (S, Leading, False);
            Emit (S, " ");
            Word (S, Trim (Scales (Scale)), Ordinal and then Value = 0);
            if Value = 0 then
               return;
            end if;
            Emit (S, " ");
         end if;
         Size := Size / 1000;
      end loop;
      Group (S, Value, Ordinal);
   end Number;

   --  Copies the finished text, or gives the Length error.
   procedure Finish
     (S : Sink; Out_Buf : in out String; Result : out Text_Result) is
   begin
      if S.Len > Out_Buf'Length then
         Result :=
           (Ok => False, Err => Length_Error ("out", S.Len, Out_Buf'Length));
      else
         Out_Buf (Out_Buf'First .. Out_Buf'First + S.Len - 1) :=
           S.Text (1 .. S.Len);
         Result := (Ok => True, Len => S.Len);
      end if;
   end Finish;

   procedure Write_Cardinal
     (Value : Int128; Out_Buf : in out String; Result : out Text_Result)
   is
      S : Sink;
   begin
      if Value < 0 then
         Emit (S, "minus ");
      end if;
      Number
        (S,
         (if Value < 0 then U128 (-(Value + 1)) + 1 else U128 (Value)),
         False);
      Finish (S, Out_Buf, Result);
   end Write_Cardinal;

   procedure Write_Ordinal
     (Value : U128; Out_Buf : in out String; Result : out Text_Result)
   is
      S : Sink;
   begin
      Number (S, Value, True);
      Finish (S, Out_Buf, Result);
   end Write_Ordinal;

   procedure Write_Ordinal_Number
     (Value : U128; Out_Buf : in out String; Result : out Text_Result)
   is
      S     : Sink;
      Place : U128 := 1;
      Last2 : constant U128 := Value mod 100;
      Last1 : constant U128 := Value mod 10;
   begin
      while Value / Place >= 10 loop
         Place := Place * 10;
      end loop;
      while Place /= 0 loop
         Emit (S, [1 => Character'Val (48 + Natural (Value / Place mod 10))]);
         Place := Place / 10;
      end loop;
      if Last2 in 11 .. 13 then
         Emit (S, "th");
      elsif Last1 = 1 then
         Emit (S, "st");
      elsif Last1 = 2 then
         Emit (S, "nd");
      elsif Last1 = 3 then
         Emit (S, "rd");
      else
         Emit (S, "th");
      end if;
      Finish (S, Out_Buf, Result);
   end Write_Ordinal_Number;

end Ricemath_Numconv.Words;
