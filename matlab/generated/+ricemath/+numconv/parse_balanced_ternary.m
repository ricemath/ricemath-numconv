function [value, err] = parse_balanced_ternary(text)
%PARSE_BALANCED_TERNARY Read a whole number written in balanced ternary.
%   value = ricemath.numconv.parse_balanced_ternary(text)
%
%   Inputs:
%     text   char row vector, or cell array of char row vectors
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
        value = ricemath_numconv_call('parse_balanced_ternary', text);
    else
        [value, err] = ricemath_numconv_call('parse_balanced_ternary', text);
    end
end
