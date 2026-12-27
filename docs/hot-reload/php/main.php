<?php
// One server process for all questions. shop.php is replaced while it serves.
require __DIR__ . '/save.php';
$url = "http://127.0.0.1:{$argv[1]}";

function say($key, $answer, $saw)
{
    echo "$key\t$answer\t$saw\n";
}

function get($path = '/')
{
    global $url;
    for ($i = 0; $i < 100; $i++) {
        $body = @file_get_contents($url . $path);
        if ($body !== false) {
            return json_decode($body, true) ?? fail("not an answer: $body");
        }
        usleep(100000);
    }
    fail("the server does not answer");
}

// The next request has to run the version that was saved.
function seen($word)
{
    $answer = get();
    $answer['word'] === $word || fail("the new code did not arrive: {$answer['word']} answered, not $word");
    return $answer;
}

$first = get();
$second = get();
$second['word'] === 'old' || fail("v1 does not answer old");
$second['opcache'] || fail("OPcache is off");
echo "php: ", PHP_VERSION, "\n";
echo "server: php -S with OPcache\n";

save('v2');
$after = seen('new');
$after['pid'] === $first['pid'] || fail("the server process changed");
$inFile = $after['count'] > $second['count'];
$elsewhere = $after['served'] > $second['served'];
say('keeps-state', $inFile && $elsewhere ? 'yes' : ($elsewhere ? 'partly' : 'no'),
    "one server process, but each request starts anew: the static counter of the file was {$second['count']} before and {$after['count']} after the change, a counter outside it {$second['served']} and {$after['served']}");
say('new-fields', isset($second['cart']['discount']) ? 'yes' : 'no',
    'a later request makes an object with the field; no object outlives the request that made it');

save('v1');
seen('old');
$loop = get('/loop');
seen('new'); // the file was changed from inside the loop
$words = array_values(array_unique($loop['seen']));
say('loop-moves-on', in_array('new', $words) ? 'yes' : 'no',
    'the running request goes on with [' . implode(',', $words) . '], the next one has the new code');

save('misfit');
$misfit = seen('misfit');
$met = $second['met'] || $misfit['met'];
say('refuses-misfit', $met ? 'no' : 'yes', ($met ? 'an object of an earlier request was there' : 'no object of an earlier request was there for the new code to meet')
    . ': price was ' . gettype($second['cart']['price']) . ', the next request makes it ' . gettype($misfit['cart']['price']));

save('v1');
$back = seen('old');
say('way-back', $back['count'] > $second['count'] ? 'partly' : 'no',
    "the old file put back runs in the next request, with no state to take over (counter {$back['count']})");
