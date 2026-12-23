package body Ricemath_Numconv.Words
  with SPARK_Mode => Off
is
   --  SPARK off: text building has no useful length bound to prove.

   subtype Name is String (1 .. 12);

   type Name_List is array (Natural range <>) of Name;

   Small : constant Name_List (0 .. 19) :=
     ["zero        ", "one         ", "two         ", "three       ",
      "four        ", "five        ", "six         ", "seven       ",
      "eight       ", "nine        ", "ten         ", "eleven      ",
      "twelve      ", "thirteen    ", "fourteen    ", "fifteen     ",
      "sixteen     ", "seventeen   ", "eighteen    ", "nineteen    "];

   Tens : constant Name_List (2 .. 9) :=
     ["twenty      ", "thirty      ", "forty       ", "fifty       ",
      "sixty       ", "seventy     ", "eighty      ", "ninety      "];

   Scales : constant Name_List (1 .. 12) :=
     ["thousand    ", "million     ", "billion     ", "trillion    ",
      "quadrillion ", "quintillion ", "sextillion  ", "septillion  ",
      "octillion   ", "nonillion   ", "decillion   ", "undecillion "];

   --  Output under construction.
   type Sink is record
      Len  : Natural := 0;
      Text : String (1 .. Max_Words);
   end record;

   function Trim (N : Name) return String
   is (N (1 .. (for some I in N'Range => N (I) = ' ') ?? 0));

   procedure Emit (S : in out Sink; Text : String) is
   begin
      S.Text (S.Len + 1 .. S.Len + Text'Length) := Text;
      S.Len := S.Len + Text'Length;
   end Emit;
end Ricemath_Numconv.Words;
