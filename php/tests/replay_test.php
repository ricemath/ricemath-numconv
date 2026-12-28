<?php

declare(strict_types=1);

// Given the fixtures that the Java tests replay, when each function runs, then it agrees
// with the oracle at the tolerance of the Java test.
require __DIR__ . '/bootstrap.php';

use RiceMath\Numconv\ErrorKind;
use RiceMath\Numconv\Fraction;
use RiceMath\Numconv\Numconv;
use RiceMath\Numconv\Rounding;

$used = [];

function use_function(string $name): void
{
    global $used;
    $used[$name] = true;
}

function replayValues(): int
{
    $count = 0;
    foreach (rows('values.tsv') as $f) {
        $count++;
        $function = $f[0];
        $args = explode(';', $f[1]);
        $line = implode("\t", $f);
        if (str_starts_with($function, 'parse_')) {
            $error = rejected(static function () use ($function, $args): void {
                if ($function === 'parse_roman') {
                    Numconv::parseRoman($args[0]);
                } else {
                    Numconv::parseCardinal($args[0]);
                }
            });
            use_function(camel($function));
            check(strtolower($error->kind->value) === strtolower($f[2]), "kind of $line: " . $error->kind->value);
            check($error->argument !== '' && $error->reason !== '', "detail of $line");
            continue;
        }
        $value = $args[0];
        $base = isset($args[1]) ? (int) $args[1] : 0;
        switch ($function) {
            case 'roman':
                $got = Numconv::writeRoman((int) $value);
                $back = (string) Numconv::parseRoman($f[3]);
                use_function('writeRoman');
                use_function('parseRoman');
                break;
            case 'cardinal':
                $got = Numconv::writeCardinal($value);
                $back = Numconv::parseCardinal($f[3]);
                use_function('writeCardinal');
                use_function('parseCardinal');
                break;
            case 'ordinal':
                $got = Numconv::writeOrdinal($value);
                $back = $value;
                use_function('writeOrdinal');
                break;
            case 'ordinal_number':
                $got = Numconv::writeOrdinalNumber($value);
                $back = $value;
                use_function('writeOrdinalNumber');
                break;
            case 'radix':
                $got = Numconv::writeRadix($value, $base);
                $back = Numconv::parseRadix($f[3], $base);
                use_function('writeRadix');
                use_function('parseRadix');
                break;
            case 'negative_radix':
                $got = Numconv::writeNegativeRadix($value, $base);
                $back = Numconv::parseNegativeRadix($f[3], $base);
                use_function('writeNegativeRadix');
                use_function('parseNegativeRadix');
                break;
            case 'balanced_ternary':
                $got = Numconv::writeBalancedTernary($value);
                $back = Numconv::parseBalancedTernary($f[3]);
                use_function('writeBalancedTernary');
                use_function('parseBalancedTernary');
                break;
            default:
                check(false, "unknown function $function");
        }
        check($got === $f[3], "$line gave $got");
        check($back === $value, "$line read back $back");
    }
    check($count > 4000, "too few fixtures: $count");
    return $count;
}

function same(Fraction $got, string $text): bool
{
    [$n, $d] = explode('/', $text);
    return $got->numerator === $n && $got->denominator === $d;
}

function fitsInt(string $text): bool
{
    return (string) (int) $text === $text;
}

