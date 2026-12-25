/* MEX gateway over the ricemath-numconv C library. One translation unit.
 *
 * Call: ricemath_numconv_mex(name, args...), or the commands 'version' and 'functions'.
 * The table of functions is generated from the C header by tools/matlab/gen_mex.py.
 * Arrays broadcast. A 128-bit integer goes in as a double (whole, at most 2^53) or as decimal
 * digit text, and comes out as decimal digit text.
 */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include "mex.h"
#include "ricemath_numconv.h"

enum { MEX_WRITER = 0, MEX_PARSER = 1 };
enum { MEX_NONE = 0, MEX_U16, MEX_U32, MEX_I128, MEX_U128 };
enum { MEX_MAX_EXTRA = 2, MEX_DIGITS = 48, MEX_MESSAGE = 320, MEX_CLAMP = 120 };

#define MEX_MASK32 (0xFFFFFFFFU)
#define MEX_MAX_DOUBLE_INT (9007199254740992.0)

typedef struct MexArg {
    uint64_t small;
    uint64_t high;
    uint64_t low;
} MexArg;

typedef struct MexWide {
    uint32_t w[4];
} MexWide;

typedef int32_t (*MexWriteFn)(const MexArg *, uint8_t *, size_t, size_t *, RmDetail *);
typedef int32_t (*MexParseFn)(const uint8_t *, size_t, const MexArg *, MexArg *, RmDetail *);

typedef struct MexEntry {
    const char *name;
    size_t nargs;
    MexWriteFn write;
    MexParseFn parse;
    int kind;
    int result;
    int types[MEX_MAX_EXTRA];
} MexEntry;

typedef struct MexValue {
    char *text;
    double number;
} MexValue;

typedef struct MexShape {
    const mxArray *model;
    size_t count;
    int array;
} MexShape;

static uint16_t mex_u16(const MexArg *arg) { return (uint16_t)arg->small; }
static uint32_t mex_u32(const MexArg *arg) { return (uint32_t)arg->small; }

static RmI128 mex_i128(const MexArg *arg)
{
    RmI128 value;
    value.high = (int64_t)arg->high;
    value.low = arg->low;
    return value;
}

static RmU128 mex_u128(const MexArg *arg)
{
    RmU128 value;
    value.high = arg->high;
    value.low = arg->low;
    return value;
}

#include "ricemath_numconv_mex_table.h"

static void fail(const char *id, const char *name, const char *text)
{
    mexErrMsgIdAndTxt(id, "%s: %s", name, text);
}

static void raise_status(const char *name, int32_t status, const RmDetail *detail)
{
    static const char *const kinds[] = {"ok", "invalid", "length", "overflow", "null", "internal"};
    const char *kind = "internal";
    char id[64];
    char message[MEX_MESSAGE];
    size_t reason_len = detail->reason_len > MEX_CLAMP ? MEX_CLAMP : detail->reason_len;
    size_t argument_len = detail->argument_len > MEX_CLAMP ? MEX_CLAMP : detail->argument_len;
    if (status >= 1 && status <= 5) {
        kind = kinds[status];
    }
    if (detail->reason == NULL) {
        reason_len = 0;
    }
    if (detail->argument == NULL) {
        argument_len = 0;
    }
    snprintf(id, sizeof id, "ricemath:numconv:%s", kind);
    snprintf(message, sizeof message, "%s: %.*s (argument %.*s)", name, (int)reason_len,
             reason_len > 0 ? (const char *)detail->reason : "", (int)argument_len,
             argument_len > 0 ? (const char *)detail->argument : "");
    mexErrMsgIdAndTxt(id, "%s", message);
}

/* ---- 128-bit integers as four 32-bit limbs, lowest first ---- */

static void wide_negate(MexWide *x)
{
    uint64_t carry = 1;
    for (size_t j = 0; j < 4U; j++) {
        const uint64_t t = (uint64_t)(~x->w[j]) + carry;
        x->w[j] = (uint32_t)(t & MEX_MASK32);
        carry = t >> 32;
    }
}

