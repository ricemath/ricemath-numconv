#ifndef NUMCONV_XLL_TESTS_REPLAY_H
#define NUMCONV_XLL_TESTS_REPLAY_H

/* Replay of the fixture results through the UDFs. This file is part of harness.c (it is included
 * there) and uses its helpers: check, make_text, is_number, is_error and the UDF pointer types.
 * Line format: see the section "Fixture results file" of docs/c-api.md. */

#define REPLAY_LINE 4096U
#define REPLAY_FIELDS 8U
#define REPLAY_SHOWN 10
#define REPLAY_EXACT 9007199254740992LL
#define REPLAY_MAX_DIGITS 16U

typedef enum ReplayKind { KIND_WRITE_ONE, KIND_WRITE_TWO, KIND_PARSE_ONE } ReplayKind;

typedef struct ReplayRoute {
    const char *fixture_name;
    const char *udf;
    ReplayKind kind;
} ReplayRoute;

/* The fixture function names that a UDF answers. A name with no row here is counted, not failed. */
static const ReplayRoute k_routes[] = {
    {"roman", "xll_write_roman", KIND_WRITE_ONE},
    {"cardinal", "xll_write_cardinal", KIND_WRITE_ONE},
    {"ordinal", "xll_write_ordinal", KIND_WRITE_ONE},
    {"ordinal_number", "xll_write_ordinal_number", KIND_WRITE_ONE},
    {"balanced_ternary", "xll_write_balanced_ternary", KIND_WRITE_ONE},
    {"radix", "xll_write_radix", KIND_WRITE_TWO},
    {"negative_radix", "xll_write_negative_radix", KIND_WRITE_TWO},
    {"parse_roman", "xll_parse_roman", KIND_PARSE_ONE},
    {"parse_cardinal", "xll_parse_cardinal", KIND_PARSE_ONE},
    {"parse_balanced_ternary", "xll_parse_balanced_ternary", KIND_PARSE_ONE},
};

typedef struct ReplayCounts {
    long replayed;
    long unregistered;
    long skipped;
    long different;
} ReplayCounts;

static int hex_value(char digit)
{
    if (digit >= '0' && digit <= '9') {
        return digit - '0';
    }
    if (digit >= 'a' && digit <= 'f') {
        return digit - 'a' + 10;
    }
    return -1;
}

/* Decode "t<hex>" to bytes (cap - 1 at most, ASCII only). Returns the length or -1. */
static int decode_text(const char *field, char *bytes, size_t cap)
{
    if (field[0] != 't') {
        return -1;
    }
    size_t count = 0;
    for (const char *p = &field[1]; p[0] != '\0'; p += 2) {
        const int high = hex_value(p[0]);
        const int low = p[1] == '\0' ? -1 : hex_value(p[1]);
        if (high < 0 || low < 0 || count + 1U >= cap || high > 7) {
            return -1;
        }
        bytes[count] = (char)((high << 4) | low);
        count++;
    }
    bytes[count] = '\0';
    return (int)count;
}

/* Decode "i<decimal>" when its size is at most 2^53 (an exact rule: larger rows are skipped). */
static int decode_integer(const char *field, double *value)
{
    if (field[0] != 'i') {
        return 0;
    }
    const char *digits = &field[1];
    const size_t length = strlen(digits) - (digits[0] == '-' ? 1U : 0U);
    if (length == 0U || length > REPLAY_MAX_DIGITS) {
        return 0;
    }
    const long long number = strtoll(digits, NULL, 10);
    if (number > REPLAY_EXACT || number < -REPLAY_EXACT) {
        return 0;
    }
    *value = (double)number;
    return 1;
}

static int expected_error(int status)
{
    const int invalid = status == RM_NUMCONV_INVALID || status == RM_NUMCONV_LENGTH ||
                        status == RM_NUMCONV_OVERFLOW;
    return invalid ? xlerrNum : xlerrValue;
}

/* Does a UDF text result equal the bytes? */
static int same_text(const XLOPER12 *cell, const char *bytes, int length)
{
    if ((cell->xltype & 0xFFFU) != (uint32_t)xltypeStr || cell->val.str[0] != (XCHAR)length) {
        return 0;
    }
    for (int i = 0; i < length; i++) {
        if (cell->val.str[i + 1] != (XCHAR)(unsigned char)bytes[i]) {
            return 0;
        }
    }
    return 1;
}

static int split_fields(char *line, char **fields)
{
    size_t count = 0;
    char *cursor = line;
    while (count < REPLAY_FIELDS) {
        fields[count] = cursor;
        count++;
        char *tab = strchr(cursor, '\t');
        if (tab == NULL) {
            break;
        }
        *tab = '\0';
        cursor = &tab[1];
    }
    return count == REPLAY_FIELDS;
}

