<?php

declare(strict_types=1);

namespace RiceMath\Numconv;

/**
 * Numbers as text and text as numbers, with the C library.
 *
 * Values of 128 bits are decimal strings (an int is also accepted). Every method uses its own
 * memory. A failure throws NumconvException.
 */
final class Numconv
{
    private function __construct()
    {
    }

    private static function ffi(): \FFI
    {
        return Loader::ffi();
    }

    private static function failure(int $status, \FFI\CData $detail): NumconvException
    {
        $text = static function (mixed $pointer, int $length): string {
            if ($pointer === null || $length === 0) {
                return '';
            }
            return \FFI::string($pointer, $length);
        };
        return new NumconvException(
            ErrorKind::fromCode($status),
            $text($detail->argument, (int) $detail->argument_len),
            $text($detail->reason, (int) $detail->reason_len),
            (int) $detail->expected,
            (int) $detail->found,
        );
    }

    private static function u64(int $value, string $name): int
    {
        if ($value < 0) {
            throw new NumconvException(ErrorKind::Overflow, $name, 'must be 0 or more', 0, 0);
        }
        return $value;
    }

    private static function signedValue(\FFI $ffi, int|string $value): \FFI\CData
    {
        [$high, $low] = Int128::signed($value);
        $cell = $ffi->new('RmI128');
        $cell->high = $high;
        $cell->low = $low;
        return $cell;
    }

    private static function unsignedValue(\FFI $ffi, int|string $value, string $name = 'value'): \FFI\CData
    {
        [$high, $low] = Int128::unsigned($value, $name);
        $cell = $ffi->new('RmU128');
        $cell->high = $high;
        $cell->low = $low;
        return $cell;
    }

    /** Copy text into a byte buffer. The buffer has at least one byte. */
    private static function bytes(\FFI $ffi, string $text): \FFI\CData
    {
        $length = strlen($text);
        $buffer = $ffi->new('uint8_t[' . max($length, 1) . ']');
        if ($length > 0) {
            \FFI::memcpy($buffer, $text, $length);
        }
        return $buffer;
    }

    /**
     * Call a writer in two passes: the size first, then the bytes.
     *
     * @param list<mixed> $head the arguments before the out buffer
     * @param list<mixed> $tail the arguments after the size and the needed cell
     */
    private static function writeText(string $name, array $head, array $tail = []): string
    {
        $ffi = self::ffi();
        $function = 'rm_numconv_' . $name;
        $needed = $ffi->new('size_t[1]');
        $detail = $ffi->new('RmDetail');
        $status = $ffi->$function(...$head, ...[null, 0, $needed, ...$tail, \FFI::addr($detail)]);
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        $length = (int) $needed[0];
        $out = $ffi->new('uint8_t[' . max($length, 1) . ']');
        $status = $ffi->$function(...$head, ...[$out, $length, $needed, ...$tail, \FFI::addr($detail)]);
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return $length === 0 ? '' : \FFI::string($out, $length);
    }

    private static function parseSigned(string $name, string $text, ?int $base): string
    {
        $ffi = self::ffi();
        $function = 'rm_numconv_' . $name;
        $out = $ffi->new('RmI128[1]');
        $detail = $ffi->new('RmDetail');
        $input = self::bytes($ffi, $text);
        $status = $base === null
            ? $ffi->$function($input, strlen($text), $out, \FFI::addr($detail))
            : $ffi->$function($input, strlen($text), $base, $out, \FFI::addr($detail));
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return Int128::toSigned($out[0]->high, $out[0]->low);
    }

    private static function intBase(int $base, string $name): int
    {
        if ($base < 0 || $base > 0xFFFFFFFF) {
            throw new NumconvException(ErrorKind::Overflow, $name, 'does not fit an unsigned 32-bit integer', 0, 0);
        }
        return $base;
    }

    /** Write a Roman numeral. The value is 1 to 3999. */
    public static function writeRoman(int $value): string
    {
        if ($value < 0 || $value > 65535) {
            throw new NumconvException(ErrorKind::Overflow, 'value', 'does not fit an unsigned 16-bit integer', 0, 0);
        }
        return self::writeText('write_roman', [$value]);
    }

    /** Read a strict Roman numeral. */
    public static function parseRoman(string $text): int
    {
        $ffi = self::ffi();
        $out = $ffi->new('uint16_t[1]');
        $detail = $ffi->new('RmDetail');
        $status = $ffi->rm_numconv_parse_roman(self::bytes($ffi, $text), strlen($text), $out, \FFI::addr($detail));
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return (int) $out[0];
    }

