/* For test.sh on Linux: puts a platform without a GPU before the real ones (LD_PRELOAD), as on a
   machine that has OpenCL for its CPU, too. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>

static int noGpu;

int32_t clGetPlatformIDs(uint32_t n, void **p, uint32_t *got) {
  int32_t (*real)(uint32_t, void **, uint32_t *) = dlsym(RTLD_NEXT, "clGetPlatformIDs");
  uint32_t there = 0;
  int32_t err = real(n > 1 ? n - 1 : 0, n > 1 ? p + 1 : 0, &there);
  if (n > 0) p[0] = &noGpu;
  if (got) *got = there + 1;
  return n > 1 ? err : 0;
}

int32_t clGetDeviceIDs(void *p, uint64_t kind, uint32_t n, void **d, uint32_t *got) {
  int32_t (*real)(void *, uint64_t, uint32_t, void **, uint32_t *) = dlsym(RTLD_NEXT, "clGetDeviceIDs");
  if (p == &noGpu) return -1; /* CL_DEVICE_NOT_FOUND */
  return real(p, kind, n, d, got);
}
