function test_shapes()
    % TEST_SHAPES Tests of the wrappers that write into a caller buffer (part 2).
    %   Run with test('test_shapes') or through run_tests.
    %
    %   The expected bytes below come from one run of each Rust function for one valid input.
    %   The gateway sizes the buffer with a query call and writes into it once, so the length
    %   error of the C library cannot reach the caller. A bad base throws the invalid identifier.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    disp('use test(''test_shapes'')');
end

%!test
%! % write_radix: 255 in base 16 is "ff"
%! text = ricemath.numconv.write_radix(255, 16);
%! assert(double(text), [102 102]);

%!test
%! % write_radix: -5 in base 2 is "-101"
%! text = ricemath.numconv.write_radix(-5, 2);
%! assert(double(text), [45 49 48 49]);

%!test
%! % write_negative_radix: 6 in base minus 2 is "11010"
%! text = ricemath.numconv.write_negative_radix(6, 2);
%! assert(double(text), [49 49 48 49 48]);

%!test
%! % write_balanced_ternary: 8 is "+0-"
%! text = ricemath.numconv.write_balanced_ternary(8);
%! assert(double(text), [43 48 45]);

%!test
%! % write_cardinal: 21 is "twenty-one"
%! text = ricemath.numconv.write_cardinal(21);
%! assert(double(text), double('twenty-one'));

%!test
%! % write_ordinal: 3 is "third"
%! text = ricemath.numconv.write_ordinal(3);
%! assert(double(text), double('third'));

%!test
%! % write_ordinal_number: 22 is "22nd"
%! text = ricemath.numconv.write_ordinal_number(22);
%! assert(double(text), double('22nd'));

%!error id=ricemath:numconv:invalid ricemath.numconv.write_radix(5, 1)
%!error id=ricemath:numconv:invalid ricemath.numconv.write_negative_radix(5, 37)
