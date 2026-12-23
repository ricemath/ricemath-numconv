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

#define XLL_UDF_LIST \
    XLL_UDF(parse_cardinal, PARSE_CARDINAL, TEXT_NUM, \
            "Number of an English cardinal text (a count, no unit)") \
    XLL_UDF(write_radix, WRITE_RADIX, NUM_BASE_TEXT, \
            "Digits of an integer in a base from 2 to 36 (value: a count; base: a digit count)") \
    XLL_UDF(parse_radix, PARSE_RADIX, TEXT_BASE_NUM, \
            "Integer of a digit text in a base from 2 to 36 (base: a digit count)") \
    XLL_UDF(write_negative_radix, WRITE_NEGATIVE_RADIX, NUM_BASE_TEXT, \
            "Digits of an integer in a negative base (value: a count; base: the digit count)")

#endif
