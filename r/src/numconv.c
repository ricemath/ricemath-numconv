#define R_NO_REMAP
#include <R.h>
#include <Rinternals.h>
#include <R_ext/Rdynload.h>
#include <stdint.h>
#include <string.h>
#include "ricemath_numconv.h"

/* Preserve the C status, argument and reason in a catchable R error. */
static void check(int32_t status, const RmDetail *detail)
{
    static const char *const kinds[] = {
        "ok", "invalid", "length", "overflow", "null", "internal"
    };
    if (status != RM_NUMCONV_OK) {
        const char *kind = status > 0 && status < 6 ? kinds[status] : "internal";
        Rf_error("%s (%d): %.*s: %.*s", kind, (int)status,
                 (int)detail->argument_len, (const char *)detail->argument,
                 (int)detail->reason_len, (const char *)detail->reason);
    }
}

/* Four base-2^32 limbs permit checked decimal input without compiler extensions. */
static RmU128 unsigned_value(const char *text)
{
    uint32_t limbs[4] = {0, 0, 0, 0};
    const unsigned char *cursor = (const unsigned char *)text;
    if (*cursor == '\0') Rf_error("invalid: value: expected decimal digits");
    for (; *cursor != '\0'; ++cursor) {
        if (*cursor < '0' || *cursor > '9')
            Rf_error("invalid: value: expected unsigned decimal digits");
        uint64_t carry = (uint64_t)(*cursor - '0');
        for (size_t i = 0; i < 4; ++i) {
            uint64_t next = (uint64_t)limbs[i] * 10 + carry;
            limbs[i] = (uint32_t)next;
            carry = next >> 32;
        }
        if (carry != 0) Rf_error("overflow: value: exceeds unsigned 128-bit range");
    }
    RmU128 value = {
        ((uint64_t)limbs[3] << 32) | limbs[2],
        ((uint64_t)limbs[1] << 32) | limbs[0]
    };
    return value;
}

static int32_t write_value(int id, RmI128 value, RmU128 positive, uint32_t base,
                           uint8_t *out, size_t size, size_t *needed, RmDetail *detail)
{
    switch (id) {
    case 0: return rm_numconv_write_roman((uint16_t)positive.low, out, size, needed, detail);
    case 1: return rm_numconv_write_cardinal(value, out, size, needed, detail);
    case 2: return rm_numconv_write_ordinal(positive, out, size, needed, detail);
    case 3: return rm_numconv_write_ordinal_number(positive, out, size, needed, detail);
    case 4: return rm_numconv_write_radix(value, base, out, size, needed, detail);
    case 5: return rm_numconv_write_negative_radix(value, base, out, size, needed, detail);
    case 6: return rm_numconv_write_balanced_ternary(value, out, size, needed, detail);
    default: Rf_error("invalid: function");
    }
    return RM_NUMCONV_INTERNAL;
}

static SEXP parse_value(int id, const uint8_t *text, size_t length, uint32_t base)
{
    RmDetail detail = {0};
    RmI128 value = {0, 0};
    int32_t status;
    if (id == 7) {
        uint16_t roman = 0;
        check(rm_numconv_parse_roman(text, length, &roman, &detail), &detail);
        return Rf_ScalarInteger((int)roman);
    }
    switch (id) {
    case 8: status = rm_numconv_parse_cardinal(text, length, &value, &detail); break;
    case 9: status = rm_numconv_parse_radix(text, length, base, &value, &detail); break;
    case 10: status = rm_numconv_parse_negative_radix(text, length, base, &value, &detail); break;
    case 11: status = rm_numconv_parse_balanced_ternary(text, length, &value, &detail); break;
    default: Rf_error("invalid: function"); return R_NilValue;
    }
    check(status, &detail);
    uint8_t out[40];
    size_t needed = 0;
    check(rm_numconv_write_radix(value, 10, out, sizeof(out), &needed, &detail), &detail);
    return Rf_ScalarString(Rf_mkCharLenCE((const char *)out, (int)needed, CE_UTF8));
}

