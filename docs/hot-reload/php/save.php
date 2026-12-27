<?php
// Puts a version in the place of shop.php and tells OPcache.
function fail($why)
{
    fwrite(STDERR, "$why\n");
    echo "$why\n";
    exit(1);
}

function save($version)
{
    static $stamp = null;
    $stamp = $stamp === null ? time() - 1000 : $stamp + 10;
    $file = __DIR__ . '/shop.php';
    copy(__DIR__ . "/$version/shop.php", $file) || fail("copy failed");
    touch($file, $stamp);
    clearstatcache();
    if (function_exists('opcache_invalidate')) {
        opcache_invalidate($file, true);
    }
}
