! The host of the library reload: it owns the state, opens a library, looks up its procedures
! again after each load and closes the old library. Commands come on stdin.
program host
  use, intrinsic :: iso_c_binding
  implicit none

  type, bind(c) :: cart_t
    integer(c_int) :: price
  end type cart_t
  type, bind(c) :: state_t
    integer(c_int) :: count
    type(cart_t) :: cart
    integer(c_int) :: neighbor
  end type state_t

  abstract interface
    subroutine step_t(state) bind(c)
      import :: state_t
      type(state_t), intent(inout) :: state
    end subroutine step_t
  end interface

  interface
    type(c_ptr) function dlopen(path, mode) bind(c)
      import :: c_ptr, c_char, c_int
      character(kind=c_char), intent(in) :: path(*)
      integer(c_int), value :: mode
    end function dlopen
    type(c_funptr) function dlsym(handle, name) bind(c)
      import :: c_ptr, c_funptr, c_char
      type(c_ptr), value :: handle
      character(kind=c_char), intent(in) :: name(*)
    end function dlsym
    integer(c_int) function dlclose(handle) bind(c)
      import :: c_ptr, c_int
      type(c_ptr), value :: handle
    end function dlclose
    integer(c_int) function pthread_create(thread, attributes, start, argument) bind(c)
      import :: c_ptr, c_funptr, c_int, c_long
      integer(c_long), intent(out) :: thread
      type(c_ptr), value :: attributes
      type(c_funptr), value :: start
      type(c_ptr), value :: argument
    end function pthread_create
    integer(c_int) function usleep(usec) bind(c)
      import :: c_int
      integer(c_int), value :: usec
    end function usleep
  end interface

  type(state_t), target :: state
  integer(c_int), target, volatile :: word = 0
  type(c_ptr) :: current, previous
  type(c_funptr) :: run_address
  procedure(step_t), pointer, bind(c) :: step
  character(len=64) :: line
  integer(c_long) :: thread
  integer(c_int) :: status
  integer :: iostat
  character(len=6), parameter :: words(0:3) = [character(len=6) :: "", "old", "new", "misfit"]

  state = state_t(0, cart_t(5), 1234)
  current = c_null_ptr
  call load("v1")
  do
    read (*, '(a)', iostat=iostat) line
    if (iostat /= 0) exit
    if (line == "step") then
      call step(state)
      cycle
    else if (line(1:5) == "load ") then
      call load(trim(line(6:)))
      write (*, '(a)') "loaded"
    else if (line == "close") then
      status = dlclose(previous)
      status = usleep(200000_c_int)
      write (*, '(a)') "closed"
    else if (line == "start") then
      status = pthread_create(thread, c_null_ptr, run_address, c_loc(word))
      write (*, '(a)') "started"
    else if (line == "loop") then
      status = usleep(200000_c_int)
      write (*, '(a)') trim(words(word))
    end if
    flush (6)
  end do

contains

  subroutine load(name)
    character(len=*), intent(in) :: name
    type(c_funptr) :: address
    previous = current
    current = dlopen("./lib" // name // ".so" // c_null_char, 2_c_int)
    if (.not. c_associated(current)) error stop "dlopen failed"
    address = dlsym(current, "step" // c_null_char)
    call c_f_procpointer(address, step)
    run_address = dlsym(current, "run" // c_null_char)
  end subroutine load

end program host
