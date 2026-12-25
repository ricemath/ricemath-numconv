function [value, err] = decimal_digits_needed(den)
%DECIMAL_DIGITS_NEEDED Count the decimal places that the fraction needs.
%   value = ricemath.numconv.decimal_digits_needed(den)
%
%   Inputs (scalars only):
%     den    whole number, not negative (double or digit text)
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
        value = ricemath_numconv_call('decimal_digits_needed', den);
    else
        [value, err] = ricemath_numconv_call('decimal_digits_needed', den);
    end
end
