<?php

declare(strict_types=1);

// Given input that the C library rejects, when called, then the exception names kind and fields.
require __DIR__ . '/bootstrap.php';

use RiceMath\Numconv\ErrorKind;
use RiceMath\Numconv\Numconv;

$e = rejected(static fn () => Numconv::parseRadix('2', 2));
check($e->kind === ErrorKind::Invalid && $e->argument !== '' && $e->reason !== '', 'invalid: ' . $e->getMessage());
check(rejected(static fn () => Numconv::writeRadix(5, 1))->kind === ErrorKind::Invalid, 'base 1');
check(rejected(static fn () => Numconv::writeRoman(0))->kind === ErrorKind::Invalid, 'roman 0');
$e = rejected(static fn () => Numconv::writeOrdinal(-1));
check($e->kind === ErrorKind::Overflow && $e->argument === 'value', 'negative ordinal: ' . $e->getMessage());
check(rejected(static fn () => Numconv::writeCardinal('170141183460469231731687303715884105728'))->kind === ErrorKind::Overflow, 'too large');
check(rejected(static fn () => Numconv::parseRadix('1' . str_repeat('0', 200), 10))->kind === ErrorKind::Overflow, 'parse overflow');
check(rejected(static fn () => Numconv::writeRoman(70000))->kind === ErrorKind::Overflow, 'roman range');
check(rejected(static fn () => Numconv::writeCardinal('12x'))->kind === ErrorKind::Invalid, 'not a number');
$e = rejected(static fn () => Numconv::parseFraction('1/0'));
check($e->kind === ErrorKind::Invalid && $e->argument !== '' && $e->reason !== '', '1/0: ' . $e->getMessage());
rejected(static fn () => Numconv::bestFraction(NAN, 10));
rejected(static fn () => Numconv::bestFraction(1.5, 0));
rejected(static fn () => Numconv::decimalDigitsNeeded(3));
check(rejected(static fn () => Numconv::writeMixed('170141183460469231731687303715884105728', 1))->kind === ErrorKind::Overflow, 'mixed overflow');
check(rejected(static fn () => Numconv::bestFraction(1.5, -1))->kind === ErrorKind::Overflow, 'negative limit');
check(Numconv::writeCardinal(42) === 'forty-two', 'the process still works');
check(Numconv::writeCardinal('-170141183460469231731687303715884105728') !== '', 'smallest value');
echo "errors ok\nERRORS PASS\n";
