"""Number text conversions through the bundled C library.

Integer values are dimensionless. Bases are integer radices, with no units.
All invalid inputs raise NumconvError; overflow raises NumconvOverflowError.
"""

from __future__ import annotations

import ctypes as _ct
from fractions import Fraction as _Fraction
from importlib import import_module as _import_module
from pathlib import Path as _Path
from typing import TYPE_CHECKING
from typing import NoReturn as _NoReturn
from typing import Protocol as _Protocol
from typing import cast as _cast

if TYPE_CHECKING:
    from collections.abc import Sequence as _Sequence

__all__ = [
    "NumconvError",
    "NumconvOverflowError",
    "best_fraction",
    "best_fraction_exact",
    "best_fraction_text",
    "decimal_digits_needed",
    "decimal_text_to_fraction",
    "float_to_fraction_exact",
    "fraction_to_decimal_text",
    "is_terminating_decimal",
    "nearest_fraction_error",
    "nearest_fraction_of",
    "parse_balanced_ternary",
    "parse_cardinal",
    "parse_fraction",
    "parse_negative_radix",
    "parse_radix",
    "parse_roman",
    "write_balanced_ternary",
    "write_cardinal",
    "write_feet_inches",
    "write_fraction",
    "write_mixed",
    "write_negative_radix",
    "write_ordinal",
    "write_ordinal_number",
    "write_radix",
    "write_roman",
]


class NumconvError(ValueError):
    """A conversion error with its kind, argument name and reason."""

    def __init__(self, kind: str, name: str, reason: str) -> None:
        """Set the error fields and readable message."""
        self.kind = kind
        self.name = name
        self.reason = reason
        super().__init__(f"{name}: {reason}")


class NumconvOverflowError(NumconvError, OverflowError):
    """A conversion value or result does not fit its Rust integer type."""


class _I128(_ct.Structure):
    _fields_ = [("high", _ct.c_int64), ("low", _ct.c_uint64)]
    high: int
    low: int


class _U128(_ct.Structure):
    _fields_ = [("high", _ct.c_uint64), ("low", _ct.c_uint64)]


class _Detail(_ct.Structure):
    _fields_ = [
        ("kind", _ct.c_int32),
        ("argument", _ct.c_void_p),
        ("argument_len", _ct.c_size_t),
        ("reason", _ct.c_void_p),
        ("reason_len", _ct.c_size_t),
        ("expected", _ct.c_size_t),
        ("found", _ct.c_size_t),
    ]
    kind: int
    argument: int
    argument_len: int
    reason: int
    reason_len: int


# Load only the library next to this module, never an ambient search-path library.
_directory = _Path(__file__).resolve().parent
_candidates = tuple(_directory.glob("*ricemath_numconv_capi.*"))
if len(_candidates) != 1:
    _message = "pyrmathnumconv needs its bundled C shared library; install a wheel"
    raise ImportError(_message)
_lib = _ct.CDLL(str(_candidates[0]))


class _NativeFunction(_Protocol):
    def __call__(self, *args: object) -> int:
        """Call a bound C conversion with its declared ABI types."""
        ...


def _bind(name: str, args: _Sequence[type]) -> _NativeFunction:
    prototype = _ct.CFUNCTYPE(_ct.c_int32, *args, _ct.POINTER(_Detail))
    return _cast("_NativeFunction", prototype(("rm_numconv_" + name, _lib)))


_write_tail: list[type] = [_ct.c_void_p, _ct.c_size_t, _ct.POINTER(_ct.c_size_t)]
_functions = {}
for _name, _value_type, _base in (
    ("write_roman", _ct.c_uint16, False),
    ("write_cardinal", _I128, False),
    ("write_ordinal", _U128, False),
    ("write_ordinal_number", _U128, False),
    ("write_radix", _I128, True),
    ("write_negative_radix", _I128, True),
    ("write_balanced_ternary", _I128, False),
):
    _functions[_name] = _bind(
        _name,
        [_value_type, *([_ct.c_uint32] if _base else []), *_write_tail],
    )
for _name, _base in (
    ("parse_roman", False),
    ("parse_cardinal", False),
    ("parse_radix", True),
    ("parse_negative_radix", True),
    ("parse_balanced_ternary", False),
):
    _functions[_name] = _bind(
        _name,
        [
            _ct.c_void_p,
            _ct.c_size_t,
            *([_ct.c_uint32] if _base else []),
            _ct.POINTER(_ct.c_uint16 if _name == "parse_roman" else _I128),
        ],
    )


