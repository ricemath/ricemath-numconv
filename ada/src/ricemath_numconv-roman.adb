package body Ricemath_Numconv.Roman
  with SPARK_Mode => Off
is
   --  SPARK off: text building has no useful length bound to prove.

   use type Interfaces.Unsigned_16;

   type Part is record
      Size : U16;
      Text : String (1 .. 2);
      Len  : Positive;
   end record;

   Parts : constant array (1 .. 13) of Part :=
     [(1000, "M ", 1),
      (900, "CM", 2),
      (500, "D ", 1),
      (400, "CD", 2),
      (100, "C ", 1),
      (90, "XC", 2),
      (50, "L ", 1),
      (40, "XL", 2),
      (10, "X ", 1),
      (9, "IX", 2),
      (5, "V ", 1),
      (4, "IV", 2),
      (1, "I ", 1)];

   function Text_Error return Error
   is (Invalid_Input_Error
         ("text", "must be a standard Roman numeral from I to MMMCMXCIX"));

   --  Builds the numeral in Buf (1 .. Len). Value must be in 1 .. 3999.
   procedure Build (Value : U16; Buf : out String; Len : out Natural) is
      Rest : U16 := Value;
   begin
      Buf := [others => ' '];
      Len := 0;
      for P of Parts loop
         while Rest >= P.Size loop
            Buf (Len + 1 .. Len + P.Len) := P.Text (1 .. P.Len);
            Len := Len + P.Len;
            Rest := Rest - P.Size;
         end loop;
      end loop;
   end Build;

   procedure Write_Roman
     (Value : U16; Out_Buf : in out String; Result : out Text_Result)
   is
      Buf : String (1 .. Max_Roman);
      Len : Natural;
   begin
      if Value not in 1 .. 3999 then
         Result :=
           (Ok  => False,
            Err => Invalid_Input_Error ("value", "must be from 1 to 3999"));
         return;
      end if;
      Build (Value, Buf, Len);
      if Len > Out_Buf'Length then
         Result := (Ok => False, Err => Write_Error);
         return;
      end if;
      Out_Buf (Out_Buf'First .. Out_Buf'First + Len - 1) := Buf (1 .. Len);
      Result := (Ok => True, Len => Len);
   end Write_Roman;

   function Parse_Roman (Text : String) return Int_Result is
      Pos   : Natural := Text'First;
      Value : Natural := 0;
      Buf   : String (1 .. Max_Roman);
      Len   : Natural;
   begin
      for P of Parts loop
         while Pos + P.Len - 1 <= Text'Last
           and then Text (Pos .. Pos + P.Len - 1) = P.Text (1 .. P.Len)
         loop
            Pos := Pos + P.Len;
            Value := Value + Natural (P.Size);
            if Value > Natural (U16'Last) then
               return (Ok => False, Err => Text_Error);
            end if;
         end loop;
      end loop;
      if Value not in 1 .. 3999 or else Pos <= Text'Last then
         return (Ok => False, Err => Text_Error);
      end if;
      Build (U16 (Value), Buf, Len);
      if Buf (1 .. Len) = Text then
         return (Ok => True, Value => Int128 (Value));
      end if;
      return (Ok => False, Err => Text_Error);
   end Parse_Roman;

end Ricemath_Numconv.Roman;
