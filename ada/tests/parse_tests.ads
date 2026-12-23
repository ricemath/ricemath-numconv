with AUnit.Test_Fixtures;

package Parse_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   --  The f32 replay does not apply: this function uses no floats.
   procedure Fixture_Replay (T : in out Fixture);
   procedure Examples (T : in out Fixture);
   procedure Broken_Rules (T : in out Fixture);
   procedure Signed_Overflow (T : in out Fixture);
end Parse_Tests;
