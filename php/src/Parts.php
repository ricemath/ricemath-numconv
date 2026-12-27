<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** A whole part and a fraction part that is not reduced. All three are decimal strings. */
final readonly class Parts
{
    public function __construct(
        public string $whole,
        public string $numerator,
        public string $denominator,
    ) {
    }
}
