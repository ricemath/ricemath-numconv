#ifndef NUMCONV_XLL_TESTS_DOCS_H
#define NUMCONV_XLL_TESTS_DOCS_H

/* The document check of the XLL harness. It is a second source file of the harness: harness.c
 * includes it, because the gate compiles harness.c alone.
 * It calls the UDFs of the example, then compares the lines with the block of docs/excel-xll.md
 * that follows the marker line. It also checks that the document names each registered Excel id. */

#define DOCS_MARKER "<!-- expected output of the XLL harness example -->"
#define DOCS_FENCE "```text\n"
#define DOCS_LINES 4U
#define DOCS_LINE_SIZE 160U
#define DOCS_SHOWN 64U
#define DOCS_BUFFER 65536U

typedef struct DocsLines {
    char text[DOCS_LINES][DOCS_LINE_SIZE];
} DocsLines;

/* Write one result cell as text: a number with 12 significant digits, a text, or an error name. */
static void docs_show(const XLOPER12 *cell, char *target, size_t size)
{
    if (cell == NULL) {
        (void)snprintf(target, size, "(no result)");
    } else if ((cell->xltype & 0xFFFU) == (uint32_t)xltypeNum) {
        (void)snprintf(target, size, "%.12g", cell->val.num);
    } else if ((cell->xltype & 0xFFFU) == (uint32_t)xltypeStr) {
        char text[MAX_TEXT];
        narrow(cell, text);
        (void)snprintf(target, size, "%.*s", (int)size - 1, text);
    } else if (is_error(cell, xlerrNum)) {
        (void)snprintf(target, size, "#NUM!");
    } else if (is_error(cell, xlerrValue)) {
        (void)snprintf(target, size, "#VALUE!");
    } else {
        (void)snprintf(target, size, "(other result)");
    }
}

/* Make the example lines through the exported UDFs. */
static int docs_make_lines(HMODULE module, DocsLines *lines)
{
    XCHAR buffer[MAX_TEXT];
    XLOPER12 cell;
    char shown[DOCS_SHOWN];
    NumFn write_roman = (NumFn)find_udf(module, "xll_write_roman");
    NumBaseFn write_radix = (NumBaseFn)find_udf(module, "xll_write_radix");
    TextFn parse_cardinal = (TextFn)find_udf(module, "xll_parse_cardinal");
    if (write_roman == NULL || write_radix == NULL || parse_cardinal == NULL) {
        return 0;
    }
    docs_show(write_roman(1994.0), shown, sizeof shown);
    (void)snprintf(lines->text[0], DOCS_LINE_SIZE, "=NUMCONV.WRITE_ROMAN(1994) -> %s", shown);
    docs_show(write_radix(255.0, 16.0), shown, sizeof shown);
    (void)snprintf(lines->text[1], DOCS_LINE_SIZE, "=NUMCONV.WRITE_RADIX(255, 16) -> %s", shown);
    make_text(&cell, buffer, "forty-two");
    docs_show(parse_cardinal(&cell), shown, sizeof shown);
    (void)snprintf(lines->text[2], DOCS_LINE_SIZE, "=NUMCONV.PARSE_CARDINAL(\"forty-two\") -> %s", shown);
    docs_show(write_roman(4000.0), shown, sizeof shown);
    (void)snprintf(lines->text[3], DOCS_LINE_SIZE, "=NUMCONV.WRITE_ROMAN(4000) -> %s", shown);
    return 1;
}

/* Compare the example lines with the text block after the marker; print the first difference. */
static void docs_compare(const char *document, const DocsLines *lines)
{
    const char *marker = strstr(document, DOCS_MARKER);
    check(marker != NULL, "the document has the example marker");
    if (marker == NULL) {
        return;
    }
    const char *cursor = strstr(marker, DOCS_FENCE);
    check(cursor != NULL, "the marker is followed by a text block");
    if (cursor == NULL) {
        return;
    }
    cursor += strlen(DOCS_FENCE);
    for (size_t i = 0; i < DOCS_LINES; i++) {
        const char *end = strchr(cursor, '\n');
        const size_t length = end == NULL ? strlen(cursor) : (size_t)(end - cursor);
        const int same = strlen(lines->text[i]) == length && strncmp(lines->text[i], cursor, length) == 0;
        if (!same) {
            (void)printf("FAIL: example line %u differs\n  document: %.*s\n  harness:  %s\n", (unsigned)(i + 1U),
                         (int)length, cursor, lines->text[i]);
        }
        check(same, "example line equals the document");
        if (end == NULL) {
            return;
        }
        cursor = end + 1;
    }
    check(strncmp(cursor, "```", 3U) == 0, "the example block has no more lines");
}

/* The document check: the example block, and each registered Excel id named in the text. */
static void check_docs(HMODULE module, const char *path)
{
    static char document[DOCS_BUFFER];
    DocsLines lines;
    FILE *file = fopen(path, "rb");
    check(file != NULL, "docs/excel-xll.md opens");
    if (file == NULL) {
        return;
    }
    const size_t length = fread(document, 1U, sizeof document - 1U, file);
    (void)fclose(file);
    document[length] = '\0';
    for (size_t i = 0; i < g_call_count; i++) {
        const int named = strstr(document, g_calls[i].excel_name) != NULL;
        if (!named) {
            (void)printf("FAIL: the document does not name %s\n", g_calls[i].excel_name);
        }
        check(named, "the document names every registered Excel id");
    }
    if (docs_make_lines(module, &lines) != 0) {
        docs_compare(document, &lines);
    }
}

#endif /* NUMCONV_XLL_TESTS_DOCS_H */
