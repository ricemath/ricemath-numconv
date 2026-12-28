<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** A fraction. Both parts are decimal strings. The denominator is 1 or more. */
final readonly class Fraction
{
    public function __construct(
        public string $numerator,
        public string $denominator,
    ) {
    }
}
