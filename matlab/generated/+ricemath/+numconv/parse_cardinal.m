function value = parse_cardinal(text)
%PARSE_CARDINAL Read English cardinal words.
%   value = ricemath.numconv.parse_cardinal(text)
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

    value = ricemath_numconv_call('parse_cardinal', text);
end
