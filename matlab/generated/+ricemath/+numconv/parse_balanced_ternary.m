function value = parse_balanced_ternary(text)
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
%   Errors:
%     ricemath:numconv:<kind> with the detail text of the C library;
%     kind is invalid, length, overflow, null or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    value = ricemath_numconv_call('parse_balanced_ternary', text);
end
