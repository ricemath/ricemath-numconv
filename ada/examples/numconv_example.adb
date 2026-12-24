with Ada.Strings;
with Ada.Strings.Fixed;
with Ricemath_Numconv; use Ricemath_Numconv;
with Ricemath_Numconv.Parse;
with Ricemath_Numconv.Radix;
with Ricemath_Numconv.Roman;

package body Numconv_Example is

   procedure Run (Say : not null access procedure (Line : String)) is
   begin
      --  Example begin
      declare
         Words : constant Int_Result :=
           Parse.Parse_Cardinal ("minus one hundred twenty-one");
      begin
         if Words.Ok then
            Say
              ("value = "
               & Ada.Strings.Fixed.Trim
                   (Int128'Image (Words.Value), Ada.Strings.Left));
         else
            Say ("error: " & Error_Text (Words.Err));
         end if;
      end;
      declare
         Buf    : String (1 .. 32);
         Result : Text_Result;
      begin
         Roman.Write_Roman (1994, Buf, Result);
         if Result.Ok then
            Say ("roman = " & Buf (1 .. Result.Len));
         end if;
         Radix.Write_Radix (255, 16, Buf, Result);
         if Result.Ok then
            Say ("hex = " & Buf (1 .. Result.Len));
         end if;
      end;
      declare
         Bad : constant Int_Result := Roman.Parse_Roman ("IIII");
      begin
         if not Bad.Ok then
            Say ("error: " & Error_Text (Bad.Err));
         end if;
      end;
      --  Example end
   end Run;

end Numconv_Example;
