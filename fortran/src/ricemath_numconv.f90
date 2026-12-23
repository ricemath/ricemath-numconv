! Fortran binding of the numconv C library (header capi/include/ricemath_numconv.h).
module ricemath_numconv
  use, intrinsic :: iso_c_binding
  implicit none
  private

  integer, parameter, public :: nc_i128 = selected_int_kind(38)
  integer, parameter, public :: NC_OK = 0, NC_INVALID = 1, NC_LENGTH = 2, &
                                NC_OVERFLOW = 3, NC_NULL = 4, NC_INTERNAL = 5

  type, bind(c) :: rm_i128
    integer(c_int64_t) :: high
    integer(c_int64_t) :: low
  end type
  type, bind(c) :: rm_detail
    integer(c_int32_t) :: kind
    type(c_ptr) :: argument
    integer(c_size_t) :: argument_len
    type(c_ptr) :: reason
    integer(c_size_t) :: reason_len
    integer(c_size_t) :: expected
    integer(c_size_t) :: found
  end type

  interface
    function c_write_roman(value, out, size, needed, detail) bind(c, name="rm_numconv_write_roman")
      import
      integer(c_int16_t), value :: value
      character(kind=c_char) :: out(*)
      integer(c_size_t), value :: size
      integer(c_size_t) :: needed
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_write_roman
    end function
    function c_write_plain(value, out, size, needed, detail) bind(c, name="rm_numconv_write_cardinal")
      import
      type(rm_i128), value :: value
      character(kind=c_char) :: out(*)
      integer(c_size_t), value :: size
      integer(c_size_t) :: needed
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_write_plain
    end function
    function c_write_ordinal(value, out, size, needed, detail) bind(c, name="rm_numconv_write_ordinal")
      import
      type(rm_i128), value :: value
      character(kind=c_char) :: out(*)
      integer(c_size_t), value :: size
      integer(c_size_t) :: needed
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_write_ordinal
    end function
    function c_write_ordinal_number(value, out, size, needed, detail) &
        bind(c, name="rm_numconv_write_ordinal_number")
      import
      type(rm_i128), value :: value
      character(kind=c_char) :: out(*)
      integer(c_size_t), value :: size
      integer(c_size_t) :: needed
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_write_ordinal_number
    end function
    function c_write_radix(value, base, out, size, needed, detail) bind(c, name="rm_numconv_write_radix")
      import
      type(rm_i128), value :: value
      integer(c_int32_t), value :: base
      character(kind=c_char) :: out(*)
      integer(c_size_t), value :: size
      integer(c_size_t) :: needed
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_write_radix
    end function
    function c_write_negative_radix(value, base, out, size, needed, detail) &
        bind(c, name="rm_numconv_write_negative_radix")
      import
      type(rm_i128), value :: value
      integer(c_int32_t), value :: base
      character(kind=c_char) :: out(*)
      integer(c_size_t), value :: size
      integer(c_size_t) :: needed
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_write_negative_radix
    end function
    function c_write_balanced_ternary(value, out, size, needed, detail) &
        bind(c, name="rm_numconv_write_balanced_ternary")
      import
      type(rm_i128), value :: value
      character(kind=c_char) :: out(*)
      integer(c_size_t), value :: size
      integer(c_size_t) :: needed
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_write_balanced_ternary
    end function
    function c_parse_roman(input, length, out, detail) bind(c, name="rm_numconv_parse_roman")
      import
      character(kind=c_char) :: input(*)
      integer(c_size_t), value :: length
      integer(c_int16_t) :: out
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_parse_roman
    end function
    function c_parse_cardinal(input, length, out, detail) bind(c, name="rm_numconv_parse_cardinal")
      import
      character(kind=c_char) :: input(*)
      integer(c_size_t), value :: length
      type(rm_i128) :: out
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_parse_cardinal
    end function
    function c_parse_radix(input, length, base, out, detail) bind(c, name="rm_numconv_parse_radix")
      import
      character(kind=c_char) :: input(*)
      integer(c_size_t), value :: length
      integer(c_int32_t), value :: base
      type(rm_i128) :: out
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_parse_radix
    end function
    function c_parse_negative_radix(input, length, base, out, detail) &
        bind(c, name="rm_numconv_parse_negative_radix")
      import
      character(kind=c_char) :: input(*)
      integer(c_size_t), value :: length
      integer(c_int32_t), value :: base
      type(rm_i128) :: out
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_parse_negative_radix
    end function
    function c_parse_balanced_ternary(input, length, out, detail) &
        bind(c, name="rm_numconv_parse_balanced_ternary")
      import
      character(kind=c_char) :: input(*)
      integer(c_size_t), value :: length
      type(rm_i128) :: out
      type(rm_detail) :: detail
      integer(c_int32_t) :: c_parse_balanced_ternary
    end function
  end interface

  public :: numconv_write_roman, numconv_write_cardinal, numconv_write_ordinal, &
            numconv_write_ordinal_number, numconv_write_radix, numconv_write_negative_radix, &
            numconv_write_balanced_ternary, numconv_parse_roman, numconv_parse_cardinal, &
            numconv_parse_radix, numconv_parse_negative_radix, numconv_parse_balanced_ternary

