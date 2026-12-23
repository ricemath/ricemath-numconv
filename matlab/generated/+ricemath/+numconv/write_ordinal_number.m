function text = write_ordinal_number(value)
%WRITE_ORDINAL_NUMBER Write a whole number as digits with an ordinal suffix.
%   text = ricemath.numconv.write_ordinal_number(value)
%
%   Inputs:
%     value  whole number, not negative: double up to 2^53, or decimal digit text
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

    text = ricemath_numconv_call('write_ordinal_number', value);
end
