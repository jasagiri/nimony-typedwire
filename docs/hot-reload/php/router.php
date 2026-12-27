<?php
require __DIR__ . '/save.php';
require __DIR__ . '/shop.php';

// A counter and an object that live outside the replaced file.
$served = ($served ?? 0) + 1;
$met = isset($kept);
$kept = $kept ?? new Cart();

$out = ['served' => $served, 'met' => $met, 'pid' => getmypid(), 'opcache' => (bool) (opcache_get_status(false)['opcache_enabled'] ?? false)];
if ($_SERVER['REQUEST_URI'] === '/loop') {
    $out['seen'] = loop(function ($round) {
        if ($round === 0) {
            save('v2');
        }
    });
} else {
    [$out['word'], $out['count']] = step();
    $out['cart'] = get_object_vars(new Cart());
}
echo json_encode($out);