def _check(status: int, detail: _Detail) -> None:
    if status:
        name = _ct.string_at(detail.argument, detail.argument_len).decode("utf-8")
        reason = _ct.string_at(detail.reason, detail.reason_len).decode("utf-8")
        kind = {1: "invalid", 2: "length", 3: "overflow", 4: "null", 5: "internal"}[status]
        error = NumconvOverflowError if status == 3 else NumconvError
        raise error(kind, name, reason)


def _integer(value: int, low: int, high: int, name: str = "value") -> int:
    if not isinstance(value, int):
        reason = "must be an integer"
        msg = "invalid"
        raise NumconvError(msg, name, reason)
    if not low <= value <= high:
        reason = "value does not fit"
        msg = "overflow"
        raise NumconvOverflowError(msg, name, reason)
    return value


def _signed(value: int) -> _I128:
    value = _integer(value, -(1 << 127), (1 << 127) - 1)
    return _I128(value >> 64, value & ((1 << 64) - 1))


def _unsigned(value: int) -> _U128:
    value = _integer(value, 0, (1 << 128) - 1)
    return _U128(value >> 64, value & ((1 << 64) - 1))


def _base_arg(base: int) -> int:
    if not isinstance(base, int) or not 2 <= base <= 36:
        reason = "must be an integer from 2 to 36"
        msg = "invalid"
        raise NumconvError(msg, "base", reason)
    return base


def _write(name: str, *args: float | _I128 | _U128) -> str:
    function = _functions[name]
    needed = _ct.c_size_t()
    detail = _Detail()
    _check(function(*args, None, 0, _ct.byref(needed), _ct.byref(detail)), detail)
    buffer = _ct.create_string_buffer(needed.value)
    _check(function(*args, buffer, len(buffer), _ct.byref(needed), _ct.byref(detail)), detail)
    return buffer.raw[: needed.value].decode("utf-8")


def _parse(name: str, text: str, *args: int) -> int:
    if not isinstance(text, str):
        reason = "must be a string"
        msg = "invalid"
        raise NumconvError(msg, "text", reason)
    try:
        encoded = text.encode("utf-8")
    except UnicodeEncodeError as error:
        reason = "must contain UTF-8 text"
        msg = "invalid"
        raise NumconvError(msg, "text", reason) from error
    detail = _Detail()
    if name == "parse_roman":
        small = _ct.c_uint16()
        _check(_functions[name](encoded, len(encoded), _ct.byref(small), _ct.byref(detail)), detail)
        return small.value
    value = _I128()
    _check(
        _functions[name](encoded, len(encoded), *args, _ct.byref(value), _ct.byref(detail)), detail
    )
    return (value.high << 64) | value.low


def write_roman(value: int) -> str:
    """Write the Roman numeral of a dimensionless integer from 1 to 3999.

    Raise NumconvError for an invalid value.
    >>> write_roman(value=1994)
    'MCMXCIV'
    """
    if not isinstance(value, int) or not 1 <= value <= 3999:
        reason = "must be from 1 to 3999"
        msg = "invalid"
        raise NumconvError(msg, "value", reason)
    return _write("write_roman", value)


def parse_roman(text: str) -> int:
    """Read a strict Roman numeral as a dimensionless integer.

    Raise NumconvError for invalid text.
    >>> parse_roman(text='MCMXCIV')
    1994
    """
    return _parse("parse_roman", text)


def write_cardinal(value: int) -> str:
    """Write the English cardinal name of a dimensionless signed 128-bit integer.

    Raise NumconvOverflowError if value does not fit; NumconvError for a wrong type.
    >>> write_cardinal(value=-21)
    'minus twenty-one'
    """
    return _write("write_cardinal", _signed(value))


def write_ordinal(value: int) -> str:
    """Write the English ordinal name of a dimensionless unsigned 128-bit integer.

    Raise NumconvOverflowError if value does not fit; NumconvError for a wrong type.
    >>> write_ordinal(value=21)
    'twenty-first'
    """
    return _write("write_ordinal", _unsigned(value))


def write_ordinal_number(value: int) -> str:
    """Write ordinal digits of a dimensionless unsigned 128-bit integer.

    Raise NumconvOverflowError if value does not fit; NumconvError for a wrong type.
    >>> write_ordinal_number(value=21)
    '21st'
    """
    return _write("write_ordinal_number", _unsigned(value))


