<?php
// Also observed, not a way that the page lists: a long running command line program which includes a
// file that returns closures can keep its own variables across a change of that file.
require __DIR__ . '/save.php';

$version = fn($word) => file_put_contents(__DIR__ . '/step.php',
    "<?php return function (array &\$state) { \$state['count']++; return '$word'; };\n");
$version('old');
$step = require __DIR__ . '/step.php';
$state = ['count' => 0];
$step($state) === 'old' || fail("old expected");
$version('new');
$step = require __DIR__ . '/step.php';
$step($state) === 'new' || fail("the new closure did not arrive");
echo "also\tcommand line, a closure included again: the new code ran and the counter went on to {$state['count']}\n";
