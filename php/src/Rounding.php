<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** How a decimal text rounds the last digit. The value is the code of the C library. */
enum Rounding: int
{
    case HalfEven = 0;
    case HalfUp = 1;
    case TowardZero = 2;
}