/* Only this registered entry point accepts R objects. Validate before access. */
static SEXP convert(SEXP operation, SEXP input, SEXP radix)
{
    if (TYPEOF(operation) != INTSXP || XLENGTH(operation) != 1 ||
        INTEGER(operation)[0] < 0 || INTEGER(operation)[0] > 11)
        Rf_error("invalid: function");
    if (TYPEOF(input) != STRSXP || XLENGTH(input) != 1 || STRING_ELT(input, 0) == NA_STRING)
        Rf_error("invalid: text: expected one string");
    if (TYPEOF(radix) != INTSXP || XLENGTH(radix) != 1 || INTEGER(radix)[0] < 2 ||
        INTEGER(radix)[0] > 36) Rf_error("invalid: base: expected 2 to 36");
    int id = INTEGER(operation)[0];
    uint32_t base = (uint32_t)INTEGER(radix)[0];
    const char *text = Rf_translateCharUTF8(STRING_ELT(input, 0));
    size_t length = strlen(text);
    if (id >= 7) return parse_value(id, (const uint8_t *)text, length, base);
    RmDetail detail = {0};
    RmI128 value = {0, 0};
    RmU128 positive = {0, 0};
    if (id == 0 || id == 2 || id == 3) {
        positive = unsigned_value(text);
        if (id == 0 && (positive.high != 0 || positive.low > UINT16_MAX))
            Rf_error("invalid: value: exceeds unsigned 16-bit range");
    } else {
        check(rm_numconv_parse_radix((const uint8_t *)text, length, 10, &value, &detail), &detail);
    }
    size_t needed = 0;
    check(write_value(id, value, positive, base, NULL, 0, &needed, &detail), &detail);
    uint8_t *out = (uint8_t *)R_alloc(needed, 1);
    check(write_value(id, value, positive, base, out, needed, &needed, &detail), &detail);
    return Rf_ScalarString(Rf_mkCharLenCE((const char *)out, (int)needed, CE_UTF8));
}

/* Signed 128-bit value from decimal text: the C parser checks the range. */
static RmI128 signed_value(const char *text)
{
    RmDetail detail = {0};
    RmI128 value = {0, 0};
    check(rm_numconv_parse_radix((const uint8_t *)text, strlen(text), 10, &value, &detail), &detail);
    return value;
}

/* A decimal text of 64 bits or less, with no sign. */
static uint64_t u64_value(const char *text)
{
    uint64_t value = 0;
    const unsigned char *cursor = (const unsigned char *)text;
    if (*cursor == '\0') Rf_error("invalid: value: expected decimal digits");
    for (; *cursor != '\0'; ++cursor) {
        if (*cursor < '0' || *cursor > '9')
            Rf_error("invalid: value: expected unsigned decimal digits");
        uint64_t digit = (uint64_t)(*cursor - '0');
        if (value > (UINT64_MAX - digit) / 10)
            Rf_error("overflow: value: exceeds unsigned 64-bit range");
        value = value * 10 + digit;
    }
    return value;
}

/* Unsigned decimal text of a 128-bit value, by division of four base-2^32 limbs. */
static SEXP u128_text(RmU128 value)
{
    uint32_t limbs[4] = {
        (uint32_t)value.low, (uint32_t)(value.low >> 32),
        (uint32_t)value.high, (uint32_t)(value.high >> 32)
    };
    char digits[48];
    size_t count = 0;
    int more = 1;
    while (more) {
        uint64_t rest = 0;
        more = 0;
        for (size_t i = 4; i > 0; --i) {
            uint64_t current = (rest << 32) | limbs[i - 1];
            limbs[i - 1] = (uint32_t)(current / 10);
            rest = current % 10;
            if (limbs[i - 1] != 0) more = 1;
        }
        digits[count++] = (char)('0' + (int)rest);
    }
    char text[48];
    for (size_t i = 0; i < count; ++i) text[i] = digits[count - 1 - i];
    return Rf_ScalarString(Rf_mkCharLenCE(text, (int)count, CE_UTF8));
}

static SEXP i128_text(RmI128 value)
{
    RmDetail detail = {0};
    uint8_t out[48];
    size_t needed = 0;
    check(rm_numconv_write_radix(value, 10, out, sizeof(out), &needed, &detail), &detail);
    return Rf_ScalarString(Rf_mkCharLenCE((const char *)out, (int)needed, CE_UTF8));
}

