with Ada.Text_IO;
with Numconv_Example;

procedure Example_Main is
   procedure Say (Line : String) is
   begin
      Ada.Text_IO.Put_Line (Line);
   end Say;
begin
   Numconv_Example.Run (Say'Access);
end Example_Main;
