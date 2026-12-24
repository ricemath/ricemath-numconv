with AUnit.Test_Fixtures;

package Docs_Tests is
   type Fixture is new AUnit.Test_Fixtures.Test_Fixture with null record;

   procedure Example_Equals_Doc (T : in out Fixture);
   procedure Every_Function_Documented (T : in out Fixture);
   procedure Alire_Fields (T : in out Fixture);
end Docs_Tests;
