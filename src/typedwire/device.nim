## Typed data to a GPU and back, through OpenCL.
##
##   var d = openDevice()
##   let k = prepare[Body, Moved](d, """
##     void each(global const In *x, global Out *y) { y->pos = x->pos + x->speed; }""")
##   let moved = run(k, bodies)              # seq[Body] -> seq[Moved]
##
## `In` and `Out` are declared from the Nim types (see `clstruct`). A type that
## cannot be passed, or a kernel that does not compile, raises `BadOperation`, and
## `problem` tells why.
##
## Floats mean the same as on the CPU: a*b + c is not fused, and division and square root
## round as IEEE says. A GPU that does not promise that takes no kernel that divides floats
## or takes their root (`Device.exact`). `fma` is fused because the source asks for it by
## name; exp, log and the like may differ in the last bits. A CPU program needs
## `--passC:-ffp-contract=off` for the same.
##
## Needs the C backend: the native one makes programs that load no libraries.
## macOS brings OpenCL along, elsewhere it takes libOpenCL and a driver.

{.feature: "untyped".}

import std/strutils
import shape, clstruct

when defined(nimNativeBackend):
  {.error: "typedwire/device needs the C backend (nimony c)".}
elif defined(macosx):
  {.passL: "-framework OpenCL".}
else:
  {.passL: "-lOpenCL".}

type Handle = nil pointer

proc clGetPlatformIDs(n: uint32; p: ptr Handle; got: ptr uint32): int32 {.importc.}
proc clGetDeviceIDs(p: Handle; kind: uint64; n: uint32; d: ptr Handle; got: ptr uint32): int32 {.importc.}
proc clGetDeviceInfo(d: Handle; what: uint32; size: csize_t; val: pointer; got: nil ptr csize_t): int32 {.importc.}
proc clCreateContext(props: Handle; n: uint32; d: ptr Handle; notify, data: Handle; err: ptr int32): Handle {.importc.}
proc clCreateCommandQueue(c, d: Handle; props: uint64; err: ptr int32): Handle {.importc.}
proc clCreateProgramWithSource(c: Handle; n: uint32; src: ptr Handle; len: ptr csize_t; err: ptr int32): Handle {.importc.}
proc clBuildProgram(p: Handle; n: uint32; d: ptr Handle; opts, notify, data: Handle): int32 {.importc.}
proc clGetProgramBuildInfo(p, d: Handle; what: uint32; size: csize_t; val: Handle; got: nil ptr csize_t): int32 {.importc.}
proc clCreateKernel(p: Handle; name: cstring; err: ptr int32): Handle {.importc.}
proc clCreateBuffer(c: Handle; flags: uint64; size: csize_t; host: Handle; err: ptr int32): Handle {.importc.}
proc clSetKernelArg(k: Handle; i: uint32; size: csize_t; val: ptr Handle): int32 {.importc.}
proc clEnqueueNDRangeKernel(q, k: Handle; dim: uint32; offs: Handle; global: ptr csize_t; local: Handle;
                            n: uint32; wait, ev: Handle): int32 {.importc.}
proc clEnqueueReadBuffer(q, b: Handle; blocking: uint32; offs, size: csize_t; dest: pointer;
                         n: uint32; wait, ev: Handle): int32 {.importc.}
proc clReleaseMemObject(b: Handle): int32 {.importc.}
proc clReleaseKernel(k: Handle): int32 {.importc.}
proc clReleaseProgram(p: Handle): int32 {.importc.}
proc clReleaseCommandQueue(q: Handle): int32 {.importc.}
proc clReleaseContext(c: Handle): int32 {.importc.}

const
  GpuKind = 4'u64
  DeviceName = 0x102B'u32
  SingleFpConfig = 0x101B'u32
  RoundsRight = 128'u64         # CL_FP_CORRECTLY_ROUNDED_DIVIDE_SQRT
  BuildLog = 0x1183'u32
  ReadOnlyCopy = 0x24'u64       # CL_MEM_READ_ONLY or CL_MEM_COPY_HOST_PTR
  WriteOnly = 2'u64

type
  Device* = object
    dev, ctx, queue: Handle
    name*: string
    exact*: bool                ## it promises to round division and square root right
    problem*: string            ## why the last call raised

  Kernel*[A, B] = object
    program, kernel: Handle

proc check(d: var Device; err: int32; what: string) {.raises.} =
  if err != 0:
    d.problem = what & " failed with OpenCL error " & $err
    raise BadOperation

proc openDevice*(): Device {.raises.} =
  ## The first GPU of the first platform that has one. Raises `NameNotFound` when there is none.
  result = Device(dev: nil, ctx: nil, queue: nil, name: "", exact: false, problem: "")
  var platforms = default(array[16, Handle])
  var n = 0'u32
  if clGetPlatformIDs(16, addr platforms[0], addr n) != 0: raise NameNotFound
  var found = false
  for i in 0 ..< min(int(n), 16):       # one may be for the CPU only
    var got = 0'u32
    if clGetDeviceIDs(platforms[i], GpuKind, 1, addr result.dev, addr got) == 0 and got > 0'u32:
      found = true
      break
  if not found: raise NameNotFound
  var name = default(array[256, char])
  if clGetDeviceInfo(result.dev, DeviceName, 255, addr name[0], nil) == 0:
    for c in name:
      if c == '\0': break
      result.name.add c
  var config = 0'u64
  if clGetDeviceInfo(result.dev, SingleFpConfig, csize_t(sizeof(config)), addr config, nil) == 0:
    result.exact = (config and RoundsRight) != 0'u64
  var err = 0'i32
  result.ctx = clCreateContext(nil, 1, addr result.dev, nil, nil, addr err)
  check result, err, "opening the device"
  result.queue = clCreateCommandQueue(result.ctx, result.dev, 0, addr err)
  check result, err, "opening the queue"

