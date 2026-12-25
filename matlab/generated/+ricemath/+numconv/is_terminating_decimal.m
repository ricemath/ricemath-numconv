function [value, err] = is_terminating_decimal(den)
%IS_TERMINATING_DECIMAL Tell if 1/den has a finite decimal form.
%   value = ricemath.numconv.is_terminating_decimal(den)
%
%   Inputs (scalars only):
%     den    whole number, not negative (double or digit text)
%
%   Outputs:
%     value  logical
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
        value = ricemath_numconv_call('is_terminating_decimal', den);
    else
        [value, err] = ricemath_numconv_call('is_terminating_decimal', den);
    end
end
