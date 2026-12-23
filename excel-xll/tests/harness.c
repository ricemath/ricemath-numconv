/* Harness for the XLL: a console program that plays the part of Excel. 64-bit Windows only.
 * Usage: harness.exe <xll> <fixture results file> <fixture directory>
 * It exports its own MdCallBack12, loads the XLL, checks the registration and calls each UDF. */
#include <stdint.h>
#include <stdio.h>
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
        }
    }
    (void)printf("harness: %d checks, %d failures\n", g_checks, g_failures);
    return g_failures == 0 ? 0 : 1;
}
