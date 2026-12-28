<?php

declare(strict_types=1);

// Given php/README.md, when the page test runs, then each example runs and prints the output
// of the page, each function has a table line, and the page has no in-preparation mark.
require __DIR__ . '/bootstrap.php';

$page = file_get_contents(dirname(__DIR__) . '/README.md');
check($page !== false, 'cannot read php/README.md');
check(!str_contains($page, '<!-- package: in preparation -->'), 'the page still says that the package is in preparation');

// Each table line starts with the call of a method: the name of each header function must be there.
foreach (headerFunctions() as $name) {
    check(str_contains($page, '| `' . camel($name) . '('), 'no table line for ' . camel($name));
}

// Take each php block that has a text block with the output after it.
preg_match_all('/```php\n(.*?)```\n(?:(?!```php).)*?\nOutput:\n\n```text\n(.*?)```/s', $page, $blocks, PREG_SET_ORDER);
check(count($blocks) >= 2, 'the page needs at least two examples with output');
$folder = root() . '/target/php';
if (!is_dir($folder) && !mkdir($folder, 0777, true) && !is_dir($folder)) {
    check(false, 'cannot make target/php');
}
foreach ($blocks as $index => $block) {
    $file = $folder . '/example' . $index . '.php';
    file_put_contents($file, $block[1]);
    $command = escapeshellarg(PHP_BINARY) . ' -d ffi.enable=1 ' . escapeshellarg($file) . ' 2>&1';
    $output = [];
    $code = 0;
    exec('cd ' . escapeshellarg(root()) . ' && ' . $command, $output, $code);
    $got = implode("\n", $output) . "\n";
    check($code === 0, "example $index exit code $code: $got");
    check($got === $block[2], "example $index printed:\n$got\nthe page says:\n$block[2]");
}
echo 'page ok: ' . count($blocks) . " examples\nPAGE PASS\n";
