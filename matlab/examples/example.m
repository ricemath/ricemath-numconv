% EXAMPLE Typical calls of ricemath.numconv and one error in the two-output form.
%   Run it with the folders matlab/src, matlab/generated and the MEX file on the path.
%
%   Copyright (c) 2026 Kevin J. Rice

fprintf('roman: %s\n', ricemath.numconv.write_roman(1994));
fprintf('cardinal: %s\n', ricemath.numconv.write_cardinal(-121));
fprintf('radix: %s\n', ricemath.numconv.write_radix(255, 16));
fprintf('parsed: %.12g\n', ricemath.numconv.parse_roman('MCMXCIV'));
fprintf('ternary: %s\n', ricemath.numconv.write_balanced_ternary(8));
[value, err] = ricemath.numconv.parse_roman('IIII');
fprintf('empty: %d\n', isempty(value));
fprintf('error: status %d, kind %s, argument %s\n', err.status, err.kind_name, err.argument);
