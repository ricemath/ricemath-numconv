function varargout = ricemath_numconv_call(name, varargin)
    % RICEMATH_NUMCONV_CALL Call one function of the C library through the MEX gateway.
    %   result = ricemath_numconv_call(name, arg1, arg2, ...)
    %
    %   The wrappers of the package ricemath.numconv call this function. It converts each
    %   numeric or logical input to double (the crate has no single precision form) and
    %   leaves char and cell inputs as they are. All numeric work is done by the C library.
    %
    %   Errors:
    %     ricemath:numconv:<kind> with the detail text of the C library.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    args = varargin;
    for k = 1:numel(args)
        if isnumeric(args{k}) || islogical(args{k})
            args{k} = double(args{k});
        end
    end
    varargout{1} = ricemath_numconv_mex(name, args{:});
end
