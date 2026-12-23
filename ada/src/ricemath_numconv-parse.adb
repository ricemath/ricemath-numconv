package body Ricemath_Numconv.Parse
  with SPARK_Mode => Off
is
   --  SPARK off: word tables and text scanning with 128-bit checks.

   Scales : constant array (1 .. 12) of access constant String :=
     [new String'("thousand"),
      new String'("million"),
      new String'("billion"),
      new String'("trillion"),
      new String'("quadrillion"),
      new String'("quintillion"),
      new String'("sextillion"),
      new String'("septillion"),
      new String'("octillion"),
      new String'("nonillion"),
      new String'("decillion"),
      new String'("undecillion")];

   Smalls : constant array (1 .. 19) of access constant String :=
     [new String'("one"),
      new String'("two"),
      new String'("three"),
      new String'("four"),
      new String'("five"),
      new String'("six"),
      new String'("seven"),
      new String'("eight"),
      new String'("nine"),
      new String'("ten"),
      new String'("eleven"),
      new String'("twelve"),
      new String'("thirteen"),
      new String'("fourteen"),
      new String'("fifteen"),
      new String'("sixteen"),
      new String'("seventeen"),
      new String'("eighteen"),
      new String'("nineteen")];

   Tens : constant array (2 .. 9) of access constant String :=
     [new String'("twenty"),
      new String'("thirty"),
      new String'("forty"),
      new String'("fifty"),
      new String'("sixty"),
      new String'("seventy"),
      new String'("eighty"),
      new String'("ninety")];

   function Overflow return Error
   is (Overflow_Error ("parse_cardinal"));

   function Invalid (Reason : String) return Int_Result
   is ((Ok => False, Err => Invalid_Input_Error ("text", Reason)));

   --  A positive word below twenty; 0 for no match.
   function Small (Text : String) return Natural is
   begin
      for I in Smalls'Range loop
         if Smalls (I).all = Text then
            return I;
         end if;
      end loop;
      return 0;
   end Small;

   --  A tens word with an optional hyphen and a unit from one to nine;
   --  0 for no match.
   function Below_Hundred (Text : String) return Natural is
      Hyphen : Natural := 0;
   begin
      if Small (Text) /= 0 then
         return Small (Text);
      end if;
      for I in Text'Range loop
         if Text (I) = '-' then
            Hyphen := I;
            exit;
         end if;
      end loop;
      declare
         Last : constant Integer :=
           (if Hyphen = 0 then Text'Last else Hyphen - 1);
      begin
         for T in Tens'Range loop
            if Tens (T).all = Text (Text'First .. Last) then
               if Hyphen = 0 then
                  return T * 10;
               end if;
               declare
                  U : constant Natural :=
                    Small (Text (Hyphen + 1 .. Text'Last));
               begin
                  return (if U in 1 .. 9 then T * 10 + U else 0);
               end;
            end if;
         end loop;
         return 0;
      end;
   end Below_Hundred;

   --  A scale word as a power of one thousand; 0 for no match.
   function Scale (Text : String) return Int128 is
      Value : Int128 := 1000;
   begin
      for I in Scales'Range loop
         if Scales (I).all = Text then
            return Value;
         end if;
         if I < Scales'Last then
            Value := Value * 1000;
         end if;
      end loop;
      return 0;
   end Scale;

   --  The words of the Rust `split(' ')`: the text ends in a last word,
   --  which can be empty.
   type Cursor is record
      Pos      : Integer;
      Has_Next : Boolean := True;
   end record;

   type Word is record
      First : Integer;
      Last  : Integer;
   end record;

   function Peek (Text : String; C : Cursor) return Word is
      Stop : Integer := C.Pos;
   begin
      while Stop <= Text'Last and then Text (Stop) /= ' ' loop
         Stop := Stop + 1;
      end loop;
      return (First => C.Pos, Last => Stop - 1);
   end Peek;

   procedure Skip (Text : String; C : in out Cursor) is
      W : constant Word := Peek (Text, C);
   begin
      if W.Last >= Text'Last then
         C.Has_Next := False;
      else
         C.Pos := W.Last + 2;
      end if;
   end Skip;

   --  Reads a nonzero group from one to nine hundred ninety-nine.
   function Group (Text : String; C : in out Cursor) return Int_Result is
      First : Natural := 0;
      Value : Int128;
   begin
      if C.Has_Next then
         declare
            W : constant Word := Peek (Text, C);
         begin
            First := Below_Hundred (Text (W.First .. W.Last));
            Skip (Text, C);
         end;
      end if;
      if First = 0 then
         return
           Invalid
             ("each group must start with a lowercase number from one to"
              & " ninety-nine; use hyphens");
      end if;
      Value := Int128 (First);
      if not C.Has_Next then
         return (Ok => True, Value => Value);
      end if;
      declare
         W : constant Word := Peek (Text, C);
      begin
         if Text (W.First .. W.Last) /= "hundred" then
            return (Ok => True, Value => Value);
         end if;
      end;
      if First > 9 then
         return Invalid ("hundred must follow one to nine");
      end if;
      Skip (Text, C);
      Value := Value * 100;
      if C.Has_Next then
         declare
            W    : constant Word := Peek (Text, C);
            Rest : constant Natural :=
              Below_Hundred (Text (W.First .. W.Last));
         begin
            if Rest /= 0 then
               Skip (Text, C);
               Value := Value + Int128 (Rest);
            end if;
         end;
      end if;
      return (Ok => True, Value => Value);
   end Group;

   function Parse_Cardinal (Text : String) return Int_Result is
      Prefix    : constant String := "minus ";
      Negative  : constant Boolean :=
        Text'Length >= Prefix'Length
        and then Text (Text'First .. Text'First + Prefix'Length - 1) = Prefix;
      Start     : constant Integer :=
        (if Negative then Text'First + Prefix'Length else Text'First);
      Body_Text : String renames Text (Start .. Text'Last);
      C         : Cursor := (Pos => Start, Has_Next => True);
      Previous  : Int128 := Int128'Last;
      Total     : Int128 := 0;
   begin
      if Text = "zero" then
         return (Ok => True, Value => 0);
      end if;
      loop
         declare
            G : constant Int_Result := Group (Body_Text, C);
         begin
            if not G.Ok then
               return G;
            end if;
            if not C.Has_Next then
               if Total < Int128'First + G.Value then
                  return (Ok => False, Err => Overflow);
               end if;
               Total := Total - G.Value;
               exit;
            end if;
            declare
               W     : constant Word := Peek (Body_Text, C);
               Place : constant Int128 :=
                 Scale (Body_Text (W.First .. W.Last));
            begin
               Skip (Body_Text, C);
               if Place = 0 then
                  return
                    Invalid
                      ("a group must end or precede a short scale name;"
                       & " use single spaces and no and");
               end if;
               if Place >= Previous then
                  return Invalid ("scale names must be unique and decrease");
               end if;
               Previous := Place;
               if G.Value > Int128'Last / Place then
                  return (Ok => False, Err => Overflow);
               end if;
               if Total < Int128'First + G.Value * Place then
                  return (Ok => False, Err => Overflow);
               end if;
               Total := Total - G.Value * Place;
            end;
         end;
         exit when not C.Has_Next;
      end loop;
      if Negative then
         return (Ok => True, Value => Total);
      elsif Total = Int128'First then
         return (Ok => False, Err => Overflow);
      else
         return (Ok => True, Value => -Total);
      end if;
   end Parse_Cardinal;

end Ricemath_Numconv.Parse;
