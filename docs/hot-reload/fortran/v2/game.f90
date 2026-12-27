! v2 adds a field.
module game
  use, intrinsic :: iso_c_binding
  implicit none

  type, bind(c) :: cart_t
    integer(c_int) :: price
    integer(c_int) :: discount
  end type cart_t

  ! Made by the host from the types of v1; every version gets a pointer to it.
  type, bind(c) :: state_t
    integer(c_int) :: count
    type(cart_t) :: cart
    integer(c_int) :: neighbor
  end type state_t

  integer :: calls = 0 ! a variable of the library, counted like state%count

  interface
    integer(c_int) function usleep(usec) bind(c)
      import :: c_int
      integer(c_int), value :: usec
    end function usleep
  end interface

contains

  subroutine step(state) bind(c, name="step")
    type(state_t), intent(inout) :: state
    state%count = state%count + 1
    calls = calls + 1
    write (*, '(i0, " new calls=", i0, " price=", i0, " discount=", i0)') state%count, calls, state%cart%price, state%cart%discount
    flush (6)
  end subroutine step

  ! Never returns.
  function run(word) bind(c, name="run") result(none)
    type(c_ptr), value :: word
    type(c_ptr) :: none
    integer(c_int), pointer, volatile :: seen
    integer(c_int) :: status
    none = c_null_ptr
    call c_f_pointer(word, seen)
    do
      seen = 2
      status = usleep(10000_c_int)
    end do
  end function run

end module game