static int wide_mul10_add(MexWide *x, uint32_t digit)
{
    uint64_t carry = digit;
    for (size_t j = 0; j < 4U; j++) {
        const uint64_t t = ((uint64_t)x->w[j] * 10U) + carry;
        x->w[j] = (uint32_t)(t & MEX_MASK32);
        carry = t >> 32;
    }
    return carry != 0U;
}

/* Returns 0 on success, 1 for a bad character, 2 for a value that is too large. */
static int wide_magnitude(const char *text, size_t length, MexWide *x)
{
    memset(x, 0, sizeof *x);
    if (length == 0U) {
        return 1;
    }
    for (size_t i = 0; i < length; i++) {
        if (text[i] < '0' || text[i] > '9') {
            return 1;
        }
    }
    for (size_t i = 0; i < length; i++) {
        if (wide_mul10_add(x, (uint32_t)(text[i] - '0')) != 0) {
            return 2;
        }
    }
    return 0;
}

static int wide_is_min(const MexWide *x)
{
    return x->w[3] == 0x80000000U && x->w[2] == 0U && x->w[1] == 0U && x->w[0] == 0U;
}

static int wide_from_text(const char *text, size_t length, int is_signed, MexWide *x)
{
    int negative = 0;
    size_t start = 0;
    int status;
    if (is_signed && length > 0U && (text[0] == '-' || text[0] == '+')) {
        negative = text[0] == '-';
        start = 1;
    }
    status = wide_magnitude(text + start, length - start, x);
    if (status != 0) {
        return status;
    }
    if (is_signed && x->w[3] >= 0x80000000U && !(negative && wide_is_min(x))) {
        return 2;
    }
    if (negative) {
        wide_negate(x);
    }
    return 0;
}

static int wide_from_double(double value, int is_signed, MexWide *x)
{
    uint64_t magnitude;
    memset(x, 0, sizeof *x);
    if (!isfinite(value) || floor(value) != value) {
        return 1;
    }
    if ((value < 0.0 && !is_signed) || fabs(value) > MEX_MAX_DOUBLE_INT) {
        return 2;
    }
    magnitude = (uint64_t)fabs(value);
    x->w[0] = (uint32_t)(magnitude & MEX_MASK32);
    x->w[1] = (uint32_t)(magnitude >> 32);
    if (value < 0.0) {
        wide_negate(x);
    }
    return 0;
}

static void wide_to_text(MexWide x, int is_signed, char *buffer)
{
    char digits[MEX_DIGITS];
    size_t position = MEX_DIGITS - 1U;
    const int negative = is_signed && x.w[3] >= 0x80000000U;
    size_t length;
    if (negative) {
        wide_negate(&x);
    }
    digits[position] = '\0';
    do {
        uint64_t rest = 0;
        for (size_t j = 4U; j > 0U; j--) {
            const uint64_t current = (rest << 32) | x.w[j - 1U];
            x.w[j - 1U] = (uint32_t)(current / 10U);
            rest = current % 10U;
        }
        position--;
        digits[position] = (char)('0' + (int)rest);
    } while (x.w[0] != 0U || x.w[1] != 0U || x.w[2] != 0U || x.w[3] != 0U);
    if (negative) {
        position--;
        digits[position] = '-';
    }
    length = MEX_DIGITS - position;
    memcpy(buffer, &digits[position], length);
}

/* ---- argument conversion ---- */

static size_t arg_count(const mxArray *arg)
{
    return mxIsChar(arg) ? 1U : mxGetNumberOfElements(arg);
}

static const mxArray *element_of(const mxArray *arg, size_t k)
{
    if (!mxIsCell(arg)) {
        return arg;
    }
    return mxGetCell(arg, (mwIndex)(arg_count(arg) == 1U ? 0U : k));
}

