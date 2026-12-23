function text = write_cardinal(value)
%WRITE_CARDINAL Write a whole number in English cardinal words.
%   text = ricemath.numconv.write_cardinal(value)
%
%   Inputs:
%     value  whole number: double up to 2^53, or decimal digit text for any value
%   Arrays and scalars broadcast. The shape of the array input is kept.
%
%   Outputs:
%     text   char row vector (cell array of them for an array input)
%
%   Errors:
%     ricemath:numconv:<kind> with the detail text of the C library;
%     kind is invalid, length, overflow, null or internal.
%
%   Copyright (c) 2026 Kevin J. Rice

    text = ricemath_numconv_call('write_cardinal', value);
end
