<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/** Convert decimal strings to 128-bit pairs and back. It uses four limbs of 32 bits and no extension. */
final class Int128
{
    private const MASK = 0xFFFFFFFF;

    /**
     * Split a decimal text into four limbs (low first) and a sign.
     *
     * @return array{0: list<int>, 1: bool}
     */
    private static function limbs(int|string $value, string $name): array
    {
        $text = is_int($value) ? (string) $value : $value;
        if (preg_match('/^([+-]?)([0-9]+)$/D', $text, $m) !== 1) {
            throw new NumconvException(ErrorKind::Invalid, $name, 'must be a decimal integer', 0, 0);
        }
        $limbs = [0, 0, 0, 0];
        foreach (str_split($m[2]) as $digit) {
            $carry = (int) $digit;
            for ($i = 0; $i < 4; $i++) {
                $product = $limbs[$i] * 10 + $carry;
                $limbs[$i] = $product & self::MASK;
                $carry = $product >> 32;
            }
            if ($carry !== 0) {
                throw new NumconvException(ErrorKind::Overflow, $name, 'does not fit 128 bits', 0, 0);
            }
        }
        return [$limbs, $m[1] === '-'];
    }

    /**
     * Return the pair [high, low] of a signed 128-bit value. The numbers are signed 64-bit PHP ints.
     *
     * @return array{0: int, 1: int}
     */
    public static function signed(int|string $value, string $name = 'value'): array
    {
        [$limbs, $negative] = self::limbs($value, $name);
        $top = $limbs[3] >> 31;
        $isMin = $negative && $limbs[3] === 0x80000000 && $limbs[2] === 0 && $limbs[1] === 0 && $limbs[0] === 0;
        if ($top !== 0 && !$isMin) {
            throw new NumconvException(ErrorKind::Overflow, $name, 'does not fit a signed 128-bit integer', 0, 0);
        }
        if ($negative) {
            $carry = 1;
            for ($i = 0; $i < 4; $i++) {
                $sum = ((~$limbs[$i]) & self::MASK) + $carry;
                $limbs[$i] = $sum & self::MASK;
                $carry = $sum >> 32;
            }
        }
        return self::pair($limbs);
    }

    /**
     * Return the pair [high, low] of an unsigned 128-bit value.
     *
     * @return array{0: int, 1: int}
     */
    public static function unsigned(int|string $value, string $name = 'value'): array
    {
        [$limbs, $negative] = self::limbs($value, $name);
        if ($negative && $limbs !== [0, 0, 0, 0]) {
            throw new NumconvException(ErrorKind::Overflow, $name, 'does not fit an unsigned 128-bit integer', 0, 0);
        }
        return self::pair($limbs);
    }

    /**
     * @param list<int> $limbs
     * @return array{0: int, 1: int}
     */
    private static function pair(array $limbs): array
    {
        return [($limbs[3] << 32) | $limbs[2], ($limbs[1] << 32) | $limbs[0]];
    }

    /** Make the decimal text of a signed pair. */
    public static function toSigned(int $high, int $low): string
    {
        $limbs = self::fromPair($high, $low);
        $negative = $high < 0;
        if ($negative) {
            $carry = 1;
            for ($i = 0; $i < 4; $i++) {
                $sum = ((~$limbs[$i]) & self::MASK) + $carry;
                $limbs[$i] = $sum & self::MASK;
                $carry = $sum >> 32;
            }
        }
        return ($negative ? '-' : '') . self::decimal($limbs);
    }

    /** Make the decimal text of an unsigned pair. */
    public static function toUnsigned(int $high, int $low): string
    {
        return self::decimal(self::fromPair($high, $low));
    }

    /**
     * @return list<int>
     */
    private static function fromPair(int $high, int $low): array
    {
        return [$low & self::MASK, ($low >> 32) & self::MASK, $high & self::MASK, ($high >> 32) & self::MASK];
    }

    /**
     * @param list<int> $limbs
     */
    private static function decimal(array $limbs): string
    {
        $digits = '';
        while ($limbs !== [0, 0, 0, 0]) {
            $remainder = 0;
            for ($i = 3; $i >= 0; $i--) {
                $current = ($remainder << 32) | $limbs[$i];
                $limbs[$i] = intdiv($current, 10);
                $remainder = $current % 10;
            }
            $digits = $remainder . $digits;
        }
        return $digits === '' ? '0' : $digits;
    }
}
