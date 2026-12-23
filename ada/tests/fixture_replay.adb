package body Fixture_Replay is

   use Ada.Strings.Unbounded;
   use Fixture_Reader;

   function Parse (Text : String; Ok : out Boolean) return Long_Float is
   begin
      if Text'Length = 0 then
         Ok := False;
         return 0.0;
      end if;
      Ok := True;
      return Long_Float'Value (Text);
   exception
      when Constraint_Error =>
         Ok := False;
         return 0.0;
   end Parse;

   function Rel_Error (Got, Want : String) return Long_Float is
      Ok_G : Boolean;
      Ok_W : Boolean;
      G    : constant Long_Float := Parse (Got, Ok_G);
      W    : constant Long_Float := Parse (Want, Ok_W);
   begin
      if Got = Want then
         return 0.0;
      elsif not (Ok_G and then Ok_W) then
         return 1.0;
      elsif W = 0.0 then
         return abs G;
      else
         return abs (G - W) / abs W;
      end if;
   end Rel_Error;

   function Replay
     (T             : Fixture_Reader.Table;
      Function_Name : String;
      Fn            : Call;
      Tol           : Long_Float) return Report
   is
      C_Fn  : constant Natural := Col (T, "function");
      C_Arg : constant Natural := Col (T, "args");
      C_Err : constant Natural := Col (T, "error");
      C_Val : constant Natural := Col (T, "value");
      Rep   : Report;

      procedure Fail (Text : String) is
      begin
         Rep.Failures := Rep.Failures + 1;
         if Rep.Failures = 1 then
            Rep.First := To_Unbounded_String (Text);
         end if;
      end Fail;

      procedure One_Row (R : Positive) is
         Args     : constant String := Field (T, R, C_Arg);
         Want_Err : constant String := Field (T, R, C_Err);
         Want_Val : constant String := Field (T, R, C_Val);
         Got      : constant Outcome := Fn (Split (Args, ';'));
      begin
         Rep.Rows := Rep.Rows + 1;
         if Want_Err /= "" then
            Rep.Error_Rows := Rep.Error_Rows + 1;
            if not Got.Failed or else To_String (Got.Kind) /= Want_Err then
               Fail (Args & ": want error " & Want_Err);
            end if;
         elsif Got.Failed then
            Fail (Args & ": unexpected error " & To_String (Got.Kind));
         else
            declare
               E : constant Long_Float :=
                 Rel_Error (To_String (Got.Value), Want_Val);
            begin
               Rep.Worst := Long_Float'Max (Rep.Worst, E);
               if E > Tol then
                  Fail
                    (Args
                     & ": got "
                     & To_String (Got.Value)
                     & ", want "
                     & Want_Val);
               end if;
            end;
         end if;
      end One_Row;
   begin
      if C_Fn = 0 or else C_Arg = 0 or else C_Err = 0 or else C_Val = 0 then
         raise Fixture_Error with "the table lacks a column";
      end if;
      for R in 1 .. Natural (T.Rows.Length) loop
         if Field (T, R, C_Fn) = Function_Name then
            One_Row (R);
         end if;
      end loop;
      return Rep;
   end Replay;

end Fixture_Replay;
