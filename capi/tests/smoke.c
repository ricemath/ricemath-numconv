#include "ricemath_numconv.h"
#include <assert.h>

static void smoke_roman(void)
{
    uint8_t out[32] = {0};
    size_t needed = 0;
    uint16_t parsed = 0;
    assert(rm_numconv_write_roman(1994, out, sizeof out, &needed, NULL) == 0);
    assert(rm_numconv_parse_roman(out, needed, &parsed, NULL) == 0);
    assert(parsed == 1994);
}

static void smoke_words(void)
{
    const RmI128 value = {0, 21};
    const RmU128 ordinal = {0, 21};
    RmI128 parsed = {0, 0};
    uint8_t out[1024] = {0};
    size_t needed = 0;
    assert(rm_numconv_write_cardinal(value, out, sizeof out, &needed, NULL) == 0);
    assert(rm_numconv_parse_cardinal(out, needed, &parsed, NULL) == 0);
    assert(parsed.high == value.high && parsed.low == value.low);
    assert(rm_numconv_write_ordinal(ordinal, out, sizeof out, &needed, NULL) == 0);
    assert(needed > 0);
    assert(rm_numconv_write_ordinal_number(ordinal, out, sizeof out, &needed, NULL) == 0);
    assert(needed > 0);
}

static void smoke_radix(void)
{
    const RmI128 value = {-1, UINT64_MAX};
    RmI128 parsed = {0, 0};
    uint8_t out[129] = {0};
    size_t needed = 0;
    assert(rm_numconv_write_radix(value, 16, out, sizeof out, &needed, NULL) == 0);
    assert(rm_numconv_parse_radix(out, needed, 16, &parsed, NULL) == 0);
    assert(parsed.high == value.high && parsed.low == value.low);
    assert(rm_numconv_write_negative_radix(value, 2, out, sizeof out, &needed, NULL) == 0);
    assert(rm_numconv_parse_negative_radix(out, needed, 2, &parsed, NULL) == 0);
    assert(parsed.high == value.high && parsed.low == value.low);
    assert(rm_numconv_write_balanced_ternary(value, out, sizeof out, &needed, NULL) == 0);
    assert(rm_numconv_parse_balanced_ternary(out, needed, &parsed, NULL) == 0);
    assert(parsed.high == value.high && parsed.low == value.low);
}

int main(void)
{
    smoke_roman();
    smoke_words();
    smoke_radix();
    return 0;
}