/* A named pair of strings: numerator and denominator. */
static SEXP fraction_result(RmI128 num, RmU128 den)
{
    SEXP result = PROTECT(Rf_allocVector(STRSXP, 2));
    SET_STRING_ELT(result, 0, STRING_ELT(PROTECT(i128_text(num)), 0));
    SET_STRING_ELT(result, 1, STRING_ELT(PROTECT(u128_text(den)), 0));
    UNPROTECT(3);
    return result;
}

static const char *one_string(SEXP value, const char *name)
{
    if (TYPEOF(value) != STRSXP || XLENGTH(value) != 1 || STRING_ELT(value, 0) == NA_STRING)
        Rf_error("invalid: %s: expected one string", name);
    return Rf_translateCharUTF8(STRING_ELT(value, 0));
}

static double one_double(SEXP value)
{
    if (TYPEOF(value) != REALSXP || XLENGTH(value) != 1)
        Rf_error("invalid: x: expected one number");
    return REAL(value)[0];
}

/* Text writers call the C function twice: once for the size, once for the bytes. */
typedef int32_t (*TextWriter)(const void *state, uint8_t *out, size_t size, size_t *needed, RmDetail *detail);

typedef struct FractionText {
    RmI128 num;
    RmU128 den;
    uint32_t digits;
    uint32_t rounding;
    uint8_t *exact;
    double inches;
    uint64_t denominator;
} FractionText;

static int32_t write_mixed_call(const void *state, uint8_t *out, size_t size, size_t *needed, RmDetail *detail)
{
    const FractionText *f = (const FractionText *)state;
    return rm_numconv_write_mixed(f->num, f->den, out, size, needed, detail);
}

static int32_t write_fraction_call(const void *state, uint8_t *out, size_t size, size_t *needed, RmDetail *detail)
{
    const FractionText *f = (const FractionText *)state;
    return rm_numconv_write_fraction(f->num, f->den, out, size, needed, detail);
}

static int32_t decimal_call(const void *state, uint8_t *out, size_t size, size_t *needed, RmDetail *detail)
{
    const FractionText *f = (const FractionText *)state;
    return rm_numconv_fraction_to_decimal_text(f->num, f->den, f->digits, f->rounding, out, size, needed,
                                               f->exact, detail);
}

static int32_t feet_call(const void *state, uint8_t *out, size_t size, size_t *needed, RmDetail *detail)
{
    const FractionText *f = (const FractionText *)state;
    return rm_numconv_write_feet_inches(f->inches, f->denominator, out, size, needed, detail);
}

static SEXP text_of(TextWriter call, const FractionText *state)
{
    RmDetail detail = {0};
    size_t needed = 0;
    check(call(state, NULL, 0, &needed, &detail), &detail);
    uint8_t *out = (uint8_t *)R_alloc(needed + 1, 1);
    check(call(state, out, needed, &needed, &detail), &detail);
    return Rf_ScalarString(Rf_mkCharLenCE((const char *)out, (int)needed, CE_UTF8));
}

static SEXP text_pair(SEXP text, int exact)
{
    SEXP result = PROTECT(Rf_allocVector(STRSXP, 2));
    SET_STRING_ELT(result, 0, STRING_ELT(text, 0));
    SET_STRING_ELT(result, 1, Rf_mkChar(exact ? "exact" : "inexact"));
    UNPROTECT(1);
    return result;
}

static SEXP fraction_parts(double x, uint64_t denominator)
{
    RmDetail detail = {0};
    RmI128 whole = {0, 0};
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    check(rm_numconv_nearest_fraction_of(x, denominator, &whole, &num, &den, &detail), &detail);
    SEXP result = PROTECT(Rf_allocVector(STRSXP, 3));
    SET_STRING_ELT(result, 0, STRING_ELT(PROTECT(i128_text(whole)), 0));
    SET_STRING_ELT(result, 1, STRING_ELT(PROTECT(i128_text(num)), 0));
    SET_STRING_ELT(result, 2, STRING_ELT(PROTECT(u128_text(den)), 0));
    UNPROTECT(4);
    return result;
}