    /** Write the English name of a signed 128-bit integer. */
    public static function writeCardinal(int|string $value): string
    {
        return self::writeText('write_cardinal', [self::signedValue(self::ffi(), $value)]);
    }

    /** Read the exact English form that writeCardinal gives. Returns a decimal string. */
    public static function parseCardinal(string $text): string
    {
        return self::parseSigned('parse_cardinal', $text, null);
    }

    /** Write the English ordinal name of an unsigned 128-bit integer. */
    public static function writeOrdinal(int|string $value): string
    {
        return self::writeText('write_ordinal', [self::unsignedValue(self::ffi(), $value)]);
    }

    /** Write the ordinal digits of an unsigned 128-bit integer, such as 21st. */
    public static function writeOrdinalNumber(int|string $value): string
    {
        return self::writeText('write_ordinal_number', [self::unsignedValue(self::ffi(), $value)]);
    }

    /** Write a signed 128-bit integer in base 2 to 36. */
    public static function writeRadix(int|string $value, int $base): string
    {
        return self::writeText(
            'write_radix',
            [self::signedValue(self::ffi(), $value), self::intBase($base, 'base')],
        );
    }

    /** Read digits in base 2 to 36. Returns a decimal string. */
    public static function parseRadix(string $text, int $base): string
    {
        return self::parseSigned('parse_radix', $text, self::intBase($base, 'base'));
    }

    /** Write digits in base -base. The size is 2 to 36. */
    public static function writeNegativeRadix(int|string $value, int $base): string
    {
        return self::writeText(
            'write_negative_radix',
            [self::signedValue(self::ffi(), $value), self::intBase($base, 'base')],
        );
    }

    /** Read digits in base -base. Returns a decimal string. */
    public static function parseNegativeRadix(string $text, int $base): string
    {
        return self::parseSigned('parse_negative_radix', $text, self::intBase($base, 'base'));
    }

    /** Write balanced ternary with the digits -, 0 and +. */
    public static function writeBalancedTernary(int|string $value): string
    {
        return self::writeText('write_balanced_ternary', [self::signedValue(self::ffi(), $value)]);
    }

    /** Read balanced ternary. Returns a decimal string. */
    public static function parseBalancedTernary(string $text): string
    {
        return self::parseSigned('parse_balanced_ternary', $text, null);
    }

    /**
     * Call a function that gives a fraction.
     *
     * @param string $name the name of the C function without its prefix
     * @param list<mixed> $head the arguments before the two result cells
     */
    private static function fraction(string $name, array $head): Fraction
    {
        $ffi = self::ffi();
        $function = 'rm_numconv_' . $name;
        $num = $ffi->new('RmI128[1]');
        $den = $ffi->new('RmU128[1]');
        $detail = $ffi->new('RmDetail');
        $status = $ffi->$function(...$head, ...[$num, $den, \FFI::addr($detail)]);
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return new Fraction(
            Int128::toSigned($num[0]->high, $num[0]->low),
            Int128::toUnsigned($den[0]->high, $den[0]->low),
        );
    }

    /** Read a decimal text such as 1.50 as an exact fraction. */
    public static function decimalTextToFraction(string $text): Fraction
    {
        return self::fraction('decimal_text_to_fraction', [self::bytes(self::ffi(), $text), strlen($text)]);
    }

    /** Give the exact fraction of a float. */
    public static function floatToFractionExact(float $x): Fraction
    {
        return self::fraction('float_to_fraction_exact', [$x]);
    }

    /** Give the nearest fraction with a denominator of at most maxDenominator. */
    public static function bestFraction(float $x, int $maxDenominator): Fraction
    {
        return self::fraction('best_fraction', [$x, self::u64($maxDenominator, 'max_denominator')]);
    }

    /** Give the same for an exact fraction. */
    public static function bestFractionExact(int|string $numerator, int|string $denominator, int $maxDenominator): Fraction
    {
        $ffi = self::ffi();
        return self::fraction('best_fraction_exact', [
            self::signedValue($ffi, $numerator),
            self::unsignedValue($ffi, $denominator, 'denominator'),
            self::u64($maxDenominator, 'max_denominator'),
        ]);
    }

