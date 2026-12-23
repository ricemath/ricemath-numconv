package body Ricemath_Numconv
  with SPARK_Mode => On
is

   function To_Label (S : String) return Label is
      L : Label;
   begin
      L.Len := S'Length;
      L.Text (1 .. S'Length) := S;
      return L;
   end To_Label;

   function Image (L : Label) return String
   is (L.Text (1 .. L.Len));

   --  SPARK off: text building has no useful length bound to prove.
   function Nat_Image (N : Natural) return String
   with SPARK_Mode => Off;

   function Nat_Image (N : Natural) return String with SPARK_Mode => Off is
      Digits_Text : constant String := "0123456789";
      Rest        : Natural := N;
      Buf         : String (1 .. 10) := [others => '0'];
      Pos         : Natural := Buf'Last + 1;
   begin
      loop
         pragma Loop_Invariant (Pos in 2 .. Buf'Last + 1);
         Pos := Pos - 1;
         Buf (Pos) := Digits_Text (Rest mod 10 + 1);
         Rest := Rest / 10;
         exit when Rest = 0 or else Pos = 1;
      end loop;
      return Buf (Pos .. Buf'Last);
   end Nat_Image;

   --  SPARK off: text building has no useful length bound to prove.
   function Error_Text (E : Error) return String with SPARK_Mode => Off is
   begin
      case E.Kind is
         when Invalid_Input =>
            return Image (E.Name) & ": " & Image (E.Reason);

         when Length        =>
            return
              Image (E.Length_Name)
              & ": length "
              & Nat_Image (E.Found)
              & ", expected "
              & Nat_Image (E.Expected);

         when Overflow      =>
            return Image (E.Fn) & ": the value does not fit";

         when Write         =>
            return "the writer reported an error";
      end case;
   end Error_Text;

   function Invalid_Input_Error (Name, Reason : String) return Error
   is ((Kind   => Invalid_Input,
        Name   => To_Label (Name),
        Reason => To_Label (Reason)));

   function Length_Error
     (Name : String; Expected, Found : Natural) return Error
   is ((Kind        => Length,
        Length_Name => To_Label (Name),
        Expected    => Expected,
        Found       => Found));

   function Overflow_Error (Function_Name : String) return Error
   is ((Kind => Overflow, Fn => To_Label (Function_Name)));

   function Write_Error return Error
   is ((Kind => Write));

end Ricemath_Numconv;
