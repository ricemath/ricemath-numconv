with AUnit.Test_Fixtures;

package Error_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   procedure Version (T : in out Fixture);
   procedure Invalid (T : in out Fixture);
   procedure Length (T : in out Fixture);
   procedure Overflow (T : in out Fixture);
   procedure Write (T : in out Fixture);
end Error_Tests;
