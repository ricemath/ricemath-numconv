function [parts, err] = nearest_fraction_of(x, den)
%NEAREST_FRACTION_OF Split a number into a whole part and a fraction of a given denominator.
%   parts = ricemath.numconv.nearest_fraction_of(x, den)
%
%   Inputs (scalars only):
%     x      real double scalar
%     den    whole number from 1 (double or digit text)
%
%   Outputs:
%     parts  struct with the fields whole, num and den (decimal digit text)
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
        parts = ricemath_numconv_call('nearest_fraction_of', x, den);
    else
        [parts, err] = ricemath_numconv_call('nearest_fraction_of', x, den);
    end
end
