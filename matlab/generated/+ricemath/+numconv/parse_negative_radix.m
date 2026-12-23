function [value, err] = parse_negative_radix(text, base)
%PARSE_NEGATIVE_RADIX Read a whole number written in a negative base.
%   value = ricemath.numconv.parse_negative_radix(text, base)
%
%   Inputs:
%     text   char row vector, or cell array of char row vectors
%     base   whole number from 0 to 4294967295 (double)
%   Arrays and scalars broadcast. The shape of the array input is kept.
%
%   Outputs:
%     value  decimal digit text (cell array of it for an array input)
%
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
        value = ricemath_numconv_call('parse_negative_radix', text, base);
    else
        [value, err] = ricemath_numconv_call('parse_negative_radix', text, base);
    end
end
