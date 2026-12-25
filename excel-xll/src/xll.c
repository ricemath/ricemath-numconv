/* The Excel add-in (XLL) of ricemath numconv. 64-bit Windows only.
 * It calls the C library of capi/ and has its own Excel C API declarations (xll_abi.h). */
#include <math.h>
#include <stdint.h>
#include <string.h>
#include <windows.h>

#include "ricemath_numconv.h"
#include "udf_list.h"
#include "xll_abi.h"

#define XLL_EXPORT __declspec(dllexport)
#define XLL_MAX_TEXT 1024U
#define XLL_MAX_OUT 256U
#define XLL_EXACT_LIMIT 9007199254740992.0
#define XLL_EXACT_INT 9007199254740992ULL
#define XLL_TYPE_MASK 0x0FFFU

static Excel12vProc g_excel12v = NULL;
static _Thread_local XLOPER12 t_result;
static _Thread_local XCHAR t_text[XLL_MAX_OUT + 1U];

XLL_EXPORT int xlAutoOpen(void);
XLL_EXPORT int xlAutoClose(void);
XLL_EXPORT XLOPER12 *xlAddInManagerInfo12(const XLOPER12 *action);

/* Find the Excel entry point in the host process. Returns 0 when it is absent. */
static int find_excel(void)
{
    FARPROC raw = GetProcAddress(GetModuleHandleW(NULL), "MdCallBack12");
    if (raw == NULL) {
        return 0;
    }
    void (*generic)(void) = (void (*)(void))raw;
    g_excel12v = (Excel12vProc)generic;
    return 1;
}

static int excel12v(int function, XLOPER12 *result, int count, XLOPER12 **opers)
{
    if (g_excel12v == NULL) {
        return xlretInvXlfn;
    }
    return g_excel12v(function, count, opers, result);
}

/* Make a counted UTF-16 text from an ASCII text. The text is cut at cap - 1 characters. */
static void set_text(XLOPER12 *target, XCHAR *buffer, size_t cap, const char *text)
{
    size_t length = strlen(text);
    if (length > cap - 1U) {
        length = cap - 1U;
    }
    buffer[0] = (XCHAR)length;
    for (size_t i = 0; i < length; i++) {
        buffer[i + 1U] = (XCHAR)(unsigned char)text[i];
    }
    memset(target, 0, sizeof *target);
    target->val.str = buffer;
    target->xltype = xltypeStr;
}

static void set_number(XLOPER12 *target, double value)
{
    memset(target, 0, sizeof *target);
    target->val.num = value;
    target->xltype = xltypeNum;
}

static void set_missing(XLOPER12 *target)
{
    memset(target, 0, sizeof *target);
    target->xltype = xltypeMissing;
}

typedef struct UdfRow {
    const char *procedure;
    const char *type_text;
    const char *excel_name;
    const char *arguments;
    const char *help;
} UdfRow;

