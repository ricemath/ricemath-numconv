! Replays tests/fixtures/fraction.tsv against the Fortran binding, then checks rejected input.
program fractions
  use, intrinsic :: iso_c_binding, only: c_double, c_int64_t
  use ricemath_numconv
  implicit none
  character(len=:), allocatable :: root, text, message
  character(len=8192) :: line
  integer :: unit, ios, status, n_rows, failures, v_int
  logical :: exact
  integer(nc_i128) :: num, den

  failures = 0
  n_rows = 0
  root = get_root()
  open (newunit=unit, file=root // "/tests/fixtures/fraction.tsv", status="old", action="read", iostat=ios)
  if (ios /= 0) error stop "cannot open fixture file"
  do
    read (unit, '(a)', iostat=ios) line
    if (ios /= 0) exit
    if (line(1:1) == "#" .or. line(1:8) == "function") cycle
    n_rows = n_rows + 1
    call row(trim(line))
  end do
  close (unit)
  if (n_rows < 1000) call fail("too few fixture rows")

  ! Rejected input must give a status and must not stop the process.
  call numconv_parse_fraction("1/0", num, den, status, message)
  call expect(status == NC_INVALID .and. index(message, "invalid (1)") == 1, "1/0 rejected with message")
  call numconv_best_fraction(0.5_c_double, 0_c_int64_t, num, den, status)
  call expect(status /= NC_OK, "limit 0 rejected")
  call numconv_best_fraction(0.5_c_double, -1_c_int64_t, num, den, status)
  call expect(status == NC_INVALID, "negative limit rejected")
  call numconv_decimal_digits_needed(3_nc_i128, v_int, status)
  call expect(status /= NC_OK, "denominator 3 has no finite form")
  call numconv_write_mixed(1_nc_i128, -1_nc_i128, text, status, message)
  call expect(status == NC_INVALID, "negative denominator rejected")
  call numconv_best_fraction(1.0e-300_c_double, 10_c_int64_t, num, den, status)
  call expect(status == NC_OVERFLOW, "tiny double overflows")
  call numconv_fraction_to_decimal_text(1_nc_i128, 3_nc_i128, 2, 9, text, exact, status)
  call expect(status /= NC_OK, "bad rounding rejected")
  call numconv_write_mixed(7_nc_i128, 2_nc_i128, text, status)
  call expect(status == NC_OK .and. text == "3 1/2", "process still works")

  if (failures > 0) then
    print '(a,i0,a)', "FAILED: ", failures, " checks"
    error stop 1
  end if
  print '(a,i0)', "Fortran: all 14 fraction functions, fixture rows and error cases passed: ", n_rows

contains

  function get_root() result(r)
    character(len=:), allocatable :: r
    character(len=1024) :: buffer
    integer :: length, stat
    call get_environment_variable("NUMCONV_ROOT", buffer, length, stat)
    if (stat == 0 .and. length > 0) then
      r = buffer(1:length)
    else
      r = ".."
    end if
  end function

  subroutine fail(what)
    character(len=*), intent(in) :: what
    failures = failures + 1
    print '(2a)', "FAIL: ", what
  end subroutine

  subroutine expect(ok, what)
    logical, intent(in) :: ok
    character(len=*), intent(in) :: what
    if (.not. ok) call fail(what)
  end subroutine

  ! The k-th field of a tab or semicolon separated string.
  function field(s, k, sep) result(r)
    character(len=*), intent(in) :: s
    integer, intent(in) :: k
    character(len=1), intent(in) :: sep
    character(len=:), allocatable :: r
    integer :: i, start, count
    count = 1
    start = 1
    r = ""
    do i = 1, len(s) + 1
      if (i > len(s) .or. s(min(i, len(s)):min(i, len(s))) == sep) then
        if (i > len(s) .and. len(s) > 0) then
          if (s(len(s):len(s)) == sep .and. count == k) then
            r = ""
            return
          end if
        end if
        if (count == k) then
          r = s(start:i - 1)
          return
        end if
        count = count + 1
        start = i + 1
      end if
    end do
  end function

  function img(v) result(r)
    integer(nc_i128), intent(in) :: v
    character(len=:), allocatable :: r
    character(len=48) :: buffer
    write (buffer, '(i0)') v
    r = trim(buffer)
  end function

  function pair_text(n, d) result(r)
    integer(nc_i128), intent(in) :: n, d
    character(len=:), allocatable :: r
    r = img(n) // "/" // img(d)
  end function

  function as_int(s) result(v)
    character(len=*), intent(in) :: s
    integer(nc_i128) :: v
    read (s, *) v
  end function

  function as_i64(s) result(v)
    character(len=*), intent(in) :: s
    integer(c_int64_t) :: v
    read (s, *) v
  end function

  function as_real(s) result(v)
    character(len=*), intent(in) :: s
    real(c_double) :: v
    read (s, *) v
  end function

  ! A denominator above huge(int64) does not fit c_int64_t. This function tells whether the row has one.
  function wide_limit(fn, a2) result(flag)
    character(len=*), intent(in) :: fn, a2
    logical :: flag
    flag = .false.
    if (fn == "best_fraction" .or. fn == "best_fraction_text" .or. fn == "nearest_fraction_of" &
        .or. fn == "nearest_fraction_error" .or. fn == "write_feet_inches") then
      if (len(a2) > 19) then
        flag = .true.
      else if (len(a2) == 19) then
        flag = a2 > "9223372036854775807"
      end if
    end if
  end function

  ! The binding must reject a negative int64 limit, which stands for a value above huge(int64).
  function rejected_limit(fn, a1) result(flag)
    character(len=*), intent(in) :: fn, a1
    logical :: flag
    integer(nc_i128) :: n, d, w
    real(c_double) :: e
    character(len=:), allocatable :: got
    integer :: st
    select case (fn)
    case ("best_fraction")
      call numconv_best_fraction(as_real(a1), -1_c_int64_t, n, d, st)
    case ("best_fraction_text")
      call numconv_best_fraction_text(a1, -1_c_int64_t, n, d, st)
    case ("nearest_fraction_of")
      call numconv_nearest_fraction_of(as_real(a1), -1_c_int64_t, w, n, d, st)
    case ("nearest_fraction_error")
      call numconv_nearest_fraction_error(as_real(a1), -1_c_int64_t, e, st)
    case default
      call numconv_write_feet_inches(as_real(a1), -1_c_int64_t, got, st)
    end select
    flag = st == NC_INVALID
  end function

  ! Given one fixture row, when its function runs, then the result equals the oracle value.
  subroutine row(s)
    character(len=*), intent(in) :: s
    character(len=:), allocatable :: fn, args, err, want, scale, a1, a2, a3, a4, got
    integer(nc_i128) :: n, d, w, n2, d2
    real(c_double) :: x, e
    integer :: st, mode, k, digits_out
    logical :: flag, ok
    fn = field(s, 1, char(9))
    args = field(s, 2, char(9))
    err = field(s, 3, char(9))
    want = field(s, 4, char(9))
    scale = field(s, 5, char(9))
    a1 = field(args, 1, ";")
    a2 = field(args, 2, ";")
    a3 = field(args, 3, ";")
    a4 = field(args, 4, ";")
    if (wide_limit(fn, a2)) then
      call expect(rejected_limit(fn, a1), fn // " " // args)
      return
    end if
    select case (fn)
    case ("decimal_text_to_fraction")
      call numconv_decimal_text_to_fraction(args, n, d, st)
      call expect(st == NC_OK .and. pair_text(n, d) == want, fn // " " // args)
    case ("float_to_fraction_exact")
      call numconv_float_to_fraction_exact(as_real(args), n, d, st)
      call expect(st == NC_OK .and. pair_text(n, d) == want, fn // " " // args)
    case ("best_fraction")
      x = as_real(a1)
      call numconv_best_fraction(x, as_i64(a2), n, d, st)
      ok = .false.
      k = 1
      do while (len(field(want, k, "|")) > 0)
        if (pair_text(n, d) == field(want, k, "|")) ok = .true.
        k = k + 1
      end do
      call expect(st == NC_OK .and. ok, fn // " " // args)
      call numconv_float_to_fraction_exact(x, n2, d2, st)
      call numconv_best_fraction_exact(n2, d2, as_i64(a2), w, d, st)
      call expect(st == NC_OK .and. w == n .and. d2 > 0, "exact form of " // args)
    case ("best_fraction_text")
      call numconv_best_fraction_text(a1, as_i64(a2), n, d, st)
      call expect(st == NC_OK .and. pair_text(n, d) == want, fn // " " // args)
    case ("nearest_fraction_of")
      call numconv_nearest_fraction_of(as_real(a1), as_i64(a2), w, n, d, st)
      call expect(st == NC_OK .and. img(w) // "," // img(n) // "," // img(d) == want, fn // " " // args)
    case ("nearest_fraction_error")
      x = as_real(a1)
      call numconv_nearest_fraction_error(x, as_i64(a2), e, st)
      call expect(st == NC_OK .and. abs(e - as_real(want)) <= 1.0e-15_c_double * abs(x) + 1.0e-300_c_double, &
                  fn // " " // args)
    case ("write_feet_inches")
      call numconv_write_feet_inches(as_real(a1), as_i64(a2), got, st)
      call expect(st == NC_OK .and. got == want, fn // " " // args)
    case ("write_mixed")
      n = as_int(a1)
      d = as_int(a2)
      call numconv_write_mixed(n, d, got, st)
      call expect(st == NC_OK .and. got == want, fn // " " // args)
      call numconv_write_fraction(n, d, got, st)
      call numconv_parse_fraction(got, n2, d2, st)
      call numconv_write_mixed(n2, d2, got, st)
      call expect(st == NC_OK .and. got == want, "round trip " // args)
    case ("parse_fraction")
      call numconv_parse_fraction(args, n, d, st)
      if (len(err) > 0) then
        call expect(st == NC_INVALID, fn // " rejects '" // args // "'")
      else
        call expect(st == NC_OK .and. pair_text(n, d) == want, fn // " " // args)
      end if
    case ("is_terminating_decimal")
      call numconv_is_terminating_decimal(as_int(args), flag, st)
      call expect(st == NC_OK .and. (flag .eqv. (want == "true")), fn // " " // args)
    case ("decimal_digits_needed")
      call numconv_decimal_digits_needed(as_int(args), digits_out, st)
      call expect(st == NC_OK .and. digits_out == int(as_int(want)), fn // " " // args)
    case ("fraction_to_decimal_text")
      mode = NC_TOWARD_ZERO
      if (a4 == "half-even") mode = NC_HALF_EVEN
      if (a4 == "half-up") mode = NC_HALF_UP
      call numconv_fraction_to_decimal_text(as_int(a1), as_int(a2), int(as_int(a3)), mode, got, flag, st)
      call expect(st == NC_OK .and. got == want .and. (flag .eqv. (scale == "exact")), fn // " " // args)
    case default
      call fail("unknown fixture function " // fn)
    end select
  end subroutine

end program fractions
