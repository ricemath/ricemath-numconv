/* The list of the UDFs. One line per UDF: XLL_UDF(c function, Excel name, shape, help).
 * The C function is rm_numconv_<name>, the UDF is xll_<name>, the Excel name is NUMCONV.<NAME>. */
#ifndef RICEMATH_XLL_UDF_LIST_H
#define RICEMATH_XLL_UDF_LIST_H

/* Shapes: the registration type text and the argument names. Q is an XLOPER12, B a double. */
#define XLL_SHAPE_TYPE_TEXT_NUM "QQ$"
#define XLL_SHAPE_ARGS_TEXT_NUM "text"
#define XLL_SHAPE_TYPE_TEXT_BASE_NUM "QQB$"
#define XLL_SHAPE_ARGS_TEXT_BASE_NUM "text,base"
#define XLL_SHAPE_TYPE_NUM_BASE_TEXT "QBB$"
#define XLL_SHAPE_ARGS_NUM_BASE_TEXT "value,base"
#define XLL_SHAPE_TYPE_NUM_TEXT_SIGNED "QB$"
#define XLL_SHAPE_ARGS_NUM_TEXT_SIGNED "value"
#define XLL_SHAPE_TYPE_NUM_TEXT_UNSIGNED "QB$"
#define XLL_SHAPE_ARGS_NUM_TEXT_UNSIGNED "value"
#define XLL_SHAPE_TYPE_NUM_TEXT_SHORT "QB$"
#define XLL_SHAPE_ARGS_NUM_TEXT_SHORT "value"
#define XLL_SHAPE_TYPE_TEXT_SHORT "QQ$"
#define XLL_SHAPE_ARGS_TEXT_SHORT "text"
#define XLL_SHAPE_TYPE_TEXT_FRACTION "QQ$"
#define XLL_SHAPE_ARGS_TEXT_FRACTION "text"
#define XLL_SHAPE_TYPE_TEXT_LIMIT_FRACTION "QQB$"
#define XLL_SHAPE_ARGS_TEXT_LIMIT_FRACTION "text,limit"
#define XLL_SHAPE_TYPE_NUM_FRACTION "QB$"
#define XLL_SHAPE_ARGS_NUM_FRACTION "value"
#define XLL_SHAPE_TYPE_NUM_LIMIT_FRACTION "QBB$"
#define XLL_SHAPE_ARGS_NUM_LIMIT_FRACTION "value,limit"
#define XLL_SHAPE_TYPE_EXACT_FRACTION "QBBB$"
#define XLL_SHAPE_ARGS_EXACT_FRACTION "num,den,limit"
#define XLL_SHAPE_TYPE_WRITE_FRACTION "QBB$"
#define XLL_SHAPE_ARGS_WRITE_FRACTION "num,den"
#define XLL_SHAPE_TYPE_WRITE_INCHES "QBB$"
#define XLL_SHAPE_ARGS_WRITE_INCHES "inches,limit"
#define XLL_SHAPE_TYPE_PARTS "QBB$"
#define XLL_SHAPE_ARGS_PARTS "value,limit"
#define XLL_SHAPE_TYPE_LIMIT_NUM "QBB$"
#define XLL_SHAPE_ARGS_LIMIT_NUM "value,limit"
#define XLL_SHAPE_TYPE_DEN_FLAG "QB$"
#define XLL_SHAPE_ARGS_DEN_FLAG "den"
#define XLL_SHAPE_TYPE_DEN_DIGITS "QB$"
#define XLL_SHAPE_ARGS_DEN_DIGITS "den"
#define XLL_SHAPE_TYPE_DECIMAL_TEXT "QBBBB$"
#define XLL_SHAPE_ARGS_DECIMAL_TEXT "num,den,digits,rounding"

