with AUnit.Test_Fixtures;

package Radix_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   --  The f32 replay does not apply: these functions use no floats.
   procedure Fixture_Replay (T : in out Fixture);
   procedure Round_Trip (T : in out Fixture);
   procedure Invalid_Inputs (T : in out Fixture);
   procedure Short_Buffers (T : in out Fixture);
   procedure Overflow_Bounds (T : in out Fixture);
end Radix_Tests;
