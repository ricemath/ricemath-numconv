#include "ricemath_numconv.h"
#include <stdio.h>

int main(void)
{
    uint8_t out[16] = {0};
    size_t needed = 0;
    if (rm_numconv_write_roman(1994, out, sizeof out, &needed, NULL) != 0) {
        return 1;
    }
    if (fwrite(out, 1, needed, stdout) != needed || putchar('\n') == EOF) {
        return 1;
    }
    return 0;
}
