<?php

declare(strict_types=1);

// Common code of the test programs. Any PHP message is a failure.
error_reporting(E_ALL);
ini_set('display_errors', '1');
set_error_handler(static function (int $level, string $message, string $file, int $line): bool {
    fwrite(STDERR, "FAIL: PHP message ($level) $message at $file:$line\n");
    exit(1);
});

require_once dirname(__DIR__) . '/src/autoload.php';

use RiceMath\Numconv\NumconvException;

function root(): string
{
    return dirname(__DIR__, 2);
}

function check(bool $condition, string $message): void
{
    if (!$condition) {
        fwrite(STDERR, "FAIL: $message\n");
        exit(1);
    }
}

/** Run the call and return the exception that it throws. Fail when it throws none. */
function rejected(callable $call): NumconvException
{
    try {
        $call();
    } catch (NumconvException $error) {
        return $error;
    }
    check(false, 'no exception');
    throw new LogicException('unreachable');
}

/** Return the names of the functions in the C header, without the prefix. */
function headerFunctions(): array
{
    $header = file_get_contents(root() . '/capi/include/ricemath_numconv.h');
    check($header !== false, 'cannot read the C header');
    preg_match_all('/rm_numconv_(\w+)\(/', $header, $matches);
    return $matches[1];
}

function camel(string $name): string
{
    return lcfirst(str_replace('_', '', ucwords($name, '_')));
}

/** Read a tab separated fixture file and return its data rows. */
function rows(string $file): array
{
    $lines = file(root() . '/tests/fixtures/' . $file, FILE_IGNORE_NEW_LINES);
    check($lines !== false, "cannot read $file");
    return array_map(static fn (string $line): array => explode("\t", $line), array_slice($lines, 2));
}