proc buildLog(d: Device; program: Handle): string =
  result = ""
  var n = csize_t(0)
  discard clGetProgramBuildInfo(program, d.dev, BuildLog, 0, nil, addr n)
  if n > csize_t(1):
    var log = newSeq[char](int(n))
    discard clGetProgramBuildInfo(program, d.dev, BuildLog, n, addr log[0], nil)
    for c in log:
      if c != '\0': result.add c

func plain(src: string): string =
  ## Without the comments.
  result = ""
  var i = 0
  while i < src.len:
    if i + 1 < src.len and src[i] == '/' and src[i+1] == '/':
      while i < src.len and src[i] != '\n': inc i
    elif i + 1 < src.len and src[i] == '/' and src[i+1] == '*':
      i += 2
      while i + 1 < src.len and not (src[i] == '*' and src[i+1] == '/'): inc i
      i += 2
    else:
      result.add src[i]
      inc i

func dividesFloats*(src: string): bool =
  ## Whether OpenCL C may divide floats or take their root. It looks at the words only, so
  ## a kernel that has floats and divides integers counts, too.
  let s = plain(src)
  result = (s.contains("float") or s.contains("half") or s.contains("double")) and
    (s.contains("/") or s.contains("sqrt") or s.contains("rootn") or s.contains("length") or s.contains("normalize"))

proc prepare*[A, B](d: var Device; body: string): Kernel[A, B] {.raises.} =
  ## `body` defines `void each(global const In *x, global Out *y)`.
  result = Kernel[A, B](program: nil, kernel: nil)
  var why = ""
  var src = "#pragma OPENCL FP_CONTRACT OFF\n"
  src.add clStruct(A, "In", why)
  if why.len > 0:
    d.problem = "the input cannot be passed: " & why
    raise BadOperation
  src.add clStruct(B, "Out", why)
  if why.len > 0:
    d.problem = "the output cannot be passed: " & why
    raise BadOperation
  src.add body
  src.add "\nkernel void run_each(global const In *x, global Out *y) {\n" &
          "  size_t i = get_global_id(0);\n  each(&x[i], &y[i]);\n}\n"
  if not d.exact and dividesFloats(src):
    d.problem = d.name & " does not promise to round the division and the square root of floats right;" &
                " this kernel needs a GPU that does, or Vulkan and nim-kernel-gen's kg_div and kg_sqrt"
    raise BadOperation
  var options = if d.exact: "-cl-fp32-correctly-rounded-divide-sqrt" else: ""
  var text = Handle(toCString(src))
  var len = csize_t(src.len)
  var err = 0'i32
  result.program = clCreateProgramWithSource(d.ctx, 1, addr text, addr len, addr err)
  check d, err, "creating the program"
  if clBuildProgram(result.program, 1, addr d.dev, Handle(toCString(options)), nil, nil) != 0:
    d.problem = "the kernel does not compile:\n" & buildLog(d, result.program)
    discard clReleaseProgram(result.program)
    raise BadOperation
  result.kernel = clCreateKernel(result.program, "run_each", addr err)
  check d, err, "creating the kernel"

proc run*[A, B](d: var Device; k: Kernel[A, B]; xs: seq[A]): seq[B] {.raises.} =
  ## `each` for every element, and wait for the result.
  if xs.len == 0: return @[]
  result = newSeq[B](xs.len)
  var data = xs
  var err = 0'i32
  var a = clCreateBuffer(d.ctx, ReadOnlyCopy, csize_t(xs.len * sizeof(A)), addr data[0], addr err)
  check d, err, "copying the input"
  var b = clCreateBuffer(d.ctx, WriteOnly, csize_t(xs.len * sizeof(B)), nil, addr err)
  if err == 0: err = clSetKernelArg(k.kernel, 0, csize_t(sizeof(Handle)), addr a)
  if err == 0: err = clSetKernelArg(k.kernel, 1, csize_t(sizeof(Handle)), addr b)
  var n = csize_t(xs.len)
  if err == 0: err = clEnqueueNDRangeKernel(d.queue, k.kernel, 1, nil, addr n, nil, 0, nil, nil)
  if err == 0:
    err = clEnqueueReadBuffer(d.queue, b, 1, 0, csize_t(xs.len * sizeof(B)), addr result[0], 0, nil, nil)
  discard clReleaseMemObject(a)
  if b != nil: discard clReleaseMemObject(b)
  check d, err, "running the kernel"

proc close*[A, B](k: Kernel[A, B]) =
  discard clReleaseKernel(k.kernel)
  discard clReleaseProgram(k.program)

proc close*(d: Device) =
  discard clReleaseCommandQueue(d.queue)
  discard clReleaseContext(d.ctx)