static SEXP fraction_scalar(int id, const char *a, const char *b, double x, const char *c, int mode)
{
    RmDetail detail = {0};
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    FractionText state = {{0, 0}, {0, 0}, 0, 0, NULL, 0.0, 0};
    uint8_t exact = 0;
    state.exact = &exact;
    switch (id) {
    case 0:
        check(rm_numconv_decimal_text_to_fraction((const uint8_t *)a, strlen(a), &num, &den, &detail), &detail);
        return fraction_result(num, den);
    case 1:
        check(rm_numconv_float_to_fraction_exact(x, &num, &den, &detail), &detail);
        return fraction_result(num, den);
    case 2:
        check(rm_numconv_best_fraction(x, u64_value(c), &num, &den, &detail), &detail);
        return fraction_result(num, den);
    case 3:
        check(rm_numconv_best_fraction_exact(signed_value(a), unsigned_value(b), u64_value(c), &num, &den,
                                             &detail), &detail);
        return fraction_result(num, den);
    case 4:
        check(rm_numconv_best_fraction_text((const uint8_t *)a, strlen(a), u64_value(c), &num, &den, &detail),
              &detail);
        return fraction_result(num, den);
    case 5: return fraction_parts(x, u64_value(c));
    case 6: {
        double out = 0.0;
        check(rm_numconv_nearest_fraction_error(x, u64_value(c), &out, &detail), &detail);
        return Rf_ScalarReal(out);
    }
    case 7:
        state.num = signed_value(a);
        state.den = unsigned_value(b);
        return text_of(write_mixed_call, &state);
    case 8:
        state.num = signed_value(a);
        state.den = unsigned_value(b);
        return text_of(write_fraction_call, &state);
    case 9:
        check(rm_numconv_parse_fraction((const uint8_t *)a, strlen(a), &num, &den, &detail), &detail);
        return fraction_result(num, den);
    case 10: {
        uint8_t out = 0;
        check(rm_numconv_is_terminating_decimal(unsigned_value(b), &out, &detail), &detail);
        return Rf_ScalarLogical(out != 0);
    }
    case 11: {
        uint32_t out = 0;
        check(rm_numconv_decimal_digits_needed(unsigned_value(b), &out, &detail), &detail);
        return Rf_ScalarInteger((int)out);
    }
    case 12: {
        uint64_t digits = u64_value(c);
        if (digits > UINT32_MAX) Rf_error("overflow: digits: exceeds unsigned 32-bit range");
        state.num = signed_value(a);
        state.den = unsigned_value(b);
        state.digits = (uint32_t)digits;
        state.rounding = (uint32_t)mode;
        SEXP text = PROTECT(text_of(decimal_call, &state));
        SEXP result = text_pair(text, exact != 0);
        UNPROTECT(1);
        return result;
    }
    case 13:
        state.inches = x;
        state.denominator = u64_value(c);
        return text_of(feet_call, &state);
    default: Rf_error("invalid: function");
    }
    return R_NilValue;
}

/* Only this registered entry point accepts R objects. Validate before access. */
static SEXP fraction(SEXP operation, SEXP first, SEXP second, SEXP x, SEXP third, SEXP mode)
{
    if (TYPEOF(operation) != INTSXP || XLENGTH(operation) != 1 ||
        INTEGER(operation)[0] < 0 || INTEGER(operation)[0] > 13)
        Rf_error("invalid: function");
    if (TYPEOF(mode) != INTSXP || XLENGTH(mode) != 1)
        Rf_error("invalid: rounding: expected one integer");
    return fraction_scalar(INTEGER(operation)[0], one_string(first, "text"), one_string(second, "denominator"),
                           one_double(x), one_string(third, "limit"), INTEGER(mode)[0]);
}

void R_init_rmathnumconv(DllInfo *dll);
void R_init_rmathnumconv(DllInfo *dll)
{
    static const R_CallMethodDef methods[] = {
        {"convert", (DL_FUNC)(void (*)(void))&convert, 3},
        {"fraction", (DL_FUNC)(void (*)(void))&fraction, 6},
        {NULL, NULL, 0}
    };
    R_registerRoutines(dll, NULL, methods, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
    R_forceSymbols(dll, TRUE);
}
