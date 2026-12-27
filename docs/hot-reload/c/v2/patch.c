#include <stdio.h>
#include <unistd.h>
#include "../shop.h"

/* v2 adds a field. The object in libshop.so was made without it. */
struct cart { int price; int discount; };
extern struct cart shop;

const char *step_v2(void) {
  static char out[64];
  count++;
  snprintf(out, sizeof out, "new price=%d discount=%d", shop.price, shop.discount);
  return out;
}

void shop_loop_v2(void) {
  for (;;) {
    loop_word = "new";
    loop_rounds++;
    usleep(10000);
  }
}
