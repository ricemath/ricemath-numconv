/* Harness for the XLL: a console program that plays the part of Excel. 64-bit Windows only.
 * Usage: harness.exe <xll> <fixture results file> <fixture directory>
 * It exports its own MdCallBack12, loads the XLL, checks the registration and calls each UDF. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <windows.h>

#include "ricemath_numconv.h"
#include "udf_list.h"
#include "xll_abi.h"

#define HARNESS_EXPORT __declspec(dllexport)
#define MAX_CALLS 64U
#define MAX_TEXT 128U

typedef struct Registration {
    char procedure[MAX_TEXT];
    char type_text[MAX_TEXT];
    char excel_name[MAX_TEXT];
    char category[MAX_TEXT];
} Registration;

static Registration g_calls[MAX_CALLS];
static size_t g_call_count = 0;
static int g_failures = 0;
static int g_checks = 0;
static XCHAR g_module_name[] = {7, 'h', 'a', 'r', 'n', 'e', 's', 's'};

HARNESS_EXPORT int MdCallBack12(int function, int count, XLOPER12 **opers, XLOPER12 *result);

static void check(int condition, const char *what)
{
    g_checks++;
    if (!condition) {
        g_failures++;
        (void)printf("FAIL: %s\n", what);
    }
}

static void narrow(const XLOPER12 *cell, char *target)
{
    target[0] = '\0';
    if ((cell->xltype & 0xFFFU) != (uint32_t)xltypeStr) {
        return;
    }
    size_t length = cell->val.str[0];
    if (length >= MAX_TEXT) {
        length = MAX_TEXT - 1U;
    }
    for (size_t i = 0; i < length; i++) {
        target[i] = (char)cell->val.str[i + 1U];
    }
    target[length] = '\0';
}

int MdCallBack12(int function, int count, XLOPER12 **opers, XLOPER12 *result)
{
    if (function == xlGetName && result != NULL) {
        memset(result, 0, sizeof *result);
        result->val.str = g_module_name;
        result->xltype = xltypeStr;
        return xlretSuccess;
    }
    if (function == xlfRegister && result != NULL && count >= 7 && g_call_count < MAX_CALLS) {
        Registration *entry = &g_calls[g_call_count];
        g_call_count++;
        narrow(opers[1], entry->procedure);
        narrow(opers[2], entry->type_text);
        narrow(opers[3], entry->excel_name);
        narrow(opers[6], entry->category);
        memset(result, 0, sizeof *result);
        result->val.num = (double)g_call_count;
        result->xltype = xltypeNum;
        return xlretSuccess;
    }
    if (function == xlCoerce && result != NULL && count >= 1) {
        *result = *opers[0];
        return xlretSuccess;
    }
    if (function == xlFree) {
        return xlretSuccess;
    }
    return xlretInvXlfn;
}

/* Make a counted text from an ASCII text. */
static void make_text(XLOPER12 *cell, XCHAR *buffer, const char *text)
{
    const size_t length = strlen(text);
    buffer[0] = (XCHAR)length;
    for (size_t i = 0; i < length; i++) {
        buffer[i + 1U] = (XCHAR)(unsigned char)text[i];
    }
    memset(cell, 0, sizeof *cell);
    cell->val.str = buffer;
    cell->xltype = xltypeStr;
}

typedef XLOPER12 *(*TextFn)(const XLOPER12 *);
typedef XLOPER12 *(*TextBaseFn)(const XLOPER12 *, double);
typedef XLOPER12 *(*NumBaseFn)(double, double);
typedef XLOPER12 *(*NumFn)(double);

static void (*find_udf(HMODULE module, const char *name))(void)
{
    FARPROC raw = GetProcAddress(module, name);
    check(raw != NULL, name);
    return (void (*)(void))raw;
}

static int is_number(const XLOPER12 *cell, double expected)
{
    uint64_t got = 0;
    uint64_t want = 0;
    memcpy(&got, &cell->val.num, sizeof got);
    memcpy(&want, &expected, sizeof want);
    return cell->xltype == (uint32_t)xltypeNum && got == want;
}

