function test_errors()
    % TEST_ERRORS Tests of the one-output and the two-output error forms.
    %   Run with test('test_errors') or through run_tests.
    %
    %   The fixtures hold one error kind: invalid, with the detail field text (a parser
    %   given text that is not a number). The gateway raises overflow for a number that does
    %   not fit the C type, so that kind is tested too.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    disp('use test(''test_errors'')');
end

%!error <ricemath:numconv:invalid> ricemath.numconv.parse_roman('IIII');

%!test
%! % one-output form throws with the identifier of the kind
%! try
%!   ricemath.numconv.parse_cardinal('');
%!   error('no error thrown');
%! catch caught
%!   assert(caught.identifier, 'ricemath:numconv:invalid');
%! end

%!test
%! % two-output form: no throw, result empty, err has the detail field text
%! [r, err] = ricemath.numconv.parse_roman('IIII');
%! assert(isempty(r));
%! assert(err.status, 1);
%! assert(err.kind_name, 'invalid');
%! assert(err.argument, 'text');

%!test
%! % two-output form on a second parser
%! [r, err] = ricemath.numconv.parse_cardinal('');
%! assert(isempty(r));
%! assert(err.status, 1);
%! assert(err.kind_name, 'invalid');
%! assert(err.argument, 'text');

%!test
%! % invalid argument of a writer: the detail field names the argument
%! [r, err] = ricemath.numconv.write_radix(5, 1);
%! assert(isempty(r));
%! assert(err.kind_name, 'invalid');
%! assert(err.argument, 'base');

%!test
%! % overflow kind in both forms
%! [r, err] = ricemath.numconv.write_roman(70000);
%! assert(isempty(r));
%! assert(err.status, 3);
%! assert(err.kind_name, 'overflow');
%! try
%!   ricemath.numconv.write_roman(70000);
%!   error('no error thrown');
%! catch caught
%!   assert(caught.identifier, 'ricemath:numconv:overflow');
%! end

%!test
%! % success in the two-output form: err is empty
%! [r, err] = ricemath.numconv.write_roman(4);
%! assert(r, 'IV');
%! assert(isempty(err));