/* The text of a char row vector, in memory that MATLAB frees. */
static char *text_of(const char *name, const mxArray *element, size_t *length)
{
    size_t count = 0;
    char *buffer;
    if (element == NULL || !mxIsChar(element) || mxGetM(element) > 1U) {
        fail("ricemath:numconv:invalid", name, "text must be a char row vector");
    } else {
        count = mxGetNumberOfElements(element);
    }
    buffer = (char *)mxCalloc(count + 1U, 1U);
    if (count > 0U && mxGetString(element, buffer, (mwSize)(count + 1U)) != 0) {
        fail("ricemath:numconv:invalid", name, "text cannot be read");
    }
    *length = count;
    return buffer;
}

static void number_of(const char *name, const mxArray *element, size_t index, double *value)
{
    if (!mxIsDouble(element) || mxIsComplex(element) || index >= mxGetNumberOfElements(element)) {
        fail("ricemath:numconv:invalid", name, "a number must be a real double");
        return;
    }
    *value = mxGetPr(element)[index];
}

static void report_wide(const char *name, int status)
{
    if (status == 1) {
        fail("ricemath:numconv:invalid", name, "not a whole number or not decimal digits");
    } else if (status == 2) {
        fail("ricemath:numconv:overflow", name, "value out of range (use decimal digit text)");
    }
}

static void convert_small(const char *name, double value, int type, MexArg *out)
{
    const double limit = (type == MEX_U16) ? 65535.0 : 4294967295.0;
    if (!isfinite(value) || floor(value) != value) {
        fail("ricemath:numconv:invalid", name, "not a whole number");
    } else if (value < 0.0 || value > limit) {
        fail("ricemath:numconv:overflow", name, "number out of range");
    } else {
        out->small = (uint64_t)value;
    }
}

static void convert_arg(const char *name, const mxArray *arg, size_t k, int type, MexArg *out)
{
    const mxArray *element = element_of(arg, k);
    const size_t index = (element != arg || arg_count(arg) == 1U) ? 0U : k;
    const int is_signed = type == MEX_I128;
    MexWide wide;
    int status = 0;
    memset(out, 0, sizeof *out);
    memset(&wide, 0, sizeof wide);
    if (element == NULL) {
        fail("ricemath:numconv:invalid", name, "empty argument");
        return;
    }
    if (type == MEX_U16 || type == MEX_U32) {
        double value = 0.0;
        number_of(name, element, index, &value);
        convert_small(name, value, type, out);
        return;
    }
    if (mxIsChar(element)) {
        size_t length = 0;
        const char *text = text_of(name, element, &length);
        status = wide_from_text(text, length, is_signed, &wide);
    } else {
        double value = 0.0;
        number_of(name, element, index, &value);
        status = wide_from_double(value, is_signed, &wide);
    }
    report_wide(name, status);
    out->high = ((uint64_t)wide.w[3] << 32) | wide.w[2];
    out->low = ((uint64_t)wide.w[1] << 32) | wide.w[0];
}

/* ---- evaluation ---- */

static char *write_text(const MexEntry *entry, const MexArg *extra)
{
    RmDetail detail;
    size_t needed = 0;
    size_t size;
    char *buffer;
    int32_t status;
    memset(&detail, 0, sizeof detail);
    status = entry->write(extra, NULL, 0, &needed, &detail);
    if (status != RM_NUMCONV_OK) {
        raise_status(entry->name, status, &detail);
        return NULL;
    }
    size = needed;
    buffer = (char *)mxCalloc(size + 1U, 1U);
    status = entry->write(extra, (uint8_t *)buffer, size, &needed, &detail);
    if (status != RM_NUMCONV_OK) {
        raise_status(entry->name, status, &detail);
    }
    return buffer;
}