def parse_cardinal(text: str) -> int:
    """Read an exact English cardinal name as a dimensionless signed 128-bit integer.

    Raise NumconvError for invalid text, NumconvOverflowError for overflow.
    >>> parse_cardinal(text='minus twenty-one')
    -21
    """
    return _parse("parse_cardinal", text)


def write_radix(value: int, base: int) -> str:
    """Write a dimensionless signed 128-bit integer in base 2 to 36 (no units).

    Raise NumconvError for invalid input, NumconvOverflowError for overflow.
    >>> write_radix(value=255, base=16)
    'ff'
    """
    return _write("write_radix", _signed(value), _base_arg(base))


def parse_radix(text: str, base: int) -> int:
    """Read base 2 to 36 digits (no units) as a signed 128-bit integer.

    Raise NumconvError for invalid input, NumconvOverflowError for overflow.
    >>> parse_radix(text='ff', base=16)
    255
    """
    return _parse("parse_radix", text, _base_arg(base))


def write_negative_radix(value: int, base: int) -> str:
    """Write a dimensionless signed 128-bit integer in base -base, of size 2 to 36.

    Raise NumconvError for invalid input, NumconvOverflowError for overflow.
    >>> write_negative_radix(value=-1, base=2)
    '11'
    """
    return _write("write_negative_radix", _signed(value), _base_arg(base))


def parse_negative_radix(text: str, base: int) -> int:
    """Read digits in base -base, of size 2 to 36, as a dimensionless integer.

    Raise NumconvError for invalid input, NumconvOverflowError for overflow.
    >>> parse_negative_radix(text='11', base=2)
    -1
    """
    return _parse("parse_negative_radix", text, _base_arg(base))


def write_balanced_ternary(value: int) -> str:
    """Write a dimensionless signed 128-bit integer with the digits -, 0 and +.

    Raise NumconvError for invalid input, NumconvOverflowError for overflow.
    >>> write_balanced_ternary(value=2)
    '+-'
    """
    return _write("write_balanced_ternary", _signed(value))


def parse_balanced_ternary(text: str) -> int:
    """Read balanced ternary digits -, 0 and + as a dimensionless integer.

    Raise NumconvError for invalid text, NumconvOverflowError for overflow.
    >>> parse_balanced_ternary(text='+-')
    2
    """
    return _parse("parse_balanced_ternary", text)


# Fractions. A fraction crosses the C boundary as a signed 128-bit num and an unsigned
# 128-bit den (two 64-bit halves each). The largest num is 2**127 - 1 and the
# largest den is 2**128 - 1; a larger value raises NumconvOverflowError.
_I_PTR = _ct.POINTER(_I128)
_U_PTR = _ct.POINTER(_U128)
_text_head: list[type] = [_ct.c_void_p, _ct.c_size_t]
_pair_tail: list[type] = [_I_PTR, _U_PTR]
_text_tail: list[type] = [_ct.c_void_p, _ct.c_size_t, _ct.POINTER(_ct.c_size_t)]
_fraction_signatures: list[tuple[str, list[type]]] = [
    ("decimal_text_to_fraction", [*_text_head, *_pair_tail]),
    ("float_to_fraction_exact", [_ct.c_double, *_pair_tail]),
    ("best_fraction", [_ct.c_double, _ct.c_uint64, *_pair_tail]),
    ("best_fraction_exact", [_I128, _U128, _ct.c_uint64, *_pair_tail]),
    ("best_fraction_text", [*_text_head, _ct.c_uint64, *_pair_tail]),
    ("nearest_fraction_of", [_ct.c_double, _ct.c_uint64, _I_PTR, *_pair_tail]),
    ("nearest_fraction_error", [_ct.c_double, _ct.c_uint64, _ct.POINTER(_ct.c_double)]),
    ("write_mixed", [_I128, _U128, *_text_tail]),
    ("write_fraction", [_I128, _U128, *_text_tail]),
    ("parse_fraction", [*_text_head, *_pair_tail]),
    ("is_terminating_decimal", [_U128, _ct.POINTER(_ct.c_uint8)]),
    ("decimal_digits_needed", [_U128, _ct.POINTER(_ct.c_uint32)]),
    (
        "fraction_to_decimal_text",
        [_I128, _U128, _ct.c_uint32, _ct.c_uint32, *_text_tail, _ct.POINTER(_ct.c_uint8)],
    ),
    ("write_feet_inches", [_ct.c_double, _ct.c_uint64, *_text_tail]),
]
for _name, _arguments in _fraction_signatures:
    _functions[_name] = _bind(_name, _arguments)

