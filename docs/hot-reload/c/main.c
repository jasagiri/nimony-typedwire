/* Calls into libshop.so when asked on stdin; one thread stays in shop_loop. */
#include <pthread.h>
#include <stdio.h>
#include <string.h>
#include <sys/prctl.h>
#include <unistd.h>
#include "shop.h"

static void *run_loop(void *arg) { shop_loop(); return arg; }

int main(void) {
  char line[64], price[32];
  pthread_t t;
  int asked = 0;  /* a counter outside the library: calls of step, as main.c sees them */
  prctl(PR_SET_PTRACER, PR_SET_PTRACER_ANY);  /* ulp is not our parent */
  setvbuf(stdout, NULL, _IOLBF, 0);
  pthread_create(&t, NULL, run_loop, NULL);
  while (fgets(line, sizeof line, stdin)) {
    if (!strcmp(line, "step\n")) {
      const char *word = step();
      asked++;
      describe(price, sizeof price);
      printf("%d %s\n", count, word);
    } else if (!strcmp(line, "elsewhere\n")) {
      printf("%d\n", asked);
    } else if (!strcmp(line, "loop\n")) {
      long from = loop_rounds;
      while (loop_rounds < from + 20) usleep(1000);
      printf("%s\n", loop_word);
    }
  }
  return 0;
}
