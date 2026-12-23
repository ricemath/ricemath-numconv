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

void R_init_rmathnumconv(DllInfo *dll);
void R_init_rmathnumconv(DllInfo *dll)
{
    static const R_CallMethodDef methods[] = {
        {"convert", (DL_FUNC)(void (*)(void))&convert, 3},
        {NULL, NULL, 0}
    };
    R_registerRoutines(dll, NULL, methods, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
    R_forceSymbols(dll, TRUE);
}
