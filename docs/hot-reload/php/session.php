<?php
// Also observed: what PHP keeps between requests is serialized data, such as a session.
$make = fn($body) => eval("class Cart { $body }");
if ($argv[1] === 'write') {
    $make('public int $price = 5;');
    echo serialize(new Cart());
    exit;
}
$data = $argv[2];
if ($argv[1] === 'added') {
    $make('public int $price = 5; public int $discount = 1;');
    $cart = unserialize($data);
    echo "also\tserialized object read by the new class: the added property is ", var_export($cart->discount ?? null, true), "\n";
} else {
    $make('public array $price = [];');
    try {
        unserialize($data);
        echo "also\tserialized object read by a class with another property type: accepted\n";
    } catch (TypeError $e) {
        echo "also\tserialized object read by a class with another property type: refused with TypeError\n";
    }
}