static MexValue parse_value(const MexEntry *entry, const mxArray *text_arg, size_t k,
                            const MexArg *extra)
{
    MexValue value = {NULL, 0.0};
    MexArg result = {0, 0, 0};
    RmDetail detail;
    size_t length = 0;
    const char *text = text_of(entry->name, element_of(text_arg, k), &length);
    int32_t status;
    memset(&detail, 0, sizeof detail);
    status = entry->parse((const uint8_t *)text, length, extra, &result, &detail);
    if (status != RM_NUMCONV_OK) {
        raise_status(entry->name, status, &detail);
        return value;
    }
    if (entry->result == MEX_I128 || entry->result == MEX_U128) {
        MexWide wide;
        wide.w[0] = (uint32_t)(result.low & MEX_MASK32);
        wide.w[1] = (uint32_t)(result.low >> 32);
        wide.w[2] = (uint32_t)(result.high & MEX_MASK32);
        wide.w[3] = (uint32_t)(result.high >> 32);
        value.text = (char *)mxCalloc(MEX_DIGITS, 1U);
        wide_to_text(wide, entry->result == MEX_I128, value.text);
    } else {
        value.number = (double)result.small;
    }
    return value;
}

static MexValue evaluate(const MexEntry *entry, const mxArray *const *args, size_t k)
{
    MexArg extra[MEX_MAX_EXTRA] = {{0, 0, 0}, {0, 0, 0}};
    const size_t first = (entry->kind == MEX_PARSER) ? 1U : 0U;
    MexValue value = {NULL, 0.0};
    for (size_t j = 0; j < entry->nargs; j++) {
        convert_arg(entry->name, args[first + j], k, entry->types[j], &extra[j]);
    }
    if (entry->kind == MEX_WRITER) {
        value.text = write_text(entry, extra);
        return value;
    }
    return parse_value(entry, args[0], k, extra);
}

static MexShape shape_of(const char *name, size_t nargs, const mxArray *const *args)
{
    MexShape shape = {NULL, 1U, 0};
    for (size_t i = 0; i < nargs; i++) {
        const size_t count = arg_count(args[i]);
        if (mxIsCell(args[i]) || count != 1U) {
            shape.array = 1;
        }
        if (count != 1U) {
            if (shape.count != 1U && count != shape.count) {
                fail("ricemath:numconv:invalid", name, "array arguments differ in size");
            }
            if (shape.count == 1U) {
                shape.model = args[i];
                shape.count = count;
            }
        } else if (shape.model == NULL && mxIsCell(args[i])) {
            shape.model = args[i];
        }
    }
    return shape;
}

static mxArray *make_container(const MexShape *shape, int text)
{
    mwSize ndims;
    const mwSize *dims;
    if (!shape->array) {
        return NULL;
    }
    ndims = mxGetNumberOfDimensions(shape->model);
    dims = mxGetDimensions(shape->model);
    return text ? mxCreateCellArray(ndims, dims) : mxCreateNumericArray(ndims, dims, mxDOUBLE_CLASS, mxREAL);
}

static mxArray *run_entry(const MexEntry *entry, size_t nargs, const mxArray *const *args)
{
    const int text_out = entry->kind == MEX_WRITER || entry->result == MEX_I128 ||
                         entry->result == MEX_U128;
    const MexShape shape = shape_of(entry->name, nargs, args);
    mxArray *container = make_container(&shape, text_out);
    mxArray *scalar = NULL;
    for (size_t k = 0; k < shape.count; k++) {
        const MexValue value = evaluate(entry, args, k);
        mxArray *item = text_out ? mxCreateString(value.text) : mxCreateDoubleScalar(value.number);
        if (!shape.array) {
            scalar = item;
        } else if (text_out) {
            mxSetCell(container, (mwIndex)k, item);
        } else {
            mxGetPr(container)[k] = value.number;
            mxDestroyArray(item);
        }
    }
    return shape.array ? container : scalar;
}

/* ---- fraction functions with several inputs or outputs (hand written) ---- */

typedef mxArray *(*MexSpecialFn)(const char *name, const mxArray *const *args);

typedef struct MexSpecial {
    const char *name;
    size_t nargs;
    MexSpecialFn run;
} MexSpecial;

static void check_status(const char *name, int32_t status, const RmDetail *detail)
{
    if (status != RM_NUMCONV_OK) {
        raise_status(name, status, detail);
    }
}

