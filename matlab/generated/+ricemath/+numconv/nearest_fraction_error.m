function [value, err] = nearest_fraction_error(x, den)
%NEAREST_FRACTION_ERROR Give the error of the nearest fraction of a given denominator.
%   value = ricemath.numconv.nearest_fraction_error(x, den)
%
%   Inputs (scalars only):
%     x      real double scalar
%     den    whole number from 1 (double or digit text)
%
%   Outputs:
%     value  double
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
        value = ricemath_numconv_call('nearest_fraction_error', x, den);
    else
        [value, err] = ricemath_numconv_call('nearest_fraction_error', x, den);
    end
end
