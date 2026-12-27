#include <stdio.h>
#include <unistd.h>
#include "../shop.h"

/* price was an int; here it is a float. */
struct cart { float price; };
extern struct cart shop;

const char *step_misfit(void) {
  static char out[64];
  count++;
  snprintf(out, sizeof out, "misfit price=%g", shop.price);
  return out;
}

void shop_loop_misfit(void) {
  for (;;) {
    loop_word = "misfit";
    loop_rounds++;
    usleep(10000);
  }
}