static uint64_t arg_u64(const char *name, const mxArray *arg)
{
    MexArg value;
    convert_arg(name, arg, 0, MEX_U128, &value);
    if (value.high != 0U) {
        fail("ricemath:numconv:overflow", name, "value out of range");
    }
    return value.low;
}

static double arg_double(const char *name, const mxArray *arg)
{
    double value = 0.0;
    number_of(name, arg, 0, &value);
    return value;
}

static RmI128 arg_i128(const char *name, const mxArray *arg)
{
    MexArg value;
    convert_arg(name, arg, 0, MEX_I128, &value);
    return mex_i128(&value);
}

static RmU128 arg_u128(const char *name, const mxArray *arg)
{
    MexArg value;
    convert_arg(name, arg, 0, MEX_U128, &value);
    return mex_u128(&value);
}

static uint32_t arg_rounding(const char *name, const mxArray *arg)
{
    static const char *const names[] = {"half-even", "half-up", "toward-zero"};
    if (mxIsChar(arg)) {
        size_t length = 0;
        const char *text = text_of(name, arg, &length);
        for (size_t i = 0; i < 3U; i++) {
            if (strcmp(text, names[i]) == 0) {
                return (uint32_t)i;
            }
        }
        fail("ricemath:numconv:invalid", name, "rounding must be 0, 1, 2 or a mode name");
        return 0;
    }
    return (uint32_t)arg_u64(name, arg);
}

static mxArray *text_128(uint64_t high, uint64_t low, int is_signed)
{
    MexWide wide;
    char buffer[MEX_DIGITS];
    wide.w[0] = (uint32_t)(low & MEX_MASK32);
    wide.w[1] = (uint32_t)(low >> 32);
    wide.w[2] = (uint32_t)(high & MEX_MASK32);
    wide.w[3] = (uint32_t)(high >> 32);
    memset(buffer, 0, sizeof buffer);
    wide_to_text(wide, is_signed, buffer);
    return mxCreateString(buffer);
}

static mxArray *fraction_result(RmI128 num, RmU128 den)
{
    static const char *fields[] = {"num", "den"};
    mxArray *result = mxCreateStructMatrix(1, 1, 2, fields);
    mxSetField(result, 0, "num", text_128((uint64_t)num.high, num.low, 1));
    mxSetField(result, 0, "den", text_128(den.high, den.low, 0));
    return result;
}

static mxArray *sp_decimal_text(const char *name, const mxArray *const *args)
{
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    RmDetail detail;
    size_t length = 0;
    const char *text = text_of(name, args[0], &length);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_decimal_text_to_fraction((const uint8_t *)text, length, &num, &den, &detail), &detail);
    return fraction_result(num, den);
}

static mxArray *sp_parse_fraction(const char *name, const mxArray *const *args)
{
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    RmDetail detail;
    size_t length = 0;
    const char *text = text_of(name, args[0], &length);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_parse_fraction((const uint8_t *)text, length, &num, &den, &detail), &detail);
    return fraction_result(num, den);
}

static mxArray *sp_best_text(const char *name, const mxArray *const *args)
{
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    RmDetail detail;
    size_t length = 0;
    const char *text = text_of(name, args[0], &length);
    const uint64_t limit = arg_u64(name, args[1]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_best_fraction_text((const uint8_t *)text, length, limit, &num, &den, &detail), &detail);
    return fraction_result(num, den);
}

static mxArray *sp_float_exact(const char *name, const mxArray *const *args)
{
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    RmDetail detail;
    const double x = arg_double(name, args[0]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_float_to_fraction_exact(x, &num, &den, &detail), &detail);
    return fraction_result(num, den);
}

static mxArray *sp_best(const char *name, const mxArray *const *args)
{
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    RmDetail detail;
    const double x = arg_double(name, args[0]);
    const uint64_t limit = arg_u64(name, args[1]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_best_fraction(x, limit, &num, &den, &detail), &detail);
    return fraction_result(num, den);
}

