function [frac, err] = parse_fraction(text)
%PARSE_FRACTION Read a fraction such as 37/16 or a mixed number such as 2 5/16.
%   frac = ricemath.numconv.parse_fraction(text)
%
%   Inputs (scalars only):
%     text   char row vector
%
%   Outputs:
%     frac   struct with the fields num and den (decimal digit text)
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
        frac = ricemath_numconv_call('parse_fraction', text);
    else
        [frac, err] = ricemath_numconv_call('parse_fraction', text);
    end
end
