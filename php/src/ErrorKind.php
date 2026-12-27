<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** The kind of an error of the C library. */
enum ErrorKind: string
{
    case Invalid = 'INVALID';
    case Length = 'LENGTH';
    case Overflow = 'OVERFLOW';
    case Null = 'NULL';
    case Internal = 'INTERNAL';

    /** Map a status code of the C library to a kind. An unknown code gives Internal. */
    public static function fromCode(int $code): self
    {
        return match ($code) {
            1 => self::Invalid,
            2 => self::Length,
            3 => self::Overflow,
            4 => self::Null,
            default => self::Internal,
        };
    }
}
