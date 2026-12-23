--  Replay helper: the comparison rules of the Rust and Go replays.
with Ada.Strings.Unbounded;
with Fixture_Reader;

package Fixture_Replay is

   --  What a call gives for one row: an error kind ("invalid", "length",
   --  "overflow"), or a value.
   type Outcome is record
      Failed : Boolean := False;
      Kind   : Ada.Strings.Unbounded.Unbounded_String;
      Value  : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   type Call is
     access function
       (Args : Fixture_Reader.String_Vectors.Vector) return Outcome;

   type Report is record
      Rows       : Natural := 0;
      Error_Rows : Natural := 0;
      Failures   : Natural := 0;
      Worst      : Long_Float := 0.0;
      First      : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   --  0 for equal text, the relative error for two floats, 1 otherwise.
   function Rel_Error (Got, Want : String) return Long_Float;

   --  A value row must give no error and a value equal to the row value,
   --  or within Tol (relative). An error row must give an error of its kind.
   function Replay
     (T             : Fixture_Reader.Table;
      Function_Name : String;
      Fn            : Call;
      Tol           : Long_Float) return Report;

end Fixture_Replay;
