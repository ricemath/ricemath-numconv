<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** A decimal text, and whether no digit was lost. */
final readonly class DecimalText
{
    public function __construct(
        public string $text,
        public bool $exact,
    ) {
    }
}
