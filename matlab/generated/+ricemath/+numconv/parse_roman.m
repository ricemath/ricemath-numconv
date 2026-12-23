function value = parse_roman(text)
%PARSE_ROMAN Read a Roman numeral.
%   value = ricemath.numconv.parse_roman(text)
%
%   Inputs:
%     text   char row vector, or cell array of char row vectors
%   Arrays and scalars broadcast. The shape of the array input is kept.
%
%   Outputs:
%     value  double
%
%   Errors:
%     ricemath:numconv:<kind> with the detail text of the C library;
%     kind is invalid, length, overflow, null or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    value = ricemath_numconv_call('parse_roman', text);
end