static int is_error(const XLOPER12 *cell, int code)
{
    return cell->xltype == (uint32_t)xltypeErr && cell->val.err == code;
}

static int is_text(const XLOPER12 *cell, const char *expected)
{
    char text[MAX_TEXT];
    narrow(cell, text);
    return (cell->xltype & 0xFFFU) == (uint32_t)xltypeStr && strcmp(text, expected) == 0;
}

/* The replay is a second source file of the harness; the gate compiles harness.c alone. */
#include "replay.c" // NOLINT(bugprone-suspicious-include): the gate builds one unit

/* The document check is a third source file of the harness, for the same reason. */
#include "docs.c" // NOLINT(bugprone-suspicious-include): the gate builds one unit

static void check_row(const char *procedure, const char *type_text, const char *excel_name)
{
    size_t seen = 0;
    for (size_t i = 0; i < g_call_count; i++) {
        if (strcmp(g_calls[i].procedure, procedure) == 0) {
            seen++;
            check(strcmp(g_calls[i].type_text, type_text) == 0, procedure);
            check(strcmp(g_calls[i].excel_name, excel_name) == 0, excel_name);
            check(strcmp(g_calls[i].category, "ricemath numconv") == 0, "category");
        }
    }
    check(seen == 1U, procedure);
}

static void check_registration(void)
{
    size_t rows = 0;
#define XLL_UDF(fn, name, shape, help) \
    check_row("xll_" #fn, XLL_SHAPE_TYPE_##shape, "NUMCONV." #name); \
    rows++;
    XLL_UDF_LIST
#undef XLL_UDF
    check(g_call_count == rows, "no extra registration");
}

static void check_more_udfs(HMODULE module);
static void check_fraction_udfs(HMODULE module);

/* The UDFs: the bits of the C function for a valid input, #NUM! for an invalid input. */
static void check_udfs(HMODULE module)
{
    XCHAR buffer[MAX_TEXT];
    XLOPER12 cell;
    uint8_t out[MAX_TEXT];
    size_t needed = 0;
    RmI128 number = {0, 0U};
    RmDetail detail;
    memset(&detail, 0, sizeof detail);

    TextFn parse_cardinal = (TextFn)find_udf(module, "xll_parse_cardinal");
    TextBaseFn parse_radix = (TextBaseFn)find_udf(module, "xll_parse_radix");
    NumBaseFn write_radix = (NumBaseFn)find_udf(module, "xll_write_radix");
    NumBaseFn write_negative = (NumBaseFn)find_udf(module, "xll_write_negative_radix");
    if (parse_cardinal == NULL || parse_radix == NULL || write_radix == NULL || write_negative == NULL) {
        return;
    }

    const char *words = "forty-two";
    make_text(&cell, buffer, words);
    check(rm_numconv_parse_cardinal((const uint8_t *)words, strlen(words), &number, &detail) == 0, "C parse_cardinal");
    check(is_number(parse_cardinal(&cell), (double)number.low), "parse_cardinal valid");
    make_text(&cell, buffer, "one one");
    check(is_error(parse_cardinal(&cell), xlerrNum), "parse_cardinal invalid");
    cell.xltype = xltypeNum;
    check(is_error(parse_cardinal(&cell), xlerrValue), "parse_cardinal not a text");

    const char *digits = "ff";
    make_text(&cell, buffer, digits);
    check(rm_numconv_parse_radix((const uint8_t *)digits, strlen(digits), 16U, &number, &detail) == 0, "C parse_radix");
    check(is_number(parse_radix(&cell, 16.0), (double)number.low), "parse_radix valid");
    check(is_error(parse_radix(&cell, 1.0), xlerrNum), "parse_radix invalid base");
    check(is_error(parse_radix(&cell, 2.5), xlerrNum), "parse_radix fractional base");

    const RmI128 value = {0, 255U};
    check(rm_numconv_write_radix(value, 16U, out, sizeof out, &needed, &detail) == 0, "C write_radix");
    out[needed] = 0U;
    check(is_text(write_radix(255.0, 16.0), (const char *)out), "write_radix valid");
    check(is_error(write_radix(255.0, 1.0), xlerrNum), "write_radix invalid base");
    check(is_error(write_radix(1e300, 10.0), xlerrNum), "write_radix too large");

    check(rm_numconv_write_negative_radix(value, 2U, out, sizeof out, &needed, &detail) == 0, "C write_negative_radix");
    out[needed] = 0U;
    check(is_text(write_negative(255.0, 2.0), (const char *)out), "write_negative_radix valid");
    check(is_error(write_negative(255.0, 1.0), xlerrNum), "write_negative_radix invalid base");
    check_more_udfs(module);
    check_fraction_udfs(module);
}

/* Compare a text UDF result with the text that a C write function made. */
static void check_written(const XLOPER12 *cell, int32_t status, const uint8_t *out, size_t needed, const char *what)
{
    check(status == 0, what);
    check(same_text(cell, (const char *)out, (int)needed), what);
}

/* The 8 UDFs of radix, roman and words: the C bits for one valid input and one invalid input. */
static void check_more_udfs(HMODULE module)
{
    XCHAR buffer[MAX_TEXT];
    XLOPER12 cell;
    uint8_t out[MAX_TEXT];
    size_t needed = 0;
    RmI128 number = {0, 0U};
    uint16_t small = 0;
    int32_t status = 0;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    NumFn write_ternary = (NumFn)find_udf(module, "xll_write_balanced_ternary");
    NumFn write_roman = (NumFn)find_udf(module, "xll_write_roman");
    NumFn write_cardinal = (NumFn)find_udf(module, "xll_write_cardinal");
    NumFn write_ordinal = (NumFn)find_udf(module, "xll_write_ordinal");
    NumFn write_ordinal_number = (NumFn)find_udf(module, "xll_write_ordinal_number");
    TextFn parse_ternary = (TextFn)find_udf(module, "xll_parse_balanced_ternary");
    TextFn parse_roman = (TextFn)find_udf(module, "xll_parse_roman");
    TextBaseFn parse_negative = (TextBaseFn)find_udf(module, "xll_parse_negative_radix");
    if (write_ternary == NULL || write_roman == NULL || write_cardinal == NULL || write_ordinal == NULL ||
        write_ordinal_number == NULL || parse_ternary == NULL || parse_roman == NULL || parse_negative == NULL) {
        return;
    }
    const RmI128 value = {0, 42U};
    const RmU128 unsigned_value = {0U, 42U};
    status = rm_numconv_write_balanced_ternary(value, out, sizeof out, &needed, &detail);
    check_written(write_ternary(42.0), status, out, needed, "write_balanced_ternary valid");
    check(is_error(write_ternary(0.5), xlerrNum), "write_balanced_ternary fraction");
    status = rm_numconv_write_roman(42U, out, sizeof out, &needed, &detail);
    check_written(write_roman(42.0), status, out, needed, "write_roman valid");
    check(is_error(write_roman(0.0), xlerrNum), "write_roman zero");
    check(is_error(write_roman(70000.0), xlerrNum), "write_roman too large");
    status = rm_numconv_write_cardinal(value, out, sizeof out, &needed, &detail);
    check_written(write_cardinal(42.0), status, out, needed, "write_cardinal valid");
    status = rm_numconv_write_ordinal(unsigned_value, out, sizeof out, &needed, &detail);
    check_written(write_ordinal(42.0), status, out, needed, "write_ordinal valid");
    check(is_error(write_ordinal(-1.0), xlerrNum), "write_ordinal negative");
    status = rm_numconv_write_ordinal_number(unsigned_value, out, sizeof out, &needed, &detail);
    check_written(write_ordinal_number(42.0), status, out, needed, "write_ordinal_number valid");

    const char *roman = "XLII";
    make_text(&cell, buffer, roman);
    check(rm_numconv_parse_roman((const uint8_t *)roman, strlen(roman), &small, &detail) == 0, "C parse_roman");
    check(is_number(parse_roman(&cell), (double)small), "parse_roman valid");
    make_text(&cell, buffer, "IIII");
    check(is_error(parse_roman(&cell), xlerrNum), "parse_roman invalid");
    const char *ternary = "+0-";
    make_text(&cell, buffer, ternary);
    check(rm_numconv_parse_balanced_ternary((const uint8_t *)ternary, strlen(ternary), &number, &detail) == 0, "C parse_balanced_ternary");
    check(is_number(parse_ternary(&cell), (double)number.low), "parse_balanced_ternary valid");
    make_text(&cell, buffer, "12");
    check(is_error(parse_ternary(&cell), xlerrNum), "parse_balanced_ternary invalid");
    const char *negative = "11011";
    make_text(&cell, buffer, negative);
    check(rm_numconv_parse_negative_radix((const uint8_t *)negative, strlen(negative), 2U, &number, &detail) == 0, "C parse_negative_radix");
    check(is_number(parse_negative(&cell, 2.0), (double)number.low), "parse_negative_radix valid");
    check(is_error(parse_negative(&cell, 1.0), xlerrNum), "parse_negative_radix invalid base");
}

typedef XLOPER12 *(*Num2Fn)(double, double);
typedef XLOPER12 *(*Num3Fn)(double, double, double);

/* The fraction UDFs: the C bits for valid inputs and one invalid input for each shape. */
static void check_fraction_udfs(HMODULE module)
{
    uint8_t out[MAX_TEXT];
    size_t needed = 0;
    RmDetail detail;
    memset(&detail, 0, sizeof detail);
    Num2Fn write_mixed = (Num2Fn)find_udf(module, "xll_write_mixed");
    Num2Fn write_fraction = (Num2Fn)find_udf(module, "xll_write_fraction");
    Num2Fn best_fraction = (Num2Fn)find_udf(module, "xll_best_fraction");
    Num3Fn best_exact = (Num3Fn)find_udf(module, "xll_best_fraction_exact");
    NumFn terminating = (NumFn)find_udf(module, "xll_is_terminating_decimal");
    NumFn digits_needed = (NumFn)find_udf(module, "xll_decimal_digits_needed");
    TextFn from_text = (TextFn)find_udf(module, "xll_decimal_text_to_fraction");
    if (write_mixed == NULL || write_fraction == NULL || best_fraction == NULL || best_exact == NULL ||
        terminating == NULL || digits_needed == NULL || from_text == NULL) {
        return;
    }
    const RmI128 n133 = {0, 133U};
    const RmI128 n37 = {0, 37U};
    const RmU128 d26 = {0U, 26U};
    const RmU128 d16 = {0U, 16U};
    int32_t status = rm_numconv_write_mixed(n133, d26, out, sizeof out, &needed, &detail);
    check_written(write_mixed(133.0, 26.0), status, out, needed, "write_mixed valid");
    status = rm_numconv_write_fraction(n37, d16, out, sizeof out, &needed, &detail);
    check_written(write_fraction(37.0, 16.0), status, out, needed, "write_fraction valid");
    check(is_error(write_mixed(1.0, 0.0), xlerrNum) || is_error(write_mixed(1.0, 0.0), xlerrValue),
          "write_mixed zero denominator");
    check(is_error(write_fraction(1.0, -1.0), xlerrNum), "write_fraction negative denominator");
    check(same_text(best_fraction(3.141592653589793, 10.0), "22/7", 4), "best_fraction pi");
    check(is_error(best_fraction(0.5, 0.0), xlerrNum), "best_fraction zero limit");
    check(same_text(best_exact(355.0, 113.0, 10.0), "22/7", 4), "best_fraction_exact");
    check(is_number(terminating(8.0), 1.0), "is_terminating_decimal 8");
    check(is_number(terminating(3.0), 0.0), "is_terminating_decimal 3");
    check(is_number(digits_needed(8.0), 3.0), "decimal_digits_needed 8");
    check(is_error(digits_needed(-1.0), xlerrNum), "decimal_digits_needed negative");
    XCHAR buffer[MAX_TEXT];
    XLOPER12 cell;
    make_text(&cell, buffer, "0.125");
    check(same_text(from_text(&cell), "1/8", 3), "decimal_text_to_fraction 0.125");
    make_text(&cell, buffer, "banana");
    check(is_error(from_text(&cell), xlerrNum) || is_error(from_text(&cell), xlerrValue),
          "decimal_text_to_fraction invalid");
}

/* Numeric forms use C types outside the XLOPER numeric ABI. Use the shared reasons. */
static int documented_exception(const char *fixture_directory, const char *name)
{
    const char *suffix = strrchr(name, '_');
    if (suffix == NULL) {
        return 0;
    }
    char path[MAX_PATH];
    char needle[128];
    char line[512];
    (void)snprintf(path, sizeof path, "%s/../../docs/language-coverage.md", fixture_directory);
    (void)snprintf(needle, sizeof needle, "| excel-xll | `*%s` |", suffix);
    FILE *reasons = fopen(path, "r");
    if (reasons == NULL) {
        return 0;
    }
    int found = 0;
    while (fgets(line, sizeof line, reasons) != NULL) {
        found = found || strstr(line, needle) != NULL;
    }
    (void)fclose(reasons);
    return found;
}

/* Every C export of the header (no callback) must have a UDF row: scan the header, name the gap. */
static void check_exports(const char *fixture_directory)
{
    char path[MAX_PATH];
    char line[512];
    (void)snprintf(path, sizeof path, "%s/../../capi/include/ricemath_numconv.h", fixture_directory);
    FILE *header = fopen(path, "r");
    check(header != NULL, "the C header opens");
    if (header == NULL) {
        return;
    }
    static const char prefix[] = "int32_t rm_numconv_";
    while (fgets(line, sizeof line, header) != NULL) {
        const char *start = strstr(line, prefix);
        char *end = start == NULL ? NULL : strchr(start, '(');
        if (end == NULL || strstr(line, "(*") != NULL) {
            continue;
        }
        *end = '\0';
        if (documented_exception(fixture_directory, &start[sizeof prefix - 1U])) {
            continue;
        }
        char procedure[MAX_TEXT];
        (void)snprintf(procedure, sizeof procedure, "xll_%s", &start[sizeof prefix - 1U]);
        int found = 0;
        for (size_t i = 0; i < g_call_count; i++) {
            found = found || strcmp(g_calls[i].procedure, procedure) == 0;
        }
        if (!found) {
            (void)printf("FAIL: no UDF row for the C export rm_numconv_%s\n", &start[sizeof prefix - 1U]);
        }
        check(found, "every C export has a UDF row");
    }
    (void)fclose(header);
}

int main(int argc, char **argv)
{
    if (argc < 4) {
        (void)printf("usage: harness <xll> <fixture results> <fixture directory>\n");
        return 2;
    }
    WCHAR wide[MAX_PATH];
    if (MultiByteToWideChar(CP_UTF8, 0, argv[1], -1, wide, MAX_PATH) == 0) {
        (void)printf("FAIL: bad path\n");
        return 1;
    }
    HMODULE module = LoadLibraryW(wide);
    check(module != NULL, "LoadLibraryW of the XLL");
    if (module != NULL) {
        FARPROC open_raw = GetProcAddress(module, "xlAutoOpen");
        check(open_raw != NULL, "xlAutoOpen is exported");
        if (open_raw != NULL) {
            void (*generic)(void) = (void (*)(void))open_raw;
            int (*auto_open)(void) = (int (*)(void))generic;
            check(auto_open() == 1, "xlAutoOpen returns 1");
            check_registration();
            check_udfs(module);
            run_replay(module, argv[2]);
            check_docs(module, "docs/excel-xll.md");
            check_exports(argv[3]);
        }
    }
    (void)printf("harness: %d checks, %d failures\n", g_checks, g_failures);
    return g_failures == 0 ? 0 : 1;
}
