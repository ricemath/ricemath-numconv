function [text, err] = write_feet_inches(inches, den)
%WRITE_FEET_INCHES Write inches as feet, inches and a fraction such as 5' 3 7/16".
%   text = ricemath.numconv.write_feet_inches(inches, den)
%
%   Inputs (scalars only):
%     inches real double scalar
%     den    whole number from 1 (double or digit text)
%
%   Outputs:
%     text   char row vector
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
        text = ricemath_numconv_call('write_feet_inches', inches, den);
    else
        [text, err] = ricemath_numconv_call('write_feet_inches', inches, den);
    end
end
