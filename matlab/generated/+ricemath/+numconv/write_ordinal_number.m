function [text, err] = write_ordinal_number(value)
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
        text = ricemath_numconv_call('write_ordinal_number', value);
    else
        [text, err] = ricemath_numconv_call('write_ordinal_number', value);
    end
end