function replayFractions(): int
{
    $count = 0;
    $denominatorFunctions = ['best_fraction', 'best_fraction_text', 'nearest_fraction_of',
        'nearest_fraction_error', 'write_feet_inches'];
    foreach (rows('fraction.tsv') as $f) {
        $count++;
        $line = implode("\t", $f);
        $a = explode(';', $f[1]);
        $value = $f[3];
        $name = $f[0];
        if (in_array($name, $denominatorFunctions, true) && !fitsInt($a[1])) {
            // A denominator above the largest PHP int is an OVERFLOW error, as in the Java binding.
            $error = rejected(static fn () => match ($name) {
                'best_fraction' => Numconv::bestFraction((float) $a[0], -1),
                'best_fraction_text' => Numconv::bestFractionText($a[0], -1),
                'nearest_fraction_of' => Numconv::nearestFractionOf((float) $a[0], -1),
                'nearest_fraction_error' => Numconv::nearestFractionError((float) $a[0], -1),
                default => Numconv::writeFeetInches((float) $a[0], -1),
            });
            check($error->kind === ErrorKind::Overflow, $line);
            continue;
        }
        switch ($name) {
            case 'decimal_text_to_fraction':
                check(same(Numconv::decimalTextToFraction($f[1]), $value), $line);
                use_function('decimalTextToFraction');
                break;
            case 'float_to_fraction_exact':
                check(same(Numconv::floatToFractionExact((float) $f[1]), $value), $line);
                use_function('floatToFractionExact');
                break;
            case 'best_fraction':
                $x = (float) $a[0];
                $got = Numconv::bestFraction($x, (int) $a[1]);
                $any = false;
                foreach (explode('|', $value) as $candidate) {
                    $any = $any || same($got, $candidate);
                }
                check($any, $line);
                $exact = Numconv::floatToFractionExact($x);
                $again = Numconv::bestFractionExact($exact->numerator, $exact->denominator, (int) $a[1]);
                check($again == $got, "exact $line");
                use_function('bestFraction');
                use_function('bestFractionExact');
                break;
            case 'best_fraction_text':
                check(same(Numconv::bestFractionText($a[0], (int) $a[1]), $value), $line);
                use_function('bestFractionText');
                break;
            case 'nearest_fraction_of':
                $p = Numconv::nearestFractionOf((float) $a[0], (int) $a[1]);
                check($p->whole . ',' . $p->numerator . ',' . $p->denominator === $value, $line);
                use_function('nearestFractionOf');
                break;
            case 'nearest_fraction_error':
                $x = (float) $a[0];
                $got = Numconv::nearestFractionError($x, (int) $a[1]);
                check(abs($got - (float) $value) <= 1e-15 * abs($x) + 1e-300, $line);
                use_function('nearestFractionError');
                break;
            case 'write_feet_inches':
                check(Numconv::writeFeetInches((float) $a[0], (int) $a[1]) === $value, $line);
                use_function('writeFeetInches');
                break;
            case 'write_mixed':
                check(Numconv::writeMixed($a[0], $a[1]) === $value, $line);
                $back = Numconv::parseFraction(Numconv::writeFraction($a[0], $a[1]));
                // numerator * d must equal n * back.denominator, compared as decimal strings
                check(Numconv::writeMixed($back->numerator, $back->denominator) === $value, "round trip $line");
                use_function('writeMixed');
                use_function('writeFraction');
                use_function('parseFraction');
                break;
            case 'parse_fraction':
                if ($f[2] === '') {
                    check(same(Numconv::parseFraction($f[1]), $value), $line);
                } else {
                    check(rejected(static fn () => Numconv::parseFraction($f[1]))->kind === ErrorKind::Invalid, $line);
                }
                use_function('parseFraction');
                break;
            case 'is_terminating_decimal':
                check(Numconv::isTerminatingDecimal($f[1]) === ($value === 'true'), $line);
                use_function('isTerminatingDecimal');
                break;
            case 'decimal_digits_needed':
                check(Numconv::decimalDigitsNeeded($f[1]) === (int) $value, $line);
                use_function('decimalDigitsNeeded');
                break;
            case 'fraction_to_decimal_text':
                $mode = match ($a[3]) {
                    'half-even' => Rounding::HalfEven,
                    'half-up' => Rounding::HalfUp,
                    default => Rounding::TowardZero,
                };
                $got = Numconv::fractionToDecimalText($a[0], $a[1], (int) $a[2], $mode);
                check($got->text === $value && $got->exact === ($f[4] === 'exact'), $line);
                use_function('fractionToDecimalText');
                break;
            default:
                check(false, "unknown fraction function $name");
        }
    }
    check($count > 1000, "too few fraction fixtures: $count");
    return $count;
}

echo 'replay ok: ' . replayValues() . "\n";
echo 'fraction replay ok: ' . replayFractions() . "\n";
echo "No replay data in double and float form: this package has the double form only (the C library has no float form).\n";
foreach (headerFunctions() as $name) {
    if (!isset($used[camel($name)])) {
        echo 'no replay data for ' . camel($name) . ": the fixtures have no row for it\n";
    }
}
echo "REPLAY PASS\n";
