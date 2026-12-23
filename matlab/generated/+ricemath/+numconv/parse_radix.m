function value = parse_radix(text, base)
%PARSE_RADIX Read a whole number written in a base from 2 to 36.
%   value = ricemath.numconv.parse_radix(text, base)
%
%   Inputs:
%     text   char row vector, or cell array of char row vectors
%     base   whole number from 0 to 4294967295 (double)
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

    value = ricemath_numconv_call('parse_radix', text, base);
end