_ROUNDING = {"half-even": 0, "half-up": 1, "toward-zero": 2}


def _bad(name: str, reason: str) -> _NoReturn:
    kind = "invalid"
    raise NumconvError(kind, name, reason)


def _number(value: float, name: str) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        _bad(name, "must be a number")
    try:
        return float(value)
    except OverflowError:
        _bad(name, "must be a finite number")


def _limit(value: int, name: str) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        _bad(name, "must be an integer")
    if not 1 <= value < (1 << 64):
        _bad(name, "must be from 1 to 2**64 - 1")
    return value


def _utf8(text: str) -> bytes:
    if not isinstance(text, str):
        reason = "must be a string"
        _bad("text", reason)
    try:
        return text.encode("utf-8")
    except UnicodeEncodeError:
        reason = "must contain UTF-8 text"
        _bad("text", reason)


def _fraction(function: _NativeFunction, *args: object) -> _Fraction:
    num, den, detail = _I128(), _U128(), _Detail()
    _check(function(*args, _ct.byref(num), _ct.byref(den), _ct.byref(detail)), detail)
    return _Fraction((num.high << 64) | num.low, (den.high << 64) | den.low)


def decimal_text_to_fraction(text: str) -> _Fraction:
    """Read decimal text (for example '1.50') as an exact fraction in lowest terms.

    Raise NumconvError for invalid text, NumconvOverflowError if the result does not fit.
    >>> decimal_text_to_fraction(text='0.125')
    Fraction(1, 8)
    """
    data = _utf8(text)
    return _fraction(_functions["decimal_text_to_fraction"], data, len(data))


def float_to_fraction_exact(x: float) -> _Fraction:
    """Give the exact value of a double as a fraction in lowest terms.

    Raise NumconvError if x is not finite, NumconvOverflowError if the result does not fit.
    >>> float_to_fraction_exact(x=0.5)
    Fraction(1, 2)
    """
    return _fraction(_functions["float_to_fraction_exact"], _number(x, "x"))


def best_fraction(x: float, max_denominator: int) -> _Fraction:
    """Give the fraction nearest to a double with a den up to max_denominator.

    Raise NumconvError for invalid input, NumconvOverflowError if x is too small or large.
    >>> best_fraction(x=3.141592653589793, max_denominator=10)
    Fraction(22, 7)
    """
    return _fraction(
        _functions["best_fraction"], _number(x, "x"), _limit(max_denominator, "max_denominator")
    )


def best_fraction_exact(num: int, den: int, max_denominator: int) -> _Fraction:
    """Give the fraction nearest to num/den with a den up to the limit.

    Raise NumconvError for invalid input, NumconvOverflowError if a value does not fit.
    >>> best_fraction_exact(num=333, den=1000, max_denominator=10)
    Fraction(1, 3)
    """
    return _fraction(
        _functions["best_fraction_exact"],
        _signed(num),
        _unsigned(den),
        _limit(max_denominator, "max_denominator"),
    )


def best_fraction_text(text: str, max_denominator: int) -> _Fraction:
    """Give the fraction nearest to a decimal text with a den up to max_denominator.

    Raise NumconvError for invalid input, NumconvOverflowError if a value does not fit.
    >>> best_fraction_text(text='0.333', max_denominator=10)
    Fraction(1, 3)
    """
    data = _utf8(text)
    return _fraction(
        _functions["best_fraction_text"],
        data,
        len(data),
        _limit(max_denominator, "max_denominator"),
    )


def nearest_fraction_of(x: float, denominator: int) -> tuple[int, int, int]:
    """Give (whole, num, den) of the nearest fraction with this denominator.

    The num has the sign of x, and the result is not reduced.
    >>> nearest_fraction_of(x=2.3, denominator=16)
    (2, 5, 16)
    """
    whole, num, den_out, detail = _I128(), _I128(), _U128(), _Detail()
    status = _functions["nearest_fraction_of"](
        _number(x, "x"),
        _limit(denominator, "denominator"),
        _ct.byref(whole),
        _ct.byref(num),
        _ct.byref(den_out),
        _ct.byref(detail),
    )
    _check(status, detail)
    return (
        (whole.high << 64) | whole.low,
        (num.high << 64) | num.low,
        (den_out.high << 64) | den_out.low,
    )