#define XLL_UDF_LIST \
    XLL_UDF(parse_cardinal, PARSE_CARDINAL, TEXT_NUM, \
            "Number of an English cardinal text (a count, no unit)") \
    XLL_UDF(write_radix, WRITE_RADIX, NUM_BASE_TEXT, \
            "Digits of an integer in a base from 2 to 36 (value: a count; base: a digit count)") \
    XLL_UDF(parse_radix, PARSE_RADIX, TEXT_BASE_NUM, \
            "Integer of a digit text in a base from 2 to 36 (base: a digit count)") \
    XLL_UDF(write_negative_radix, WRITE_NEGATIVE_RADIX, NUM_BASE_TEXT, \
            "Digits of an integer in a negative base (value: a count; base: the digit count)") \
    XLL_UDF(parse_negative_radix, PARSE_NEGATIVE_RADIX, TEXT_BASE_NUM, \
            "Integer of a digit text in a negative base (base: the digit count)") \
    XLL_UDF(write_balanced_ternary, WRITE_BALANCED_TERNARY, NUM_TEXT_SIGNED, \
            "Balanced ternary digits of an integer (value: a count)") \
    XLL_UDF(parse_balanced_ternary, PARSE_BALANCED_TERNARY, TEXT_NUM, \
            "Integer of a balanced ternary text (a count, no unit)") \
    XLL_UDF(write_roman, WRITE_ROMAN, NUM_TEXT_SHORT, \
            "Roman numeral of an integer from 1 to 3999 (value: a count)") \
    XLL_UDF(parse_roman, PARSE_ROMAN, TEXT_SHORT, \
            "Integer of a Roman numeral text (a count, no unit)") \
    XLL_UDF(write_cardinal, WRITE_CARDINAL, NUM_TEXT_SIGNED, \
            "English cardinal text of an integer (value: a count)") \
    XLL_UDF(write_ordinal, WRITE_ORDINAL, NUM_TEXT_UNSIGNED, \
            "English ordinal text of a whole number (value: a count)") \
    XLL_UDF(write_ordinal_number, WRITE_ORDINAL_NUMBER, NUM_TEXT_UNSIGNED, \
            "Ordinal number with its suffix, such as 21st (value: a count)") \
    XLL_UDF(decimal_text_to_fraction, DECIMAL_TEXT_TO_FRACTION, TEXT_FRACTION, \
            "Exact fraction n/d of a decimal text such as 0.125 (no unit)") \
    XLL_UDF(float_to_fraction_exact, FLOAT_TO_FRACTION_EXACT, NUM_FRACTION, \
            "Exact fraction n/d of a number (no unit)") \
    XLL_UDF(best_fraction, BEST_FRACTION, NUM_LIMIT_FRACTION, \
            "Nearest fraction n/d of a number (limit: the largest denominator, a count)") \
    XLL_UDF(best_fraction_exact, BEST_FRACTION_EXACT, EXACT_FRACTION, \
            "Nearest fraction n/d of num/den (limit: the largest denominator, a count)") \
    XLL_UDF(best_fraction_text, BEST_FRACTION_TEXT, TEXT_LIMIT_FRACTION, \
            "Nearest fraction n/d of a decimal text (limit: the largest denominator, a count)") \
    XLL_UDF(nearest_fraction_of, NEAREST_FRACTION_OF, PARTS, \
            "Whole number and fraction of a number for a fixed denominator (text: whole num/den)") \
    XLL_UDF(nearest_fraction_error, NEAREST_FRACTION_ERROR, LIMIT_NUM, \
            "Distance of a number to the nearest fraction with a fixed denominator (same unit as the number)") \
    XLL_UDF(write_mixed, WRITE_MIXED, WRITE_FRACTION, \
            "Mixed number text of num/den, such as 133 15/26 (counts)") \
    XLL_UDF(write_fraction, WRITE_FRACTION, WRITE_FRACTION, \
            "Fraction text n/d of num/den (counts)") \
    XLL_UDF(parse_fraction, PARSE_FRACTION, TEXT_FRACTION, \
            "Fraction n/d of a text such as 1 1/2 or a vulgar fraction (no unit)") \
    XLL_UDF(is_terminating_decimal, IS_TERMINATING_DECIMAL, DEN_FLAG, \
            "1 when 1/den has a finite decimal, else 0 (den: a count)") \
    XLL_UDF(decimal_digits_needed, DECIMAL_DIGITS_NEEDED, DEN_DIGITS, \
            "Digits after the point that 1/den needs (den: a count)") \
    XLL_UDF(fraction_to_decimal_text, FRACTION_TO_DECIMAL_TEXT, DECIMAL_TEXT, \
            "Decimal text of num/den (digits: a count; rounding: 0 half even, 1 half up, 2 toward zero)") \
    XLL_UDF(write_feet_inches, WRITE_FEET_INCHES, WRITE_INCHES, \
            "Feet, inches and fraction text of a length (inches: inches; limit: the denominator, a count)")

#endif
