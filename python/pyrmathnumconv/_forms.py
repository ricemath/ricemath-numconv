"""Shared scalar dispatch for the generated number forms."""

from __future__ import annotations

import ctypes as ct
import sys
from fractions import Fraction
from typing import TYPE_CHECKING, cast

if TYPE_CHECKING:
    from collections.abc import Callable
    from typing import SupportsFloat

from ._binding import (
    _I128,
    _I_PTR,
    _U128,
    _U_PTR,
    _bad,
    _bind,
    _check,
    _Detail,
    _fraction,
    _integer,
    _limit,
    best_fraction,
    float_to_fraction_exact,
    nearest_fraction_error,
    nearest_fraction_of,
)

_plain: dict[str, Callable[..., object]] = {
    "float_to_fraction_exact": float_to_fraction_exact,
    "best_fraction": best_fraction,
    "nearest_fraction_of": nearest_fraction_of,
    "nearest_fraction_error": nearest_fraction_error,
}


class _Ratio(ct.Structure):
    _fields_ = [("num", ct.c_int64), ("den", ct.c_int64)]
    num: int
    den: int


def _ratio_input(value: int | Fraction) -> _Ratio:
    fraction = Fraction(value)
    low, high = -(1 << 63), (1 << 63) - 1
    return _Ratio(
        _integer(fraction.numerator, low, high, "x"),
        _integer(fraction.denominator, 1, high, "x"),
    )


def _native(name: str, shape: str, form: str) -> Callable[..., int]:
    """Bind the selected C form with its exact input and output layout."""
    scalar = ct.c_float if form == "f32" else _Ratio
    inputs: list[type] = [scalar]
    if name != "float_to_fraction_exact":
        inputs.append(ct.c_uint64)
    outputs: dict[str, list[type]] = {
        "pair": [_I_PTR, _U_PTR],
        "mixed": [_I_PTR, _I_PTR, _U_PTR],
        "real": [ct.POINTER(ct.c_float)],
    }
    inputs.extend(outputs[shape] if form == "f32" else [ct.POINTER(_Ratio)])
    return cast("Callable[..., int]", _bind(name + "_" + form, inputs))


def dispatch(
    name: str, shape: str, value: object, tail: tuple[int, ...], forms: list[str]
) -> object:
    """Choose float, ratio or binary32 without importing NumPy."""
    if isinstance(value, bool):
        _bad("x", "must not be bool")
    if isinstance(value, float):
        return _plain[name](value, *tail)
    argument_name = "max_denominator" if name == "best_fraction" else "denominator"
    limits = tuple(_limit(v, argument_name) for v in tail)
    if isinstance(value, (int, Fraction)):
        form = "integer" if isinstance(value, int) else "ratio"
        if form not in forms:
            _bad("x", "this form is absent from the register")
        argument, out, detail = _ratio_input(value), _Ratio(), _Detail()
        function = _native(name, shape, "ratio")
        _check(function(argument, *limits, ct.byref(out), ct.byref(detail)), detail)
        return Fraction(out.num, out.den)
    numpy = sys.modules.get("numpy")
    scalar = getattr(numpy, "float32", None)
    if "f32" not in forms or scalar is None or not isinstance(value, scalar):
        _bad("x", "must be float, int, Fraction or numpy.float32")
    function = _native(name, shape, "f32")
    return _binary32(function, shape, value, limits)


def _binary32(
    function: Callable[..., int], shape: str, value: object, limits: tuple[int, ...]
) -> object:
    """Read scalar binary32 results with the existing Python result shape."""
    argument = float(cast("SupportsFloat", value))
    if shape == "pair":
        return cast("object", _fraction(function, argument, *limits))
    detail = _Detail()
    if shape == "real":
        real = ct.c_float()
        _check(function(argument, *limits, ct.byref(real), ct.byref(detail)), detail)
        return real.value
    whole, num, den = _I128(), _I128(), _U128()
    status = function(
        argument, *limits, ct.byref(whole), ct.byref(num), ct.byref(den), ct.byref(detail)
    )
    _check(status, detail)
    return (whole.high << 64) | whole.low, (num.high << 64) | num.low, (den.high << 64) | den.low