contains

  ! Split a 128-bit Fortran integer into the two 64-bit words of the C struct.
  function to_c(v) result(r)
    integer(nc_i128), intent(in) :: v
    type(rm_i128) :: r
    integer(nc_i128) :: hi
    hi = shifta(v, 64)
    r%high = int(hi, c_int64_t)
    r%low = transfer(v - shiftl(hi, 64), 0_c_int64_t)
  end function

  function from_c(r) result(v)
    type(rm_i128), intent(in) :: r
    integer(nc_i128) :: v
    v = shiftl(int(r%high, nc_i128), 64) + int(r%low, nc_i128)
    if (r%low < 0) v = v + shiftl(1_nc_i128, 64)
  end function

  ! Message of an error: status name, status number, argument and reason.
  function describe(status, detail) result(msg)
    integer(c_int32_t), intent(in) :: status
    type(rm_detail), intent(in) :: detail
    character(len=:), allocatable :: msg
    character(kind=c_char), pointer :: arg(:), why(:)
    character(len=8), parameter :: kinds(0:5) = [character(len=8) :: "ok", "invalid", &
        "length", "overflow", "null", "internal"]
    character(len=4) :: number
    integer :: i, k
    k = int(status)
    if (k < 0 .or. k > 5) k = 5
    write (number, '(i0)') k
    msg = trim(kinds(k)) // " (" // trim(number) // "): "
    if (c_associated(detail%argument) .and. detail%argument_len > 0) then
      call c_f_pointer(detail%argument, arg, [detail%argument_len])
      do i = 1, size(arg)
        msg = msg // arg(i)
      end do
      msg = msg // ": "
    end if
    if (c_associated(detail%reason) .and. detail%reason_len > 0) then
      call c_f_pointer(detail%reason, why, [detail%reason_len])
      do i = 1, size(why)
        msg = msg // why(i)
      end do
    end if
  end function

  subroutine finish(rc, detail, status, message)
    integer(c_int32_t), intent(in) :: rc
    type(rm_detail), intent(in) :: detail
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    status = int(rc)
    if (present(message)) then
      if (rc /= 0) then
        message = describe(rc, detail)
      else
        message = ""
      end if
    end if
  end subroutine

  subroutine to_chars(text, arr)
    character(len=*), intent(in) :: text
    character(kind=c_char), allocatable, intent(out) :: arr(:)
    integer :: i
    allocate(arr(max(len(text), 1)))
    arr = c_null_char
    do i = 1, len(text)
      arr(i) = text(i:i)
    end do
  end subroutine

  ! One writer for all seven write functions; id picks the C function.
  subroutine write_any(id, value, base, text, status, message)
    integer, intent(in) :: id, base
    integer(nc_i128), intent(in) :: value
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    character(kind=c_char), allocatable :: buf(:)
    integer(c_size_t) :: needed
    type(rm_detail) :: detail
    integer(c_int32_t) :: rc
    integer :: pass, i
    text = ""
    if (id == 1 .and. (value < 1 .or. value > 65535)) then
      status = NC_INVALID
      if (present(message)) message = "invalid (1): value: expected a whole number from 1 to 3999"
      return
    end if
    if ((id == 3 .or. id == 4) .and. value < 0) then
      status = NC_INVALID
      if (present(message)) message = "invalid (1): value: expected a whole number from 0 up"
      return
    end if
    allocate(buf(160))
    do pass = 1, 2
      detail = rm_detail(0, c_null_ptr, 0_c_size_t, c_null_ptr, 0_c_size_t, 0_c_size_t, 0_c_size_t)
      needed = 0
      select case (id)
      case (1)
        rc = c_write_roman(int(value, c_int16_t), buf, int(size(buf), c_size_t), needed, detail)
      case (2)
        rc = c_write_plain(to_c(value), buf, int(size(buf), c_size_t), needed, detail)
      case (3)
        rc = c_write_ordinal(to_c(value), buf, int(size(buf), c_size_t), needed, detail)
      case (4)
        rc = c_write_ordinal_number(to_c(value), buf, int(size(buf), c_size_t), needed, detail)
      case (5)
        rc = c_write_radix(to_c(value), int(base, c_int32_t), buf, int(size(buf), c_size_t), needed, detail)
      case (6)
        rc = c_write_negative_radix(to_c(value), int(base, c_int32_t), buf, int(size(buf), c_size_t), &
                                    needed, detail)
      case default
        rc = c_write_balanced_ternary(to_c(value), buf, int(size(buf), c_size_t), needed, detail)
      end select
      if (rc == 0) exit
      if (rc /= 2 .or. detail%expected <= int(size(buf), c_size_t)) exit
      deallocate(buf)
      allocate(buf(detail%expected))
    end do
    if (rc == 0) then
      text = repeat(" ", int(needed))
      do i = 1, int(needed)
        text(i:i) = buf(i)
      end do
    end if
    call finish(rc, detail, status, message)
  end subroutine

  ! One reader for the four parsers that give a 128-bit value.
  subroutine parse_any(id, text, base, value, status, message)
    integer, intent(in) :: id, base
    character(len=*), intent(in) :: text
    integer(nc_i128), intent(out) :: value
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    character(kind=c_char), allocatable :: arr(:)
    type(rm_i128) :: out
    type(rm_detail) :: detail
    integer(c_int32_t) :: rc
    integer(c_size_t) :: n
    value = 0
    out = rm_i128(0_c_int64_t, 0_c_int64_t)
    n = int(len(text), c_size_t)
    call to_chars(text, arr)
    detail = rm_detail(0, c_null_ptr, 0_c_size_t, c_null_ptr, 0_c_size_t, 0_c_size_t, 0_c_size_t)
    select case (id)
    case (1)
      rc = c_parse_cardinal(arr, n, out, detail)
    case (2)
      rc = c_parse_radix(arr, n, int(base, c_int32_t), out, detail)
    case (3)
      rc = c_parse_negative_radix(arr, n, int(base, c_int32_t), out, detail)
    case default
      rc = c_parse_balanced_ternary(arr, n, out, detail)
    end select
    if (rc == 0) value = from_c(out)
    call finish(rc, detail, status, message)
  end subroutine

  subroutine numconv_write_roman(value, text, status, message)
    integer, intent(in) :: value
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call write_any(1, int(value, nc_i128), 0, text, status, message)
  end subroutine

  subroutine numconv_write_cardinal(value, text, status, message)
    integer(nc_i128), intent(in) :: value
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call write_any(2, value, 0, text, status, message)
  end subroutine

  subroutine numconv_write_ordinal(value, text, status, message)
    integer(nc_i128), intent(in) :: value
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call write_any(3, value, 0, text, status, message)
  end subroutine

  subroutine numconv_write_ordinal_number(value, text, status, message)
    integer(nc_i128), intent(in) :: value
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call write_any(4, value, 0, text, status, message)
  end subroutine

  subroutine numconv_write_radix(value, base, text, status, message)
    integer(nc_i128), intent(in) :: value
    integer, intent(in) :: base
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call write_any(5, value, base, text, status, message)
  end subroutine

  subroutine numconv_write_negative_radix(value, base, text, status, message)
    integer(nc_i128), intent(in) :: value
    integer, intent(in) :: base
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call write_any(6, value, base, text, status, message)
  end subroutine

  subroutine numconv_write_balanced_ternary(value, text, status, message)
    integer(nc_i128), intent(in) :: value
    character(len=:), allocatable, intent(out) :: text
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call write_any(7, value, 0, text, status, message)
  end subroutine

  subroutine numconv_parse_roman(text, value, status, message)
    character(len=*), intent(in) :: text
    integer, intent(out) :: value
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    character(kind=c_char), allocatable :: arr(:)
    integer(c_int16_t) :: out
    type(rm_detail) :: detail
    integer(c_int32_t) :: rc
    value = 0
    out = 0
    call to_chars(text, arr)
    detail = rm_detail(0, c_null_ptr, 0_c_size_t, c_null_ptr, 0_c_size_t, 0_c_size_t, 0_c_size_t)
    rc = c_parse_roman(arr, int(len(text), c_size_t), out, detail)
    if (rc == 0) value = int(out)
    call finish(rc, detail, status, message)
  end subroutine

  subroutine numconv_parse_cardinal(text, value, status, message)
    character(len=*), intent(in) :: text
    integer(nc_i128), intent(out) :: value
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call parse_any(1, text, 0, value, status, message)
  end subroutine

  subroutine numconv_parse_radix(text, base, value, status, message)
    character(len=*), intent(in) :: text
    integer, intent(in) :: base
    integer(nc_i128), intent(out) :: value
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call parse_any(2, text, base, value, status, message)
  end subroutine

  subroutine numconv_parse_negative_radix(text, base, value, status, message)
    character(len=*), intent(in) :: text
    integer, intent(in) :: base
    integer(nc_i128), intent(out) :: value
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call parse_any(3, text, base, value, status, message)
  end subroutine

  subroutine numconv_parse_balanced_ternary(text, value, status, message)
    character(len=*), intent(in) :: text
    integer(nc_i128), intent(out) :: value
    integer, intent(out) :: status
    character(len=:), allocatable, intent(out), optional :: message
    call parse_any(4, text, 0, value, status, message)
  end subroutine

end module ricemath_numconv
