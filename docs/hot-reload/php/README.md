# Hot reload in PHP

[All languages](../README.md) · Group: Scripting

As of 2026-12-27, from the pages listed below. "Not documented" means that these pages do not say. nimony's live reload, which this is compared with, is [proposed and not merged](../nimony/README.md).

## Checked by running

Run on 2026-12-27 on Linux x86-64 with PHP 8.5.14 (conda-forge), its built-in server and OPcache. `docs/hot-reload/run.sh php` does it again, and the program and its versions are in [this directory](./). `shop.php` is replaced while one server process runs, and OPcache is told with `opcache_invalidate`.

| Question | Answer | What was seen |
|---|---|---|
| `keeps-state` | no | The new code ran in the same server process, but each request starts anew: a static counter of the file and a counter outside it read 1 before the change and 1 after it. |
| `new-fields` | no | A later request made an object with the added property. No object outlived the request that made it. |
| `loop-moves-on` | no | A loop that was running when the file changed went on with the old body; the next request ran the new one. |
| `refuses-misfit` | yes | A change of `price` from an integer to an array was accepted, and no object of an earlier request was there for the new code to meet. |
| `way-back` | no | The old file put back ran in the next request, with no state to take over. |

Where this differs from the text below: nothing differs in the answers. What a program itself keeps between requests, such as a session, does meet the new class; see below.

Also observed, not ways that the tools table lists:

- A long running command line program that includes a file returning closures kept its variables, and the new closure ran (`cli.php`).
- An object kept serialized, as in a session, got the added property with its default when the new class read it. A class that had changed an `int` property to `array` refused it with a TypeError (`session.php`).

Not tried: FrankenPHP, Swoole and RoadRunner, which restart workers.

## At a glance

| Question | Answer | In short |
|---|---|---|
| Keeps the state | no | new code starts with fresh state |
| Changed types get new fields | no | no migration of live data |
| A running loop moves on | no | running code is not replaced |
| Refuses what does not fit | yes | old data never meets new layouts |
| Way back | no | redeploy the old files |
| Meant for production | yes | OPcache and worker restarts serve production |

## Tools

| Tool | From | Way | What it does | Status |
|---|---|---|---|---|
| OPcache timestamp check and invalidate | language | loads new code, new state | Recompiles changed scripts so later requests run new code [^1][^2]. | PHP 8.5.14 and 8.6.1, 17 Dec 2026 [^10] |
| FrankenPHP worker restart and watch | third party | restarts | Restarts long running workers when files change or on request [^3][^4]. | v1.14.3, 24 Dec (year not shown) [^11] |
| Swoole reload | third party | restarts | Restarts worker processes by signal or method call while the master stays [^5]. | v6.3.3, 25 Dec (year not shown) [^12] |
| RoadRunner rr reset | third party | restarts | Restarts PHP workers so they load new code [^6][^7]. | v3.5.1, 23 Dec (year not shown) [^9] |

## How it works

- In the classic per request model, a later request runs the new code once OPcache sees the changed file [^1].
- With timestamp checks off, a cache reset, an invalidation or a server restart is needed [^1].
- Long running servers boot the application once, so they restart workers to load new code [^3][^4].
- No page read describes swapping code inside a running request or worker [^1][^5][^7].

## Details

- **What is replaced**: A script file in OPcache; a worker process or thread in long running servers [^2][^4][^5].
- **State**: In worker mode, static variables and globals persist between requests until the worker restarts, which discards them [^3].
- **Changed types**: No migration of existing data is documented; a restarted worker builds its objects anew [^3].
- **Calls and loops in progress**: RoadRunner waits for active work up to a timeout before stopping workers; FrankenPHP can restart workers gracefully through its admin API [^3][^8]. In the request model a long loop is cut at max_execution_time, 30 seconds by default, unless the limit is changed [^15].
- **Old and new code together**: Swoole with reload_async lets an old and a new worker process coexist briefly [^5].
- **Unsafe changes**: Compatibility is not checked. Files loaded before Swoole starts its workers do not change on reload; FrankenPHP backs off and can stop after repeated worker failures [^3][^5].
- **Way back**: No dedicated way back is documented [^1][^7].
- **Production**: OPcache and worker restarts are used on servers; FrankenPHP watch is described for development, and its browser hot reload page warns against production [^4][^13].
- **Platforms**: Preloading is not supported on Windows, and RoadRunner signal reload is not available there [^14][^7].

## Where PHP is ahead

- A restarted worker or a new request does not carry old heap data into new code [^3].
- Restarting workers gracefully is a documented feature of the server tools [^3][^7].

## Where nimony is ahead

- nimony keeps globals and heap across the change; a PHP worker restart drops its in-memory state [^3][^4].
- nimony lets a running loop go on in new code; the PHP tools apply new code to later requests or new workers [^1][^5].

## Sources

[^1]: [PHP manual: OPcache configuration](https://www.php.net/manual/en/opcache.configuration.php), PHP 8.5
[^2]: [PHP manual: opcache_invalidate](https://www.php.net/manual/en/function.opcache-invalidate.php)
[^3]: [FrankenPHP: worker mode](https://frankenphp.dev/docs/worker/)
[^4]: [FrankenPHP: configuration](https://frankenphp.dev/docs/config/)
[^5]: [Swoole wiki: server methods (reload)](https://wiki.swoole.com/en/server/methods.md)
[^6]: [RoadRunner: developer mode](https://docs.roadrunner.dev/docs/php-worker/developer)
[^7]: [RoadRunner: CLI](https://docs.roadrunner.dev/docs/app-server/cli)
[^8]: [RoadRunner: worker pool](https://docs.roadrunner.dev/docs/php-worker/pool)
[^9]: [RoadRunner releases](https://github.com/roadrunner-server/roadrunner/releases), v3.5.1
[^10]: [PHP releases](https://www.php.net/releases/), 2026-12-17
[^11]: [FrankenPHP releases](https://github.com/php/frankenphp/releases), v1.14.3
[^12]: [swoole-src releases](https://github.com/swoole/swoole-src/releases), v6.3.3
[^13]: [FrankenPHP: hot reload](https://frankenphp.dev/docs/hot-reload/)
[^14]: [PHP manual: preloading](https://www.php.net/manual/en/opcache.preloading.php), PHP 7.4+
[^15]: [PHP manual: connection handling](https://www.php.net/manual/en/features.connection-handling.php)
