function test_part1()
    % TEST_PART1 Tests of the MEX gateway and the wrappers (part 1).
    %   Run with test('test_part1') or through run_tests.
    %
    %   The expected bytes below come from one run of the Rust core: 1994 in Roman numerals,
    %   255 read from "ff" in base 16 (as decimal digit text), and 8 in balanced ternary.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    disp('use test(''test_part1'')');
end

%!test
%! % write_roman (module roman): bytes of "MCMXCIV"
%! text = ricemath.numconv.write_roman(1994);
%! assert(typecast(uint8(text), 'uint8'), uint8([77 67 77 88 67 73 86]));

%!test
%! % parse_radix (module radix): 255 as bytes of "255"
%! text = ricemath.numconv.parse_radix('ff', 16);
%! assert(typecast(uint8(text), 'uint8'), uint8([50 53 53]));

%!test
%! % write_balanced_ternary: bytes of "+0-"
%! text = ricemath.numconv.write_balanced_ternary(8);
%! assert(typecast(uint8(text), 'uint8'), uint8([43 48 45]));

%!test
%! % the largest and the smallest 128-bit values go in and out as decimal digit text
%! big = '170141183460469231731687303715884105727';
%! small = '-170141183460469231731687303715884105728';
%! assert(ricemath.numconv.write_radix(big, 16), '7fffffffffffffffffffffffffffffff');
%! text = ricemath.numconv.write_cardinal(small);
%! assert(ricemath.numconv.parse_cardinal(text), small);

%!test
%! % broadcast keeps the shape of the array input
%! out = ricemath.numconv.write_radix([1 2 3; 4 5 6], 2);
%! assert(iscell(out));
%! assert(size(out), [2 3]);
%! assert(out{2, 3}, '110');
%! out = ricemath.numconv.write_radix(255, [2; 16]);
%! assert(size(out), [2 1]);
%! assert(out, {'11111111'; 'ff'});
%! assert(ricemath.numconv.parse_roman({'IV', 'XL'; 'MM', 'I'}), [4 40; 2000 1]);

%!test
%! % integer and logical classes are converted to double
%! assert(ricemath.numconv.write_roman(int16(14)), 'XIV');
%! assert(ricemath.numconv.write_roman(single(9)), 'IX');

%!test
%! % an invalid input throws the identifier of its kind with the detail text
%! try
%!   ricemath.numconv.write_roman(0);
%!   error('no error');
%! catch err
%!   assert(err.identifier, 'ricemath:numconv:invalid');
%!   assert(! isempty(strfind(err.message, 'write_roman')));
%! end

%!test
%! % a number that does not fit its C type is an overflow, never rounded
%! try
%!   ricemath.numconv.write_roman(70000);
%!   error('no error');
%! catch err
%!   assert(err.identifier, 'ricemath:numconv:overflow');
%! end
%! try
%!   ricemath.numconv.write_cardinal(2.5);
%!   error('no error');
%! catch err
%!   assert(err.identifier, 'ricemath:numconv:invalid');
%! end

%!test
%! % empty input gives an empty result of the same shape
%! assert(size(ricemath.numconv.write_roman(zeros(0, 3))), [0 3]);

%!test
%! % the version equals the version in Cargo.toml
%! text = fileread('Cargo.toml');
%! tok = regexp(text, '^version\s*=\s*"([^"]+)"', 'tokens', 'lineanchors', 'once');
%! assert(ricemath.numconv.version(), tok{1});

%!test
%! % every function of the generator list has a wrapper, and the gateway lists the same names
%! names = {'write_roman', 'write_cardinal', 'write_ordinal', 'write_ordinal_number', ...
%!          'write_radix', 'write_negative_radix', 'write_balanced_ternary', ...
%!          'parse_roman', 'parse_cardinal', 'parse_radix', 'parse_negative_radix', ...
%!          'parse_balanced_ternary', 'write_mixed', 'write_fraction'};
%! assert(numel(names), 14);
%! listed = ricemath_numconv_mex('functions');
%! hand = {'decimal_text_to_fraction', 'float_to_fraction_exact', 'best_fraction', ...
%!         'best_fraction_exact', 'best_fraction_text', 'nearest_fraction_of', ...
%!         'nearest_fraction_error', 'parse_fraction', 'is_terminating_decimal', ...
%!         'decimal_digits_needed', 'fraction_to_decimal_text', 'write_feet_inches'};
%! assert(sort(listed(:))', sort([names, hand]));
%! for k = 1:numel(names)
%!   assert(exist(['ricemath.numconv.' names{k}]) > 0 || ...
%!          ! isempty(which(['ricemath.numconv.' names{k}])));
%! end
%! [status, out] = system('python3 -I tools/matlab/gen_mex.py --list');
%! assert(status, 0);
%! assert(sort(strsplit(strtrim(out), "\n")), sort(names));

%!test
%! % write_mixed replays tests/fixtures/fraction.tsv; a zero denominator is rejected
%! rows = strsplit(fileread(fullfile(pwd(), 'tests', 'fixtures', 'fraction.tsv')), "\n");
%! count = 0;
%! for k = 1:numel(rows)
%!   cols = strsplit(rows{k}, "\t", 'CollapseDelimiters', false);
%!   if numel(cols) >= 4 && strcmp(cols{1}, 'write_mixed')
%!     nd = strsplit(cols{2}, ';');
%!     assert(ricemath.numconv.write_mixed(nd{1}, nd{2}), cols{4});
%!     count = count + 1;
%!   end
%! end
%! assert(count > 0);
%! assert(ricemath.numconv.write_fraction(37, 16), '37/16');
%! [text, err] = ricemath.numconv.write_mixed(1, 0);
%! assert(isempty(text));
%! assert(err.status, 1);
