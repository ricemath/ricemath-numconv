with AUnit.Test_Fixtures;

package Fraction_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   procedure Replay_Rows (T : in out Fixture);
   procedure Invalid_Inputs (T : in out Fixture);
   procedure Examples (T : in out Fixture);
end Fraction_Tests;