static mxArray *sp_best_exact(const char *name, const mxArray *const *args)
{
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    RmDetail detail;
    const RmI128 in_num = arg_i128(name, args[0]);
    const RmU128 in_den = arg_u128(name, args[1]);
    const uint64_t limit = arg_u64(name, args[2]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_best_fraction_exact(in_num, in_den, limit, &num, &den, &detail), &detail);
    return fraction_result(num, den);
}

static mxArray *sp_nearest_of(const char *name, const mxArray *const *args)
{
    static const char *fields[] = {"whole", "num", "den"};
    RmI128 whole = {0, 0};
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    RmDetail detail;
    const double x = arg_double(name, args[0]);
    const uint64_t denominator = arg_u64(name, args[1]);
    mxArray *result;
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_nearest_fraction_of(x, denominator, &whole, &num, &den, &detail), &detail);
    result = mxCreateStructMatrix(1, 1, 3, fields);
    mxSetField(result, 0, "whole", text_128((uint64_t)whole.high, whole.low, 1));
    mxSetField(result, 0, "num", text_128((uint64_t)num.high, num.low, 1));
    mxSetField(result, 0, "den", text_128(den.high, den.low, 0));
    return result;
}

static mxArray *sp_nearest_error(const char *name, const mxArray *const *args)
{
    double out = 0.0;
    RmDetail detail;
    const double x = arg_double(name, args[0]);
    const uint64_t denominator = arg_u64(name, args[1]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_nearest_fraction_error(x, denominator, &out, &detail), &detail);
    return mxCreateDoubleScalar(out);
}

static mxArray *sp_is_terminating(const char *name, const mxArray *const *args)
{
    uint8_t out = 0;
    RmDetail detail;
    const RmU128 den = arg_u128(name, args[0]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_is_terminating_decimal(den, &out, &detail), &detail);
    return mxCreateLogicalScalar(out != 0U);
}

static mxArray *sp_digits_needed(const char *name, const mxArray *const *args)
{
    uint32_t out = 0;
    RmDetail detail;
    const RmU128 den = arg_u128(name, args[0]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_decimal_digits_needed(den, &out, &detail), &detail);
    return mxCreateDoubleScalar((double)out);
}

static mxArray *sp_decimal_of_fraction(const char *name, const mxArray *const *args)
{
    static const char *fields[] = {"text", "exact"};
    RmDetail detail;
    size_t needed = 0;
    uint8_t exact = 0;
    char *buffer;
    mxArray *result;
    const RmI128 num = arg_i128(name, args[0]);
    const RmU128 den = arg_u128(name, args[1]);
    const uint32_t digits = (uint32_t)arg_u64(name, args[2]);
    const uint32_t rounding = arg_rounding(name, args[3]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_fraction_to_decimal_text(num, den, digits, rounding, NULL, 0, &needed, &exact, &detail), &detail);
    buffer = (char *)mxCalloc(needed + 1U, 1U);
    check_status(name, rm_numconv_fraction_to_decimal_text(num, den, digits, rounding, (uint8_t *)buffer, needed, &needed, &exact, &detail), &detail);
    result = mxCreateStructMatrix(1, 1, 2, fields);
    mxSetField(result, 0, "text", mxCreateString(buffer));
    mxSetField(result, 0, "exact", mxCreateLogicalScalar(exact != 0U));
    return result;
}

static mxArray *sp_feet_inches(const char *name, const mxArray *const *args)
{
    RmDetail detail;
    size_t needed = 0;
    char *buffer;
    const double inches = arg_double(name, args[0]);
    const uint64_t denominator = arg_u64(name, args[1]);
    memset(&detail, 0, sizeof detail);
    check_status(name, rm_numconv_write_feet_inches(inches, denominator, NULL, 0, &needed, &detail), &detail);
    buffer = (char *)mxCalloc(needed + 1U, 1U);
    check_status(name, rm_numconv_write_feet_inches(inches, denominator, (uint8_t *)buffer, needed, &needed, &detail), &detail);
    return mxCreateString(buffer);
}

