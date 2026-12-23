function [text, err] = write_cardinal(value)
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
        text = ricemath_numconv_call('write_cardinal', value);
    else
        [text, err] = ricemath_numconv_call('write_cardinal', value);
    end
end
