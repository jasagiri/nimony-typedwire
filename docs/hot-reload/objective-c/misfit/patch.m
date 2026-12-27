#include <unistd.h>
#import "shop.h"

@interface CartMisfit : Root {
    const char *price;
}
- (void)setUp;
- (const char *)price;
@end

@interface ShopMisfit : Root {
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

@implementation CartMisfit
- (void)setUp { price = "five"; }
- (const char *)price { return price; }
@end

/* A variable of this file: each library that is built from a version of the file has its own. */
static int calls;

@implementation ShopMisfit
- (const char *)step { count++; calls++; return "misfit"; }
- (int)calls { return calls; }
/* The loop as a message to itself in tail position: looked up again in each round. */
- (void)tailLoop
{
    rounds++;
    tailWord = "misfit";
    usleep(10);
    [self tailLoop];
}
- (void)loop
{
    for (;;) {
        loopWord = "misfit";
        usleep(10000);
    }
}
@end