static const MexSpecial mex_special[] = {
    {"decimal_text_to_fraction", 1U, sp_decimal_text},
    {"float_to_fraction_exact", 1U, sp_float_exact},
    {"best_fraction", 2U, sp_best},
    {"best_fraction_exact", 3U, sp_best_exact},
    {"best_fraction_text", 2U, sp_best_text},
    {"nearest_fraction_of", 2U, sp_nearest_of},
    {"nearest_fraction_error", 2U, sp_nearest_error},
    {"parse_fraction", 1U, sp_parse_fraction},
    {"is_terminating_decimal", 1U, sp_is_terminating},
    {"decimal_digits_needed", 1U, sp_digits_needed},
    {"fraction_to_decimal_text", 4U, sp_decimal_of_fraction},
    {"write_feet_inches", 2U, sp_feet_inches},
};

static const MexSpecial *find_special(const char *name)
{
    const size_t count = sizeof mex_special / sizeof mex_special[0];
    for (size_t i = 0; i < count; i++) {
        if (strcmp(mex_special[i].name, name) == 0) {
            return &mex_special[i];
        }
    }
    return NULL;
}

static mxArray *run_special(const MexSpecial *special, int nrhs, const mxArray *const *args)
{
    if ((size_t)nrhs != special->nargs) {
        fail("ricemath:numconv:usage", special->name, "wrong number of arguments");
        return NULL;
    }
    for (size_t i = 0; i < special->nargs; i++) {
        if (mxIsCell(args[i]) || (!mxIsChar(args[i]) && mxGetNumberOfElements(args[i]) != 1U)) {
            fail("ricemath:numconv:invalid", special->name, "each argument must be a scalar or a char row vector");
            return NULL;
        }
    }
    return special->run(special->name, args);
}

static mxArray *function_names(void)
{
    const size_t count = sizeof mex_table / sizeof mex_table[0];
    const size_t extra = sizeof mex_special / sizeof mex_special[0];
    mxArray *names = mxCreateCellMatrix((mwSize)(count + extra), 1);
    for (size_t i = 0; i < count; i++) {
        mxSetCell(names, (mwIndex)i, mxCreateString(mex_table[i].name));
    }
    for (size_t i = 0; i < extra; i++) {
        mxSetCell(names, (mwIndex)(count + i), mxCreateString(mex_special[i].name));
    }
    return names;
}

static const MexEntry *find_entry(const char *name)
{
    const size_t count = sizeof mex_table / sizeof mex_table[0];
    for (size_t i = 0; i < count; i++) {
        if (strcmp(mex_table[i].name, name) == 0) {
            return &mex_table[i];
        }
    }
    return NULL;
}

void mexFunction(int nlhs, mxArray *plhs[], int nrhs, const mxArray *prhs[])
{
    const char *name;
    const MexEntry *entry;
    const MexSpecial *special;
    size_t expected;
    (void)nlhs;
    if (nrhs < 1 || !mxIsChar(prhs[0])) {
        fail("ricemath:numconv:usage", "ricemath_numconv_mex", "the first argument is a name");
        return;
    }
    name = mxArrayToString(prhs[0]);
    if (strcmp(name, "version") == 0) {
        plhs[0] = mxCreateString(RM_MEX_VERSION);
        return;
    }
    if (strcmp(name, "functions") == 0) {
        plhs[0] = function_names();
        return;
    }
    entry = find_entry(name);
    special = find_special(name);
    if (entry == NULL && special != NULL) {
        plhs[0] = run_special(special, nrhs - 1, &prhs[1]);
        return;
    }
    if (entry == NULL) {
        fail("ricemath:numconv:usage", name, "unknown function");
        return;
    }
    expected = entry->nargs + ((entry->kind == MEX_PARSER) ? 1U : 0U);
    if ((size_t)(nrhs - 1) != expected) {
        fail("ricemath:numconv:usage", name, "wrong number of arguments");
        return;
    }
    plhs[0] = run_entry(entry, expected, &prhs[1]);
}
