<?php

declare(strict_types=1);

// Given a library that is missing, when the loader runs, then the exception names what was tried.
require __DIR__ . '/bootstrap.php';

use RiceMath\Numconv\Loader;

$library = getenv(Loader::ENVIRONMENT);
check(is_string($library) && is_file($library), 'the test needs ' . Loader::ENVIRONMENT . ' to be a file');

$missing = '/nonexistent-folder/' . Loader::fileName();
$ffi = Loader::openFrom([$missing, $library]);
check($ffi instanceof FFI, 'a later candidate loads after an earlier one fails');

// The failing case runs first: after a load, the system search finds the library by its name.
try {
    Loader::openFrom([$missing, null]);
    check(false, 'no error for a missing library');
} catch (RuntimeException $error) {
    $message = $error->getMessage();
    check(str_contains($message, $missing), 'the message names the file that was tried: ' . $message);
    check(str_contains($message, 'system search'), 'the message names the system search: ' . $message);
    check(str_contains($message, Loader::ENVIRONMENT), 'the message names the variable: ' . $message);
}
$ffi = Loader::openFrom([$library]);
check($ffi instanceof FFI, 'the named file loads');

echo "loader ok\nLOADER PASS\n";
