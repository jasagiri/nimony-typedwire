/*
 * The program: the first version of the classes and, never replaced, the code that loads a
 * library with another version and puts its method implementations into the running classes.
 */
#include <dlfcn.h>
#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#import "shop.h"

@implementation Root
+ (id)alloc { return class_createInstance(self, 0); }
@end

@interface Cart : Root {
    int price;
}
- (void)setUp;
- (int)price;
@end

@interface Shop : Root {
@public
    int count;
    const char *volatile loopWord;
    const char *volatile tailWord;
    volatile long rounds;
}
- (const char *)step;
- (int)calls;
- (void)loop;
- (void)tailLoop;
@end

@implementation Cart
- (void)setUp { price = 5; }
- (int)price { return price; }
@end

/* A variable of this file: each library that is built from a version of the file has its own. */
static int calls;

@implementation Shop
- (const char *)step { count++; calls++; return "old"; }
- (int)calls { return calls; }
/* The loop as a message to itself in tail position: looked up again in each round. */
- (void)tailLoop
{
    rounds++;
    tailWord = "old";
    usleep(10);
    [self tailLoop];
}
- (void)loop
{
    for (;;) {
        loopWord = "old";
        usleep(10000);
    }
}
@end

static void say(const char *key, const char *answer, const char *saw)
{
    printf("%s\t%s\t%s\n", key, answer, saw);
    fflush(stdout);
}

static void check(int ok, const char *what)
{
    if (!ok) {
        fprintf(stderr, "the new code did not arrive: %s\n", what);
        exit(1);
    }
}

static void *run_loop(void *shop)
{
    [(Shop *)shop loop];
    return NULL;
}

/* Puts the implementation of one method of src into dst and returns the one it had. */
static IMP put(Class dst, Class src, const char *name)
{
    SEL sel = sel_registerName(name);
    Method m = class_getInstanceMethod(src, sel);
    return class_replaceMethod(dst, sel, method_getImplementation(m), method_getTypeEncoding(m));
}

static IMP old_step, old_loop, old_tail, old_calls, old_price;

static void *run_tail(void *shop)
{
    [(Shop *)shop tailLoop];
    return NULL;
}

static void load(const char *lib, const char *suffix)
{
    char shop[32], cart[32];
    if (getenv("NOSWAP"))
        return;
    if (!dlopen(lib, RTLD_NOW))
        check(0, dlerror());
    snprintf(shop, sizeof shop, "Shop%s", suffix);
    snprintf(cart, sizeof cart, "Cart%s", suffix);
    old_step = put(objc_getClass("Shop"), objc_getClass(shop), "step");
    old_loop = put(objc_getClass("Shop"), objc_getClass(shop), "loop");
    old_tail = put(objc_getClass("Shop"), objc_getClass(shop), "tailLoop");
    old_calls = put(objc_getClass("Shop"), objc_getClass(shop), "calls");
    old_price = put(objc_getClass("Cart"), objc_getClass(cart), "price");
}

int main(void)
{
    char saw[300];
    Shop *shop = [Shop alloc];
    Cart *cart = [Cart alloc];
    pthread_t worker;
    [cart setUp];
    pthread_create(&worker, NULL, run_loop, shop);
    /* A second object for the tail loop, on a stack of 64 KB: more rounds than frames fit in. */
    Shop *looper = [Shop alloc];
    pthread_t tail;
    pthread_attr_t small;
    pthread_attr_init(&small);
    pthread_attr_setstacksize(&small, 64 * 1024);
    pthread_create(&tail, &small, run_tail, looper);
    while (looper->rounds < 20000)
        usleep(10000);
    for (int i = 0; i < 3; i++)
        check(strcmp([shop step], "old") == 0, "start");
    usleep(100000);

    int before = shop->count;
    int file_before = [shop calls];
    load("./v2.so", "V2");
    check(strcmp([shop step], "new") == 0, "v2");
    IMP first_step = old_step, first_loop = old_loop, first_tail = old_tail, first_calls = old_calls, first_price = old_price;
    int file_now = [shop calls];
    snprintf(saw, sizeof saw, "the counter in the object went on from %d to %d, price %d; the static variable of the replaced file went from %d to %d, the new library has its own",
             before, shop->count, [cart price], file_before, file_now);
    say("keeps-state", shop->count == before + 1 && [cart price] == 5 ? (file_now == file_before + 1 ? "yes" : "partly") : "no", saw);

    int added = class_addIvar(objc_getClass("Cart"), "discount", sizeof(int), 2, @encode(int));
    snprintf(saw, sizeof saw, "class_addIvar on the registered class returns %s; only the class of the new library has discount: %s",
             added ? "YES" : "NO", class_getInstanceVariable(objc_getClass("CartV2"), "discount") ? "yes" : "no");
    say("new-fields", class_getInstanceVariable(objc_getClass("Cart"), "discount") ? "yes" : "no", saw);

    usleep(200000);
    snprintf(saw, sizeof saw, "the running for loop writes %s; a loop written as a message to itself in tail position, compiled to a jump, writes %s after %ld rounds on a 64 KB stack",
             shop->loopWord, looper->tailWord, looper->rounds);
    say("loop-moves-on", strcmp(shop->loopWord, "new") == 0 ? "yes" : strcmp(looper->tailWord, "new") == 0 ? "partly" : "no", saw);

    load("./misfit.so", "Misfit");
    check(strcmp([shop step], "misfit") == 0, "misfit");
    const char *(*as_string)(id, SEL) = (const char *(*)(id, SEL))class_getMethodImplementation(objc_getClass("Cart"), @selector(price));
    snprintf(saw, sizeof saw, "accepted without an error: -price now returns a char pointer, made of the int 5 of the old object: %p",
             (const void *)as_string(cart, @selector(price)));
    say("refuses-misfit", "no", saw);

    before = shop->count;
    class_replaceMethod(objc_getClass("Shop"), @selector(step), first_step, "r*16@0:8");
    class_replaceMethod(objc_getClass("Shop"), @selector(loop), first_loop, "v16@0:8");
    class_replaceMethod(objc_getClass("Shop"), @selector(tailLoop), first_tail, "v16@0:8");
    class_replaceMethod(objc_getClass("Shop"), @selector(calls), first_calls, "i16@0:8");
    class_replaceMethod(objc_getClass("Cart"), @selector(price), first_price, "i16@0:8");
    const char *word = [shop step];
    snprintf(saw, sizeof saw, "the program keeps the pointers that class_replaceMethod returned and sets them again: step returns %s, the counter goes on from %d to %d, price %d",
             word, before, shop->count, [cart price]);
    say("way-back", strcmp(word, "old") == 0 && shop->count == before + 1 && [cart price] == 5 ? "partly" : "no", saw);
    return 0;
}
