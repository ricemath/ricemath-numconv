/* Own declarations of the Excel C API facts that the XLL uses.
 * Source: the public Excel C API reference (interface facts only). No SDK file is used.
 * 64-bit Windows only: the layout below is the 64-bit layout. */
#ifndef RICEMATH_XLL_ABI_H
#define RICEMATH_XLL_ABI_H
#include <stddef.h>
#include <stdint.h>

#if !defined(_WIN64)
#error "excel-xll supports 64-bit Windows only"
#endif

typedef uint16_t XCHAR;

typedef struct xloper12 XLOPER12;
struct xloper12 {
    union {
        double num;
        XCHAR *str;
        int32_t w;
        int32_t xbool;
        int32_t err;
        struct {
            XLOPER12 *lparray;
            int32_t rows;
            int32_t columns;
        } array;
        unsigned char reserve[16]; /* mref, flow and bigdata members: 16 bytes at most */
    } val;
    uint32_t xltype;
};

/* Derivation: the largest member of val is 16 bytes (a pointer plus 8 bytes). xltype follows at
 * offset 16 and is 4 bytes. The union holds pointers, so the alignment is 8 and the size is 24. */
_Static_assert(offsetof(XLOPER12, xltype) == 16, "xltype is at offset 16");
_Static_assert(sizeof(XLOPER12) == 24, "XLOPER12 is 24 bytes on 64-bit Windows");
_Static_assert(sizeof(XCHAR) == 2, "XCHAR is 16 bits");

enum {
    xltypeNum = 0x0001,
    xltypeStr = 0x0002,
    xltypeBool = 0x0004,
    xltypeRef = 0x0008,
    xltypeErr = 0x0010,
    xltypeFlow = 0x0020,
    xltypeMulti = 0x0040,
    xltypeMissing = 0x0080,
    xltypeNil = 0x0100,
    xltypeSRef = 0x0400,
    xltypeInt = 0x0800,
    xlbitXLFree = 0x1000,
    xlbitDLLFree = 0x4000
};

enum {
    xlerrNull = 0,
    xlerrDiv0 = 7,
    xlerrValue = 15,
    xlerrRef = 23,
    xlerrName = 29,
    xlerrNum = 36,
    xlerrNA = 42
};

enum { xlretSuccess = 0, xlretAbort = 1, xlretInvXlfn = 2, xlretInvCount = 4, xlretInvXloper = 8 };

enum {
    xlSpecial = 0x4000,
    xlFree = 0 | xlSpecial,
    xlCoerce = 2 | xlSpecial,
    xlGetName = 9 | xlSpecial,
    xlfRegister = 149
};

/* Excel entry point, found in the host module under the name "MdCallBack12". */
typedef int (*Excel12vProc)(int xlfn, int count, XLOPER12 **opers, XLOPER12 *result);

#endif
