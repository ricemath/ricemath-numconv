with AUnit.Test_Caller;
with Error_Tests;
with Fixture_Tests;
with Parse_Tests;
with Radix_Tests;

package body Numconv_Suite is

   package Caller is new AUnit.Test_Caller (Error_Tests.Fixture);

   package Fix_Caller is new AUnit.Test_Caller (Fixture_Tests.Fixture);

   package Radix_Caller is new AUnit.Test_Caller (Radix_Tests.Fixture);

   package Parse_Caller is new AUnit.Test_Caller (Parse_Tests.Fixture);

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
      S.Add_Test
        (Fix_Caller.Create
           ("Fixture row counts", Fixture_Tests.Row_Counts'Access));
      S.Add_Test
        (Fix_Caller.Create
           ("Bad row names the line", Fixture_Tests.Bad_Row'Access));
      S.Add_Test
        (Fix_Caller.Create
           ("Replay rules", Fixture_Tests.Replay_Rules'Access));
      S.Add_Test
        (Fix_Caller.Create
           ("Relative error", Fixture_Tests.Rel_Error_Rules'Access));
      S.Add_Test
        (Radix_Caller.Create
           ("Radix fixture replay", Radix_Tests.Fixture_Replay'Access));
      S.Add_Test
        (Radix_Caller.Create
           ("Radix round trip", Radix_Tests.Round_Trip'Access));
      S.Add_Test
        (Radix_Caller.Create
           ("Radix invalid inputs", Radix_Tests.Invalid_Inputs'Access));
      S.Add_Test
        (Radix_Caller.Create
           ("Radix short buffers", Radix_Tests.Short_Buffers'Access));
      S.Add_Test
        (Radix_Caller.Create
           ("Radix overflow bounds", Radix_Tests.Overflow_Bounds'Access));
      S.Add_Test
        (Parse_Caller.Create
           ("Parse fixture replay", Parse_Tests.Fixture_Replay'Access));
      S.Add_Test
        (Parse_Caller.Create ("Parse examples", Parse_Tests.Examples'Access));
      S.Add_Test
        (Parse_Caller.Create
           ("Parse broken rules", Parse_Tests.Broken_Rules'Access));
      S.Add_Test
        (Parse_Caller.Create
           ("Parse signed overflow", Parse_Tests.Signed_Overflow'Access));
      return S;
   end Suite;

end Numconv_Suite;
