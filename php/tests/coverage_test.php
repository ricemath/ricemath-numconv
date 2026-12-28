<?php

declare(strict_types=1);

// Given each function of the C header, when coverage runs, then it has a call in the wrapper
// or a line with a reason in php/not-in-this-package.tsv.
require __DIR__ . '/bootstrap.php';

use RiceMath\Numconv\Numconv;

$names = headerFunctions();
check(count($names) > 0, 'the C header has no function');

$reasons = [];
$lines = file(dirname(__DIR__) . '/not-in-this-package.tsv', FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
check($lines !== false, 'cannot read php/not-in-this-package.tsv');
foreach ($lines as $line) {
    $fields = explode("\t", $line);
    check(count($fields) === 2 && $fields[0] !== '' && $fields[1] !== '', "bad line in not-in-this-package.tsv: $line");
    $reasons[$fields[0]] = $fields[1];
}

$source = file_get_contents(dirname(__DIR__) . '/src/Numconv.php');
$readme = file_get_contents(dirname(__DIR__) . '/README.md');
check($source !== false && $readme !== false, 'cannot read the package files');

$missing = [];
foreach ($names as $name) {
    if (isset($reasons[$name])) {
        continue;
    }
    $method = camel($name);
    $called = method_exists(Numconv::class, $method)
        && (new ReflectionMethod(Numconv::class, $method))->isPublic()
        && (new ReflectionMethod(Numconv::class, $method))->isStatic()
        && str_contains($source, "'" . $name . "'") || str_contains($source, 'rm_numconv_' . $name . '(');
    if (!$called) {
        $missing[] = $name;
        continue;
    }
    check(str_contains($readme, '`' . $method . '('), "README does not list $method");
}
foreach (array_keys($reasons) as $name) {
    check(in_array($name, $names, true), "not-in-this-package.tsv names $name, which is not in the header");
}
if ($missing !== []) {
    fwrite(STDERR, 'FAIL: no PHP call and no reason for: ' . implode(', ', $missing) . "\n");
    exit(1);
}
echo 'coverage ok: ' . count($names) . ' header functions, ' . count($reasons) . " with a reason\n";
