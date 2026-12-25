function [frac, err] = best_fraction_exact(num, den, max_den)
%BEST_FRACTION_EXACT Reduce an exact fraction to a denominator up to a limit.
%   frac = ricemath.numconv.best_fraction_exact(num, den, max_den)
%
%   Inputs (scalars only):
%     num    whole number (double up to 2^53, or digit text)
%     den    whole number, not negative (double or digit text)
%     max_den whole number from 1 (double or digit text)
%
%   Outputs:
%     frac   struct with the fields num and den (decimal digit text)
%     err    [] on success, or a struct (two-output form only)
%
%   Errors:
%     One output: ricemath:numconv:<kind> with the detail text of the C library;
%     kind is invalid, length, overflow, null or internal.
%     Two outputs: no error is thrown for a C status; result is [] and err holds
%     status, kind_name, message and the detail field (argument).
%
%   Copyright (c) 2026 Kevin J. Rice

    if nargout < 2
        frac = ricemath_numconv_call('best_fraction_exact', num, den, max_den);
    else
        [frac, err] = ricemath_numconv_call('best_fraction_exact', num, den, max_den);
    end
end
