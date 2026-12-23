function varargout = ricemath_numconv_call(name, varargin)
    % RICEMATH_NUMCONV_CALL Call one function of the C library through the MEX gateway.
    %   result = ricemath_numconv_call(name, arg1, arg2, ...)
    %   [result, err] = ricemath_numconv_call(name, arg1, arg2, ...)
    %
    %   The wrappers of the package ricemath.numconv call this function. It converts each
    %   numeric or logical input to double (the crate has no single precision form) and
    %   leaves char and cell inputs as they are. All numeric work is done by the C library.
    %
    %   Errors:
    %     One output: ricemath:numconv:<kind> with the detail text of the C library.
    %     Two outputs: no error for a C status. result is [] and err is a struct with the
    %     fields status, kind_name, message and, when the C library sets it, argument.
    %     err is [] on success.
    %
    %   Copyright (c) 2026 Kevin J. Rice

    args = varargin;
    for k = 1:numel(args)
        if isnumeric(args{k}) || islogical(args{k})
            args{k} = double(args{k});
        end
    end
    if nargout < 2
        varargout{1} = ricemath_numconv_mex(name, args{:});
        return
    end
    try
        varargout{1} = ricemath_numconv_mex(name, args{:});
        varargout{2} = [];
    catch caught
        kind = regexp(caught.identifier, '^ricemath:numconv:(\w+)$', 'tokens', 'once');
        if isempty(kind)
            rethrow(caught);
        end
        varargout{1} = [];
        varargout{2} = error_struct(kind{1}, caught.message);
    end
end

function err = error_struct(kind_name, message)
    % ERROR_STRUCT Build the err struct from the kind and the text of the C library.
    kinds = {'invalid', 'length', 'overflow', 'null', 'internal'};
    status = find(strcmp(kinds, kind_name));
    if isempty(status)
        status = 5;
    end
    err = struct('status', status, 'kind_name', kind_name, 'message', message);
    detail = regexp(message, '\(argument ([^)]+)\)\s*$', 'tokens', 'once');
    if ~isempty(detail)
        err.argument = detail{1};
    end
end
