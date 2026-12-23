with AUnit.Test_Fixtures;

package Words_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   procedure Replay_Rows (T : in out Fixture);
   procedure Clean_Spacing (T : in out Fixture);
   procedure Short_Buffers (T : in out Fixture);
end Words_Tests;
