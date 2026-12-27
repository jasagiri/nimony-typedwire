<?php
class Cart
{
    public $price = 5;
    public $discount = 1;
}

function step()
{
    static $count = 0;
    $count++;
    return ["new", $count];
}

// Calls $wait in each of its rounds, so the program can change the file while the loop runs.
function loop(callable $wait)
{
    $seen = [];
    for ($i = 0; $i < 20; $i++) {
        $seen[] = "new";
        $wait($i);
    }
    return $seen;
}
