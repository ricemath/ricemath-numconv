with AUnit.Test_Fixtures;

package Roman_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   procedure Replay_Rows (T : in out Fixture);
   procedure Input_Rules (T : in out Fixture);
   procedure Writer_Errors (T : in out Fixture);
end Roman_Tests;
