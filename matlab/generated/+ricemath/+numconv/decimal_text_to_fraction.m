function [frac, err] = decimal_text_to_fraction(text)
%DECIMAL_TEXT_TO_FRACTION Read a decimal text such as 1.50 as an exact fraction.
%   frac = ricemath.numconv.decimal_text_to_fraction(text)
%
%   Inputs (scalars only):
%     text   char row vector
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
        frac = ricemath_numconv_call('decimal_text_to_fraction', text);
    else
        [frac, err] = ricemath_numconv_call('decimal_text_to_fraction', text);
    end
end
