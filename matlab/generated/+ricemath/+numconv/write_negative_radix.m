function text = write_negative_radix(value, base)
%WRITE_NEGATIVE_RADIX Write a whole number in a negative base.
%   text = ricemath.numconv.write_negative_radix(value, base)
%
%   Inputs:
%     value  whole number: double up to 2^53, or decimal digit text for any value
%     base   whole number from 0 to 4294967295 (double)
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

    text = ricemath_numconv_call('write_negative_radix', value, base);
end
