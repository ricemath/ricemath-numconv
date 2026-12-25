function [dec, err] = fraction_to_decimal_text(num, den, digits, rounding)
%FRACTION_TO_DECIMAL_TEXT Write a fraction as decimal text.
%   dec = ricemath.numconv.fraction_to_decimal_text(num, den, digits, rounding)
%
%   Inputs (scalars only):
%     num    whole number (double up to 2^53, or digit text)
%     den    whole number, not negative (double or digit text)
%     digits whole number, the decimal places
%     rounding 0, 1, 2 or the text half-even, half-up, toward-zero
%
%   Outputs:
%     dec    struct with the fields text (char) and exact (logical)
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
        dec = ricemath_numconv_call('fraction_to_decimal_text', num, den, digits, rounding);
    else
        [dec, err] = ricemath_numconv_call('fraction_to_decimal_text', num, den, digits, rounding);
    end
end
