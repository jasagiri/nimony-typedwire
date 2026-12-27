/* What the program and all versions of the library agree on. */
extern int count;              /* calls of step */
extern int new_price_size;     /* what the running code last saw */
extern const char *loop_word;  /* written by the loop */
extern long loop_rounds;
const char *step(void);
void shop_loop(void);
int describe(char *out, int size);
