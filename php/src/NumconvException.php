<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** The one exception of the package. It has the fields of the error detail of the C library. */
final class NumconvException extends \RuntimeException
{
    public function __construct(
        public readonly ErrorKind $kind,
        public readonly string $argument,
        public readonly string $reason,
        public readonly int $expected = 0,
        public readonly int $found = 0,
    ) {
        parent::__construct($kind->value . ': ' . $argument . ': ' . $reason);
    }
}
