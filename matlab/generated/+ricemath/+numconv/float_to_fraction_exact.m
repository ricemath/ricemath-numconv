function [frac, err] = float_to_fraction_exact(x)
%FLOAT_TO_FRACTION_EXACT Write a double as the exact fraction of its bits.
%   frac = ricemath.numconv.float_to_fraction_exact(x)
%
%   Inputs (scalars only):
%     x      real double scalar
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
        frac = ricemath_numconv_call('float_to_fraction_exact', x);
    else
        [frac, err] = ricemath_numconv_call('float_to_fraction_exact', x);
    end
end