    /** Give the same for a decimal text. */
    public static function bestFractionText(string $text, int $maxDenominator): Fraction
    {
        return self::fraction('best_fraction_text', [
            self::bytes(self::ffi(), $text),
            strlen($text),
            self::u64($maxDenominator, 'max_denominator'),
        ]);
    }

    /** Give the whole part and the fraction part of x for a fixed denominator. Not reduced. */
    public static function nearestFractionOf(float $x, int $denominator): Parts
    {
        $ffi = self::ffi();
        $whole = $ffi->new('RmI128[1]');
        $num = $ffi->new('RmI128[1]');
        $den = $ffi->new('RmU128[1]');
        $detail = $ffi->new('RmDetail');
        $status = $ffi->rm_numconv_nearest_fraction_of(
            $x,
            self::u64($denominator, 'denominator'),
            $whole,
            $num,
            $den,
            \FFI::addr($detail),
        );
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return new Parts(
            Int128::toSigned($whole[0]->high, $whole[0]->low),
            Int128::toSigned($num[0]->high, $num[0]->low),
            Int128::toUnsigned($den[0]->high, $den[0]->low),
        );
    }

    /** Give the signed error of that fraction. */
    public static function nearestFractionError(float $x, int $denominator): float
    {
        $ffi = self::ffi();
        $out = $ffi->new('double[1]');
        $detail = $ffi->new('RmDetail');
        $status = $ffi->rm_numconv_nearest_fraction_error(
            $x,
            self::u64($denominator, 'denominator'),
            $out,
            \FFI::addr($detail),
        );
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return (float) $out[0];
    }

    /** Write a mixed number such as 133 15/26. */
    public static function writeMixed(int|string $numerator, int|string $denominator): string
    {
        $ffi = self::ffi();
        return self::writeText('write_mixed', [
            self::signedValue($ffi, $numerator),
            self::unsignedValue($ffi, $denominator, 'denominator'),
        ]);
    }

    /** Write a fraction such as 37/16. */
    public static function writeFraction(int|string $numerator, int|string $denominator): string
    {
        $ffi = self::ffi();
        return self::writeText('write_fraction', [
            self::signedValue($ffi, $numerator),
            self::unsignedValue($ffi, $denominator, 'denominator'),
        ]);
    }

    /** Read 37/16 or 2 5/16. */
    public static function parseFraction(string $text): Fraction
    {
        return self::fraction('parse_fraction', [self::bytes(self::ffi(), $text), strlen($text)]);
    }

    /** Tell if the decimal form of 1/denominator is finite. */
    public static function isTerminatingDecimal(int|string $denominator): bool
    {
        $ffi = self::ffi();
        $out = $ffi->new('uint8_t[1]');
        $detail = $ffi->new('RmDetail');
        $status = $ffi->rm_numconv_is_terminating_decimal(
            self::unsignedValue($ffi, $denominator, 'denominator'),
            $out,
            \FFI::addr($detail),
        );
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return (int) $out[0] !== 0;
    }

    /** Give the digits of a finite decimal form. */
    public static function decimalDigitsNeeded(int|string $denominator): int
    {
        $ffi = self::ffi();
        $out = $ffi->new('uint32_t[1]');
        $detail = $ffi->new('RmDetail');
        $status = $ffi->rm_numconv_decimal_digits_needed(
            self::unsignedValue($ffi, $denominator, 'denominator'),
            $out,
            \FFI::addr($detail),
        );
        if ($status !== 0) {
            throw self::failure($status, $detail);
        }
        return (int) $out[0];
    }

    /** Write a fraction as decimal text with a number of digits. */
    public static function fractionToDecimalText(
        int|string $numerator,
        int|string $denominator,
        int $digits,
        Rounding $rounding,
    ): DecimalText {
        if ($digits < 0) {
            throw new NumconvException(ErrorKind::Overflow, 'digits', 'must be 0 or more', 0, 0);
        }
        $ffi = self::ffi();
        $exact = $ffi->new('uint8_t[1]');
        $text = self::writeText(
            'fraction_to_decimal_text',
            [
                self::signedValue($ffi, $numerator),
                self::unsignedValue($ffi, $denominator, 'denominator'),
                $digits,
                $rounding->value,
            ],
            [$exact],
        );
        return new DecimalText($text, (int) $exact[0] !== 0);
    }

    /** Write feet and inches such as 5' 3 7/16". */
    public static function writeFeetInches(float $totalInches, int $denominator): string
    {
        return self::writeText(
            'write_feet_inches',
            [$totalInches, self::u64($denominator, 'denominator')],
        );
    }
}
