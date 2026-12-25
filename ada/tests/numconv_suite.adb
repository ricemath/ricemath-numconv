with AUnit.Test_Caller;
with Docs_Tests;
with Error_Tests;
with Fixture_Tests;
with Fraction_Tests;
with Parse_Tests;
with Radix_Tests;
with Roman_Tests;
with Words_Tests;

package body Numconv_Suite is

   package Caller is new AUnit.Test_Caller (Error_Tests.Fixture);

   package Fix_Caller is new AUnit.Test_Caller (Fixture_Tests.Fixture);

   package Radix_Caller is new AUnit.Test_Caller (Radix_Tests.Fixture);

   package Parse_Caller is new AUnit.Test_Caller (Parse_Tests.Fixture);

   package Roman_Caller is new AUnit.Test_Caller (Roman_Tests.Fixture);

   package Words_Caller is new AUnit.Test_Caller (Words_Tests.Fixture);

   package Fraction_Caller is new AUnit.Test_Caller (Fraction_Tests.Fixture);

   package Docs_Caller is new AUnit.Test_Caller (Docs_Tests.Fixture);

   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      S : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      S.Add_Test
        (Caller.Create
           ("Version equals Cargo.toml", Error_Tests.Version'Access));
      S.Add_Test
        (Caller.Create ("Invalid_Input text", Error_Tests.Invalid'Access));
      S.Add_Test (Caller.Create ("Length text", Error_Tests.Length'Access));
      S.Add_Test
        (Caller.Create ("Overflow text", Error_Tests.Overflow'Access));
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
           ("Radix fixture replay", Radix_Tests.Replay_Rows'Access));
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
           ("Parse fixture replay", Parse_Tests.Replay_Rows'Access));
      S.Add_Test
        (Parse_Caller.Create ("Parse examples", Parse_Tests.Examples'Access));
      S.Add_Test
        (Parse_Caller.Create
           ("Parse broken rules", Parse_Tests.Broken_Rules'Access));
      S.Add_Test
        (Parse_Caller.Create
           ("Parse signed overflow", Parse_Tests.Signed_Overflow'Access));
      S.Add_Test
        (Roman_Caller.Create
           ("Roman fixture replay", Roman_Tests.Replay_Rows'Access));
      S.Add_Test
        (Roman_Caller.Create
           ("Roman input rules", Roman_Tests.Input_Rules'Access));
      S.Add_Test
        (Roman_Caller.Create
           ("Roman writer errors", Roman_Tests.Writer_Errors'Access));
      S.Add_Test
        (Words_Caller.Create
           ("Words fixture replay", Words_Tests.Replay_Rows'Access));
      S.Add_Test
        (Words_Caller.Create
           ("Words clean spacing", Words_Tests.Clean_Spacing'Access));
      S.Add_Test
        (Words_Caller.Create
           ("Words short buffers", Words_Tests.Short_Buffers'Access));
      S.Add_Test
        (Fraction_Caller.Create
           ("Fraction fixture replay", Fraction_Tests.Replay_Rows'Access));
      S.Add_Test
        (Fraction_Caller.Create
           ("Fraction invalid inputs", Fraction_Tests.Invalid_Inputs'Access));
      S.Add_Test
        (Fraction_Caller.Create
           ("Fraction examples", Fraction_Tests.Examples'Access));
      S.Add_Test
        (Docs_Caller.Create
           ("Example equals document", Docs_Tests.Example_Equals_Doc'Access));
      S.Add_Test
        (Docs_Caller.Create
           ("Every function documented",
            Docs_Tests.Every_Function_Documented'Access));
      S.Add_Test
        (Docs_Caller.Create ("Alire fields", Docs_Tests.Alire_Fields'Access));
      return S;
   end Suite;

end Numconv_Suite;
