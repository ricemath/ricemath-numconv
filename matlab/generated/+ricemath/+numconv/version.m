function value = version()
%VERSION Version of the C library that the gateway was generated for.
%   value = ricemath.numconv.version()
%
%   Outputs:
%     value  char row vector
%
%   Copyright (c) 2026 Kevin J. Rice

    value = ricemath_numconv_call('version');
end
