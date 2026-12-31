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

static void smoke_number_types(void)
{
    RmI128 num = {0, 0};
    RmU128 den = {0, 0};
    rm_ratio out = {0, 1};
    const rm_ratio x = {3, 8};
    const rm_ratio mixed = {23, 10};
    assert(rm_numconv_float_to_fraction_exact_f32(0.5f, &num, &den, NULL) == 0);
    assert(num.high == 0 && num.low == 1 && den.high == 0 && den.low == 2);
    assert(rm_numconv_best_fraction_ratio(x, 10, &out, NULL) == 0);
    assert(out.num == 3 && out.den == 8);
    assert(rm_numconv_nearest_fraction_of_ratio(mixed, 16, &out, NULL) == 0);
    assert(out.num == 37 && out.den == 16);
    assert(rm_numconv_best_fraction_i64(3, 10, &out, NULL) == 0);
    assert(out.num == 3 && out.den == 1);
    assert(rm_numconv_best_fraction_i64(INT64_C(9007199254740993), 10, &out, NULL)
           == RM_NUMCONV_INVALID);
    assert(out.num == 3 && out.den == 1);
}

int main(void)
{
    smoke_roman();
    smoke_words();
    smoke_radix();
    smoke_number_types();
    return 0;
}
