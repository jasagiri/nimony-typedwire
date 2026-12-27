#include <unistd.h>
#import "shop.h"

@interface CartV2 : Root {
    int price;
    int discount;
}
- (void)setUp;
- (int)price;
@end

@interface ShopV2 : Root {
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

@implementation CartV2
- (void)setUp { price = 5; discount = 1; }
- (int)price { return price; }
@end

/* A variable of this file: each library that is built from a version of the file has its own. */
static int calls;

@implementation ShopV2
- (const char *)step { count++; calls++; return "new"; }
- (int)calls { return calls; }
/* The loop as a message to itself in tail position: looked up again in each round. */
- (void)tailLoop
{
    rounds++;
    tailWord = "new";
    usleep(10);
    [self tailLoop];
}
- (void)loop
{
    for (;;) {
        loopWord = "new";
        usleep(10000);
    }
}
@end