/* Replay a parse line: the text argument, a number or an error result. */
static int replay_parse(void (*udf)(void), char **fields, int status)
{
    char text[MAX_TEXT] = {0};
    XCHAR buffer[MAX_TEXT];
    XLOPER12 cell;
    double expected = 0.0;
    if (decode_text(fields[4], text, sizeof text) < 0) {
        return -1;
    }
    make_text(&cell, buffer, text);
    const XLOPER12 *got = ((TextFn)udf)(&cell);
    if (status != RM_NUMCONV_OK) {
        return is_error(got, expected_error(status));
    }
    return decode_integer(fields[5], &expected) ? is_number(got, expected) : -1;
}

/* Replay a write line: one or two integer arguments, a text or an error result. */
static int replay_write(void (*udf)(void), ReplayKind kind, char **fields, int status)
{
    char text[MAX_TEXT] = {0};
    double first = 0.0;
    double second = 0.0;
    char *comma = strchr(fields[4], ',');
    if (comma != NULL) {
        *comma = '\0';
    }
    if (!decode_integer(fields[4], &first) ||
        (kind == KIND_WRITE_TWO && (comma == NULL || !decode_integer(&comma[1], &second)))) {
        return -1;
    }
    const XLOPER12 *got = kind == KIND_WRITE_TWO ? ((NumBaseFn)udf)(first, second) : ((NumFn)udf)(first);
    if (status != RM_NUMCONV_OK) {
        return is_error(got, expected_error(status));
    }
    const int length = decode_text(fields[5], text, sizeof text);
    return length < 0 ? -1 : same_text(got, text, length);
}

static void count_line(const ReplayRoute *route, HMODULE module, char **fields, ReplayCounts *counts)
{
    FARPROC raw = route == NULL ? NULL : GetProcAddress(module, route->udf);
    if (raw == NULL) {
        counts->unregistered++;
        return;
    }
    void (*udf)(void) = (void (*)(void))raw;
    const int status = (int)strtol(fields[6], NULL, 10);
    const int verdict = route->kind == KIND_PARSE_ONE ? replay_parse(udf, fields, status)
                                                      : replay_write(udf, route->kind, fields, status);
    if (verdict < 0) {
        counts->skipped++;
    } else if (verdict == 1) {
        counts->replayed++;
    } else {
        counts->different++;
        if (counts->different <= REPLAY_SHOWN) {
            (void)printf("DIFFERENT: %s status %s\n", fields[3], fields[6]);
        }
    }
}

/* f64 lines: only a registered UDF with a number result can answer them (none has one yet). */
static const ReplayRoute *find_route(const char *name, const char *type)
{
    if (strcmp(type, "text") != 0) {
        return NULL;
    }
    const size_t length = strcspn(name, ":");
    for (size_t i = 0; i < sizeof k_routes / sizeof k_routes[0]; i++) {
        if (strlen(k_routes[i].fixture_name) == length &&
            strncmp(k_routes[i].fixture_name, name, length) == 0) {
            return &k_routes[i];
        }
    }
    return NULL;
}

/* Replay every R line of the results file. A missing file or a wrong END count fails. */
static void run_replay(HMODULE module, const char *path)
{
    FILE *file = fopen(path, "r");
    check(file != NULL, "the fixture results file opens");
    if (file == NULL) {
        return;
    }
    ReplayCounts counts = {0, 0, 0, 0};
    char line[REPLAY_LINE];
    long lines = 0;
    long declared = -1;
    while (fgets(line, sizeof line, file) != NULL) {
        char *fields[REPLAY_FIELDS];
        char *eol = strpbrk(line, "\r\n");
        if (eol != NULL) {
            *eol = '\0';
        }
        if (strncmp(line, "END ", 4) == 0) {
            declared = strtol(&line[4], NULL, 10);
        } else if (line[0] == 'R' && split_fields(line, fields)) {
            lines++;
            count_line(find_route(fields[3], fields[1]), module, fields, &counts);
        }
    }
    (void)fclose(file);
    check(declared == lines && lines > 0, "the results file ends with the right END count");
    check(counts.different == 0, "every replayed line gives the same result");
    (void)printf("replay: %ld lines, %ld replayed, %ld of unregistered functions, %ld skipped, %ld different\n",
                 lines, counts.replayed, counts.unregistered, counts.skipped, counts.different);
}

#endif /* NUMCONV_XLL_TESTS_REPLAY_H */