def nearest_fraction_error(x: float, denominator: int) -> float:
    """Give the nearest fraction minus x, in the unit of x, for this denominator.

    Raise NumconvError for invalid input.
    >>> round(nearest_fraction_error(x=2.3, denominator=16), 4)
    -0.0125
    """
    out, detail = _ct.c_double(), _Detail()
    status = _functions["nearest_fraction_error"](
        _number(x, "x"), _limit(denominator, "denominator"), _ct.byref(out), _ct.byref(detail)
    )
    _check(status, detail)
    return out.value


def write_mixed(num: int, den: int) -> str:
    """Write num/den as a mixed number in lowest terms.

    Raise NumconvError for a zero den, NumconvOverflowError if a value does not fit.
    >>> write_mixed(num=3473, den=26)
    '133 15/26'
    """
    return _write("write_mixed", _signed(num), _unsigned(den))


def write_fraction(num: int, den: int) -> str:
    """Write num/den as a fraction in lowest terms.

    Raise NumconvError for a zero den, NumconvOverflowError if a value does not fit.
    >>> write_fraction(num=74, den=32)
    '37/16'
    """
    return _write("write_fraction", _signed(num), _unsigned(den))


def parse_fraction(text: str) -> _Fraction:
    """Read '37/16', '2 5/16' or an integer as a fraction in lowest terms.

    Raise NumconvError for invalid text, NumconvOverflowError if a value does not fit.
    >>> parse_fraction(text='2 5/16')
    Fraction(37, 16)
    """
    data = _utf8(text)
    return _fraction(_functions["parse_fraction"], data, len(data))


def is_terminating_decimal(den: int) -> bool:
    """Tell whether 1/den has a decimal expansion that ends.

    >>> is_terminating_decimal(den=8)
    True
    """
    out, detail = _ct.c_uint8(), _Detail()
    status = _functions["is_terminating_decimal"](_unsigned(den), _ct.byref(out), _ct.byref(detail))
    _check(status, detail)
    return out.value == 1


def decimal_digits_needed(den: int) -> int:
    """Give the decimal places that 1/den needs.

    Raise NumconvError if the expansion does not end.
    >>> decimal_digits_needed(den=8)
    3
    """
    out, detail = _ct.c_uint32(), _Detail()
    status = _functions["decimal_digits_needed"](_unsigned(den), _ct.byref(out), _ct.byref(detail))
    _check(status, detail)
    return out.value


def fraction_to_decimal_text(
    num: int, den: int, digits: int, rounding: str = "half-even"
) -> tuple[str, bool]:
    """Write num/den with `digits` places; also tell if no digit was lost.

    The rounding is 'half-even', 'half-up' or 'toward-zero'. Raise NumconvError for invalid
    input, NumconvOverflowError if a value does not fit.
    >>> fraction_to_decimal_text(num=2, den=3, digits=2)
    ('0.67', False)
    """
    if rounding not in _ROUNDING:
        reason = "must be half-even, half-up or toward-zero"
        _bad("rounding", reason)
    if isinstance(digits, bool) or not isinstance(digits, int) or not 0 <= digits < (1 << 32):
        reason = "must be an integer from 0 to 100"
        _bad("digits", reason)
    args = (_signed(num), _unsigned(den), digits, _ROUNDING[rounding])
    function = _functions["fraction_to_decimal_text"]
    needed, exact, detail = _ct.c_size_t(), _ct.c_uint8(), _Detail()
    status = function(*args, None, 0, _ct.byref(needed), _ct.byref(exact), _ct.byref(detail))
    _check(status, detail)
    buffer = _ct.create_string_buffer(needed.value)
    status = function(
        *args, buffer, len(buffer), _ct.byref(needed), _ct.byref(exact), _ct.byref(detail)
    )
    _check(status, detail)
    return buffer.raw[: needed.value].decode("utf-8"), exact.value == 1


def write_feet_inches(total_inches: float, denominator: int) -> str:
    """Write inches as feet, inches and a fraction, for example 5' 3 7/16".

    The input is in inches and the fraction rounds to 1/den of an inch.
    Raise NumconvError for invalid input.
    >>> print(write_feet_inches(total_inches=63.44, denominator=16))
    5' 3 7/16"
    """
    return _write(
        "write_feet_inches",
        _number(total_inches, "total_inches"),
        _limit(denominator, "denominator"),
    )


# Preserve the original float path and install the generated public signatures.
_number_forms = _import_module("._number_forms", __name__)
_plain_functions = {}
for _name, _function in _number_forms.EXPORTS.items():
    _plain_functions[_name] = globals()[_name]
    _function.__module__ = __name__
    globals()[_name] = _function