/* clang-format off */
#define XLL_UDF(fn, name, shape, help) \
    {"xll_" #fn, XLL_SHAPE_TYPE_##shape, "NUMCONV." #name, XLL_SHAPE_ARGS_##shape, help},
static const UdfRow k_rows[] = {XLL_UDF_LIST};
#undef XLL_UDF
/* clang-format on */

enum { XLL_ROW_COUNT = (int)(sizeof k_rows / sizeof k_rows[0]), XLL_FIELDS = 10 };

static void register_row(const XLOPER12 *module, const UdfRow *row)
{
    static const char *const category = "ricemath numconv";
    XCHAR buffers[6][XLL_MAX_TEXT];
    XLOPER12 args[XLL_FIELDS];
    XLOPER12 *pointers[XLL_FIELDS];
    XLOPER12 result;
    args[0] = *module;
    set_text(&args[1], buffers[0], XLL_MAX_TEXT, row->procedure);
    set_text(&args[2], buffers[1], XLL_MAX_TEXT, row->type_text);
    set_text(&args[3], buffers[2], XLL_MAX_TEXT, row->excel_name);
    set_text(&args[4], buffers[3], XLL_MAX_TEXT, row->arguments);
    set_number(&args[5], 1.0);
    set_text(&args[6], buffers[4], XLL_MAX_TEXT, category);
    set_missing(&args[7]);
    set_missing(&args[8]);
    set_text(&args[9], buffers[5], XLL_MAX_TEXT, row->help);
    for (size_t i = 0; i < (size_t)XLL_FIELDS; i++) {
        pointers[i] = &args[i];
    }
    memset(&result, 0, sizeof result);
    (void)excel12v(xlfRegister, &result, XLL_FIELDS, pointers);
    if ((result.xltype & (uint32_t)xlbitXLFree) != 0U) {
        XLOPER12 *self = &result;
        (void)excel12v(xlFree, NULL, 1, &self);
    }
}

int xlAutoOpen(void)
{
    XLOPER12 module;
    if (find_excel() == 0) {
        return 0;
    }
    memset(&module, 0, sizeof module);
    if (excel12v(xlGetName, &module, 0, NULL) != xlretSuccess) {
        return 0;
    }
    for (int i = 0; i < XLL_ROW_COUNT; i++) {
        register_row(&module, &k_rows[i]);
    }
    XLOPER12 *self = &module;
    (void)excel12v(xlFree, NULL, 1, &self);
    return 1;
}

int xlAutoClose(void)
{
    return 1;
}

XLOPER12 *xlAddInManagerInfo12(const XLOPER12 *action)
{
    memset(&t_result, 0, sizeof t_result);
    const uint32_t kind = action->xltype & XLL_TYPE_MASK;
    const int asks_name = (kind == (uint32_t)xltypeNum && action->val.num == 1.0) ||
                          (kind == (uint32_t)xltypeInt && action->val.w == 1);
    if (asks_name) {
        set_text(&t_result, t_text, XLL_MAX_OUT, "ricemath numconv");
    } else {
        t_result.xltype = xltypeErr;
        t_result.val.err = xlerrValue;
    }
    return &t_result;
}

static XLOPER12 *error_result(int code)
{
    memset(&t_result, 0, sizeof t_result);
    t_result.xltype = xltypeErr;
    t_result.val.err = code;
    return &t_result;
}

static XLOPER12 *status_error(int32_t status)
{
    const int invalid = status == RM_NUMCONV_INVALID || status == RM_NUMCONV_LENGTH ||
                        status == RM_NUMCONV_OVERFLOW;
    return error_result(invalid ? xlerrNum : xlerrValue);
}

/* Put one code point into buffer as UTF-8. Returns the byte count. */
static size_t encode_utf8(uint32_t code, uint8_t *buffer)
{
    if (code < 0x80U) {
        buffer[0] = (uint8_t)code;
        return 1U;
    }
    if (code < 0x800U) {
        buffer[0] = (uint8_t)(0xC0U | (code >> 6));
        buffer[1] = (uint8_t)(0x80U | (code & 0x3FU));
        return 2U;
    }
    if (code < 0x10000U) {
        buffer[0] = (uint8_t)(0xE0U | (code >> 12));
        buffer[1] = (uint8_t)(0x80U | ((code >> 6) & 0x3FU));
        buffer[2] = (uint8_t)(0x80U | (code & 0x3FU));
        return 3U;
    }
    buffer[0] = (uint8_t)(0xF0U | (code >> 18));
    buffer[1] = (uint8_t)(0x80U | ((code >> 12) & 0x3FU));
    buffer[2] = (uint8_t)(0x80U | ((code >> 6) & 0x3FU));
    buffer[3] = (uint8_t)(0x80U | (code & 0x3FU));
    return 4U;
}

/* Read the next code point of a UTF-16 text. Returns 0 for a lone surrogate. */
static int next_code(const XCHAR *units, size_t count, size_t *index, uint32_t *code)
{
    const uint32_t first = units[*index];
    *index += 1U;
    if (first < 0xD800U || first > 0xDFFFU) {
        *code = first;
        return 1;
    }
    if (first > 0xDBFFU || *index >= count) {
        return 0;
    }
    const uint32_t second = units[*index];
    if (second < 0xDC00U || second > 0xDFFFU) {
        return 0;
    }
    *index += 1U;
    *code = 0x10000U + ((first - 0xD800U) << 10) + (second - 0xDC00U);
    return 1;
}

/* Convert a text cell to UTF-8. Returns 0 or the Excel error code to answer. */
static int text_argument(const XLOPER12 *cell, uint8_t *buffer, size_t *length)
{
    if (cell == NULL || (cell->xltype & XLL_TYPE_MASK) != (uint32_t)xltypeStr) {
        return xlerrValue;
    }
    const XCHAR *units = cell->val.str;
    const size_t count = units[0];
    size_t index = 0;
    size_t used = 0;
    while (index < count) {
        uint32_t code = 0;
        if (next_code(&units[1], count, &index, &code) == 0) {
            return xlerrNum;
        }
        if (used + 4U > XLL_MAX_TEXT) {
            return xlerrNum;
        }
        used += encode_utf8(code, &buffer[used]);
    }
    *length = used;
    return 0;
}

/* A number to an integer: it must be whole and at most 2^53 in size. */
static int integer_argument(double value, RmI128 *out)
{
    if (!(fabs(value) <= XLL_EXACT_LIMIT) || floor(value) != value) {
        return xlerrNum;
    }
    const double magnitude = fabs(value);
    const uint64_t low = (uint64_t)magnitude;
    if (value < 0.0) {
        out->high = -1;
        out->low = 0U - low;
    } else {
        out->high = 0;
        out->low = low;
    }
    return 0;
}

static int base_argument(double value, uint32_t *base)
{
    if (!(value >= 0.0 && value <= 4294967295.0) || floor(value) != value) {
        return xlerrNum;
    }
    *base = (uint32_t)value;
    return 0;
}

static XLOPER12 *number_result(const RmI128 *value)
{
    const uint64_t limit = XLL_EXACT_INT;
    const uint64_t negated = ~value->low + 1U;
    double number = 0.0;
    if (value->high == 0 && value->low <= limit) {
        number = (double)value->low;
    } else if (value->high == -1 && negated <= limit && value->low != 0U) {
        number = -(double)negated;
    } else {
        return error_result(xlerrNum);
    }
    memset(&t_result, 0, sizeof t_result);
    t_result.val.num = number;
    t_result.xltype = xltypeNum;
    return &t_result;
}

typedef int32_t (*ParseFn)(const uint8_t *, size_t, RmI128 *, RmDetail *);
typedef int32_t (*ParseBaseFn)(const uint8_t *, size_t, uint32_t, RmI128 *, RmDetail *);
typedef int32_t (*WriteBaseFn)(RmI128, uint32_t, uint8_t *, size_t, size_t *, RmDetail *);

static XLOPER12 *shape_text_num(ParseFn function, const XLOPER12 *text)
{
    uint8_t input[XLL_MAX_TEXT];
    size_t length = 0;
    RmI128 out = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    const int failure = text_argument(text, input, &length);
    if (failure != 0) {
        return error_result(failure);
    }
    const int32_t status = function(input, length, &out, &detail);
    return status == RM_NUMCONV_OK ? number_result(&out) : status_error(status);
}

static XLOPER12 *shape_text_base_num(ParseBaseFn function, const XLOPER12 *text, double base_value)
{
    uint8_t input[XLL_MAX_TEXT];
    size_t length = 0;
    uint32_t base = 0;
    RmI128 out = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    int failure = text_argument(text, input, &length);
    if (failure == 0) {
        failure = base_argument(base_value, &base);
    }
    if (failure != 0) {
        return error_result(failure);
    }
    const int32_t status = function(input, length, base, &out, &detail);
    return status == RM_NUMCONV_OK ? number_result(&out) : status_error(status);
}

/* Answer a text result from the bytes that a write function made. */
static XLOPER12 *text_result(const uint8_t *output, size_t needed)
{
    if (needed >= XLL_MAX_OUT) {
        return error_result(xlerrValue);
    }
    memset(&t_result, 0, sizeof t_result);
    t_text[0] = (XCHAR)needed;
    for (size_t i = 0; i < needed; i++) {
        t_text[i + 1U] = output[i];
    }
    t_result.val.str = t_text;
    t_result.xltype = xltypeStr;
    return &t_result;
}

static XLOPER12 *shape_num_base_text(WriteBaseFn function, double value, double base_value)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    uint32_t base = 0;
    RmI128 number = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    int failure = integer_argument(value, &number);
    if (failure == 0) {
        failure = base_argument(base_value, &base);
    }
    if (failure != 0) {
        return error_result(failure);
    }
    const int32_t status = function(number, base, output, sizeof output, &needed, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

typedef int32_t (*WriteSignedFn)(RmI128, uint8_t *, size_t, size_t *, RmDetail *);
typedef int32_t (*WriteUnsignedFn)(RmU128, uint8_t *, size_t, size_t *, RmDetail *);
typedef int32_t (*WriteShortFn)(uint16_t, uint8_t *, size_t, size_t *, RmDetail *);
typedef int32_t (*ParseShortFn)(const uint8_t *, size_t, uint16_t *, RmDetail *);

static XLOPER12 *shape_num_text_signed(WriteSignedFn function, double value)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    RmI128 number = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    const int failure = integer_argument(value, &number);
    if (failure != 0) {
        return error_result(failure);
    }
    const int32_t status = function(number, output, sizeof output, &needed, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

static XLOPER12 *shape_num_text_unsigned(WriteUnsignedFn function, double value)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    RmI128 number = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (integer_argument(value, &number) != 0 || number.high != 0) {
        return error_result(xlerrNum);
    }
    const RmU128 unsigned_number = {0U, number.low};
    const int32_t status = function(unsigned_number, output, sizeof output, &needed, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

static XLOPER12 *shape_num_text_short(WriteShortFn function, double value)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    RmI128 number = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (integer_argument(value, &number) != 0 || number.high != 0 || number.low > UINT16_MAX) {
        return error_result(xlerrNum);
    }
    const int32_t status = function((uint16_t)number.low, output, sizeof output, &needed, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

static XLOPER12 *shape_text_short(ParseShortFn function, const XLOPER12 *text)
{
    uint8_t input[XLL_MAX_TEXT];
    size_t length = 0;
    uint16_t out = 0;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    const int failure = text_argument(text, input, &length);
    if (failure != 0) {
        return error_result(failure);
    }
    const int32_t status = function(input, length, &out, &detail);
    if (status != RM_NUMCONV_OK) {
        return status_error(status);
    }
    memset(&t_result, 0, sizeof t_result);
    t_result.val.num = (double)out;
    t_result.xltype = xltypeNum;
    return &t_result;
}


/* Fractions: an Excel cell has a double (exact to 2^53) or text, so a fraction result is the text "n/d". */
static int unsigned_argument(double value, RmU128 *out)
{
    RmI128 number = {0, 0U};
    if (integer_argument(value, &number) != 0 || number.high != 0) {
        return xlerrNum;
    }
    out->high = 0U;
    out->low = number.low;
    return 0;
}

static int limit_argument(double value, uint64_t *out)
{
    RmI128 number = {0, 0U};
    if (integer_argument(value, &number) != 0 || number.high != 0 || number.low == 0U) {
        return xlerrNum;
    }
    *out = number.low;
    return 0;
}

static XLOPER12 *fraction_result(int32_t status, RmI128 num, RmU128 den)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (status != RM_NUMCONV_OK) {
        return status_error(status);
    }
    status = rm_numconv_write_fraction(num, den, output, sizeof output, &needed, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

typedef int32_t (*FractionTextFn)(const uint8_t *, size_t, RmI128 *, RmU128 *, RmDetail *);
typedef int32_t (*FractionTextLimitFn)(const uint8_t *, size_t, uint64_t, RmI128 *, RmU128 *, RmDetail *);
typedef int32_t (*FractionDoubleFn)(double, RmI128 *, RmU128 *, RmDetail *);
typedef int32_t (*FractionDoubleLimitFn)(double, uint64_t, RmI128 *, RmU128 *, RmDetail *);
typedef int32_t (*FractionExactFn)(RmI128, RmU128, uint64_t, RmI128 *, RmU128 *, RmDetail *);
typedef int32_t (*WriteFractionFn)(RmI128, RmU128, uint8_t *, size_t, size_t *, RmDetail *);
typedef int32_t (*WriteInchesFn)(double, uint64_t, uint8_t *, size_t, size_t *, RmDetail *);

static XLOPER12 *shape_text_fraction(FractionTextFn function, const XLOPER12 *text)
{
    uint8_t input[XLL_MAX_TEXT];
    size_t length = 0;
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    const int failure = text_argument(text, input, &length);
    if (failure != 0) {
        return error_result(failure);
    }
    return fraction_result(function(input, length, &num, &den, &detail), num, den);
}

static XLOPER12 *shape_text_limit_fraction(FractionTextLimitFn function, const XLOPER12 *text, double limit_value)
{
    uint8_t input[XLL_MAX_TEXT];
    size_t length = 0;
    uint64_t limit = 0U;
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    int failure = text_argument(text, input, &length);
    if (failure == 0) {
        failure = limit_argument(limit_value, &limit);
    }
    if (failure != 0) {
        return error_result(failure);
    }
    return fraction_result(function(input, length, limit, &num, &den, &detail), num, den);
}

static XLOPER12 *shape_num_fraction(FractionDoubleFn function, double value)
{
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    return fraction_result(function(value, &num, &den, &detail), num, den);
}

static XLOPER12 *shape_num_limit_fraction(FractionDoubleLimitFn function, double value, double limit_value)
{
    uint64_t limit = 0U;
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (limit_argument(limit_value, &limit) != 0) {
        return error_result(xlerrNum);
    }
    return fraction_result(function(value, limit, &num, &den, &detail), num, den);
}

static XLOPER12 *shape_exact_fraction(FractionExactFn function, double num_value, double den_value, double limit_value)
{
    uint64_t limit = 0U;
    RmI128 in_num = {0, 0U};
    RmU128 in_den = {0U, 1U};
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (integer_argument(num_value, &in_num) != 0 || unsigned_argument(den_value, &in_den) != 0 ||
        limit_argument(limit_value, &limit) != 0) {
        return error_result(xlerrNum);
    }
    return fraction_result(function(in_num, in_den, limit, &num, &den, &detail), num, den);
}

static XLOPER12 *shape_write_fraction(WriteFractionFn function, double num_value, double den_value)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (integer_argument(num_value, &num) != 0 || unsigned_argument(den_value, &den) != 0) {
        return error_result(xlerrNum);
    }
    const int32_t status = function(num, den, output, sizeof output, &needed, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

static XLOPER12 *shape_write_inches(WriteInchesFn function, double inches, double limit_value)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    uint64_t limit = 0U;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (limit_argument(limit_value, &limit) != 0) {
        return error_result(xlerrNum);
    }
    const int32_t status = function(inches, limit, output, sizeof output, &needed, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

/* The parts of the nearest fraction as the text "whole num/den". */
static XLOPER12 *shape_parts(double value, double limit_value)
{
    uint8_t whole_text[XLL_MAX_OUT];
    uint8_t part_text[XLL_MAX_OUT];
    uint8_t joined[XLL_MAX_OUT];
    size_t whole_size = 0;
    size_t part_size = 0;
    uint64_t limit = 0U;
    RmI128 whole = {0, 0U};
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    const RmU128 one = {0U, 1U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (limit_argument(limit_value, &limit) != 0) {
        return error_result(xlerrNum);
    }
    int32_t status = rm_numconv_nearest_fraction_of(value, limit, &whole, &num, &den, &detail);
    if (status == RM_NUMCONV_OK) {
        status = rm_numconv_write_fraction(whole, one, whole_text, sizeof whole_text, &whole_size, &detail);
    }
    if (status == RM_NUMCONV_OK) {
        status = rm_numconv_write_fraction(num, den, part_text, sizeof part_text, &part_size, &detail);
    }
    if (status != RM_NUMCONV_OK) {
        return status_error(status);
    }
    if (whole_size >= 2U && whole_text[whole_size - 2U] == (uint8_t)'/' && whole_text[whole_size - 1U] == (uint8_t)'1') {
        whole_size -= 2U;
    }
    if (whole_size + part_size + 1U > sizeof joined) {
        return error_result(xlerrValue);
    }
    memcpy(joined, whole_text, whole_size);
    joined[whole_size] = (uint8_t)' ';
    memcpy(&joined[whole_size + 1U], part_text, part_size);
    return text_result(joined, whole_size + 1U + part_size);
}

static XLOPER12 *shape_num_limit_num(double value, double limit_value)
{
    uint64_t limit = 0U;
    double out = 0.0;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (limit_argument(limit_value, &limit) != 0) {
        return error_result(xlerrNum);
    }
    const int32_t status = rm_numconv_nearest_fraction_error(value, limit, &out, &detail);
    if (status != RM_NUMCONV_OK) {
        return status_error(status);
    }
    memset(&t_result, 0, sizeof t_result);
    t_result.val.num = out;
    t_result.xltype = xltypeNum;
    return &t_result;
}

static XLOPER12 *shape_den_flag(double den_value)
{
    RmU128 den = {0U, 1U};
    uint8_t out = 0U;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (unsigned_argument(den_value, &den) != 0) {
        return error_result(xlerrNum);
    }
    const int32_t status = rm_numconv_is_terminating_decimal(den, &out, &detail);
    if (status != RM_NUMCONV_OK) {
        return status_error(status);
    }
    memset(&t_result, 0, sizeof t_result);
    t_result.val.num = out != 0U ? 1.0 : 0.0;
    t_result.xltype = xltypeNum;
    return &t_result;
}

static XLOPER12 *shape_den_digits(double den_value)
{
    RmU128 den = {0U, 1U};
    uint32_t out = 0U;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (unsigned_argument(den_value, &den) != 0) {
        return error_result(xlerrNum);
    }
    const int32_t status = rm_numconv_decimal_digits_needed(den, &out, &detail);
    if (status != RM_NUMCONV_OK) {
        return status_error(status);
    }
    memset(&t_result, 0, sizeof t_result);
    t_result.val.num = (double)out;
    t_result.xltype = xltypeNum;
    return &t_result;
}

static XLOPER12 *shape_decimal_text(double num_value, double den_value, double digits_value, double rounding_value)
{
    uint8_t output[XLL_MAX_OUT];
    size_t needed = 0;
    uint8_t exact = 0U;
    RmI128 num = {0, 0U};
    RmU128 den = {0U, 1U};
    RmI128 digits = {0, 0U};
    RmI128 rounding = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    if (integer_argument(num_value, &num) != 0 || unsigned_argument(den_value, &den) != 0 ||
        integer_argument(digits_value, &digits) != 0 || digits.high != 0 || digits.low > 200U ||
        integer_argument(rounding_value, &rounding) != 0 || rounding.high != 0 || rounding.low > 2U) {
        return error_result(xlerrNum);
    }
    const int32_t status = rm_numconv_fraction_to_decimal_text(num, den, (uint32_t)digits.low, (uint32_t)rounding.low,
                                                              output, sizeof output, &needed, &exact, &detail);
    return status == RM_NUMCONV_OK ? text_result(output, needed) : status_error(status);
}

#define XLL_PARAMS_TEXT_NUM const XLOPER12 *text
#define XLL_PARAMS_TEXT_BASE_NUM const XLOPER12 *text, double base
#define XLL_PARAMS_NUM_BASE_TEXT double value, double base
#define XLL_PARAMS_NUM_TEXT_SIGNED double value
#define XLL_PARAMS_NUM_TEXT_UNSIGNED double value
#define XLL_PARAMS_NUM_TEXT_SHORT double value
#define XLL_PARAMS_TEXT_SHORT const XLOPER12 *text
#define XLL_PARAMS_TEXT_FRACTION const XLOPER12 *text
#define XLL_PARAMS_TEXT_LIMIT_FRACTION const XLOPER12 *text, double limit
#define XLL_PARAMS_NUM_FRACTION double value
#define XLL_PARAMS_NUM_LIMIT_FRACTION double value, double limit
#define XLL_PARAMS_EXACT_FRACTION double num, double den, double limit
#define XLL_PARAMS_WRITE_FRACTION double num, double den
#define XLL_PARAMS_WRITE_INCHES double inches, double limit
#define XLL_PARAMS_PARTS double value, double limit
#define XLL_PARAMS_LIMIT_NUM double value, double limit
#define XLL_PARAMS_DEN_FLAG double den
#define XLL_PARAMS_DEN_DIGITS double den
#define XLL_PARAMS_DECIMAL_TEXT double num, double den, double digits, double rounding
#define XLL_NAME(fn) xll_##fn
#define XLL_PROTO(fn, shape) XLL_EXPORT XLOPER12 *XLL_NAME(fn)(XLL_PARAMS_##shape)

#define XLL_UDF(fn, name, shape, help) XLL_PROTO(fn, shape);
XLL_UDF_LIST
#undef XLL_UDF

#define XLL_BODY_TEXT_NUM(fn) return shape_text_num(rm_numconv_##fn, text);
#define XLL_BODY_TEXT_BASE_NUM(fn) return shape_text_base_num(rm_numconv_##fn, text, base);
#define XLL_BODY_NUM_BASE_TEXT(fn) return shape_num_base_text(rm_numconv_##fn, value, base);
#define XLL_BODY_NUM_TEXT_SIGNED(fn) return shape_num_text_signed(rm_numconv_##fn, value);
#define XLL_BODY_NUM_TEXT_UNSIGNED(fn) return shape_num_text_unsigned(rm_numconv_##fn, value);
#define XLL_BODY_NUM_TEXT_SHORT(fn) return shape_num_text_short(rm_numconv_##fn, value);
#define XLL_BODY_TEXT_SHORT(fn) return shape_text_short(rm_numconv_##fn, text);

#define XLL_BODY_TEXT_FRACTION(fn) return shape_text_fraction(rm_numconv_##fn, text);
#define XLL_BODY_TEXT_LIMIT_FRACTION(fn) return shape_text_limit_fraction(rm_numconv_##fn, text, limit);
#define XLL_BODY_NUM_FRACTION(fn) return shape_num_fraction(rm_numconv_##fn, value);
#define XLL_BODY_NUM_LIMIT_FRACTION(fn) return shape_num_limit_fraction(rm_numconv_##fn, value, limit);
#define XLL_BODY_EXACT_FRACTION(fn) return shape_exact_fraction(rm_numconv_##fn, num, den, limit);
#define XLL_BODY_WRITE_FRACTION(fn) return shape_write_fraction(rm_numconv_##fn, num, den);
#define XLL_BODY_WRITE_INCHES(fn) return shape_write_inches(rm_numconv_##fn, inches, limit);
#define XLL_BODY_PARTS(fn) return shape_parts(value, limit);
#define XLL_BODY_LIMIT_NUM(fn) return shape_num_limit_num(value, limit);
#define XLL_BODY_DEN_FLAG(fn) return shape_den_flag(den);
#define XLL_BODY_DEN_DIGITS(fn) return shape_den_digits(den);
#define XLL_BODY_DECIMAL_TEXT(fn) return shape_decimal_text(num, den, digits, rounding);

#define XLL_UDF(fn, name, shape, help) \
    XLL_PROTO(fn, shape) \
    { \
        XLL_BODY_##shape(fn) \
    }
XLL_UDF_LIST
#undef XLL_UDF
