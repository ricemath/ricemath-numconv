with AUnit.Test_Caller;
with Error_Tests;

package body Numconv_Suite is

   package Caller is new AUnit.Test_Caller (Error_Tests.Fixture);

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      S : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      S.Add_Test
        (Caller.Create ("Version equals Cargo.toml", Error_Tests.Version'Access));
      S.Add_Test
        (Caller.Create ("Invalid_Input text", Error_Tests.Invalid'Access));
      S.Add_Test (Caller.Create ("Length text", Error_Tests.Length'Access));
      S.Add_Test (Caller.Create ("Overflow text", Error_Tests.Overflow'Access));
      S.Add_Test (Caller.Create ("Write text", Error_Tests.Write'Access));
      return S;
   end Suite;

end Numconv_Suite;
