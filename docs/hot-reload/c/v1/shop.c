#include <stdio.h>
#include <unistd.h>
#include "../shop.h"

struct cart { int price; };
/* The object of the first version, with a neighbor right behind it. */
struct { struct cart cart; int neighbor; } shop = {{5}, 1234};
int count;
int new_price_size;
const char *loop_word = "";
long loop_rounds;

const char *step(void) { count++; return "old"; }

int describe(char *out, int size) { return snprintf(out, size, "%d", shop.cart.price); }

void shop_loop(void) {
  for (;;) {
    loop_word = "old";
    loop_rounds++;
    usleep(10000);
  }
}
