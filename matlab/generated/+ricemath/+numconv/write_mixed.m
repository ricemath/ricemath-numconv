function [text, err] = write_mixed(num, den)
%WRITE_MIXED Write a fraction as a mixed number such as 133 15/26.
%   text = ricemath.numconv.write_mixed(num, den)
%
%   Inputs:
%     num    whole number: double up to 2^53, or decimal digit text for any value
%     den    whole number, not negative: double up to 2^53, or decimal digit text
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
        text = ricemath_numconv_call('write_mixed', num, den);
    else
        [text, err] = ricemath_numconv_call('write_mixed', num, den);
    end
end
