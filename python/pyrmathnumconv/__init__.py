"""Number text conversions through the bundled C library.

Integer values are dimensionless. Bases are integer radices, with no units.
All invalid inputs raise NumconvError; overflow raises NumconvOverflowError.
"""

from __future__ import annotations

import ctypes as _ct
from pathlib import Path as _Path
from typing import Protocol as _Protocol
from typing import cast as _cast

__all__ = [
    "NumconvError",
    "NumconvOverflowError",
    "parse_balanced_ternary",
    "parse_cardinal",
    "parse_negative_radix",
    "parse_radix",
    "parse_roman",
    "write_balanced_ternary",
    "write_cardinal",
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
    argtypes: list[type]
    restype: type

    def __call__(self, *args: object) -> int:
        """Call a bound C conversion with its declared ABI types."""
        ...


def _bind(name: str, args: list[type]) -> _NativeFunction:
    function = _cast("_NativeFunction", getattr(_lib, "rm_numconv_" + name))
    function.argtypes = [*args, _ct.POINTER(_Detail)]
    function.restype = _ct.c_int32
    return function


_write_tail = [_ct.c_void_p, _ct.c_size_t, _ct.POINTER(_ct.c_size_t)]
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
        [_value_type] + ([_ct.c_uint32] if _base else []) + _write_tail,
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
        [_ct.c_void_p, _ct.c_size_t]
        + ([_ct.c_uint32] if _base else [])
        + [_ct.POINTER(_ct.c_uint16 if _name == "parse_roman" else _I128)],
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


def _write(name: str, *args: int | _I128 | _U128) -> str:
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
