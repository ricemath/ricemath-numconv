with AUnit.Test_Fixtures;

package Fixture_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   procedure Row_Counts (T : in out Fixture);
   procedure Bad_Row (T : in out Fixture);
   procedure Replay_Rules (T : in out Fixture);
   procedure Rel_Error_Rules (T : in out Fixture);
end Fixture_Tests;
