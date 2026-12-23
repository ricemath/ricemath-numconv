! Replays tests/fixtures/values.tsv against the Fortran binding, then checks rejected input.
program replay
  use ricemath_numconv
  implicit none
  character(len=:), allocatable :: root, text, message
  character(len=8192) :: line
  integer :: unit, ios, status, n_rows, failures, v
  integer(nc_i128) :: value, parsed

  failures = 0
  n_rows = 0
  root = get_root()
  open (newunit=unit, file=root // "/tests/fixtures/values.tsv", status="old", action="read", iostat=ios)
  if (ios /= 0) error stop "cannot open fixture file"
  do
    read (unit, '(a)', iostat=ios) line
    if (ios /= 0) exit
    if (line(1:1) == "#" .or. line(1:8) == "function") cycle
    n_rows = n_rows + 1
    call row(trim_cr(line))
  end do
  close (unit)
  if (n_rows < 4000) call fail("too few fixture rows")

  ! Rejected input must give a status and must not stop the process.
  call numconv_write_roman(0, text, status, message)
  call expect(status == NC_INVALID, "roman 0 rejected")
  call numconv_write_roman(70000, text, status, message)
  call expect(status == NC_INVALID, "roman 70000 rejected")
  call numconv_write_radix(5_nc_i128, 1, text, status, message)
  call expect(status /= NC_OK .and. len(message) > 0, "base 1 rejected with message")
  call numconv_write_radix(5_nc_i128, 37, text, status)
  call expect(status /= NC_OK, "base 37 rejected without message argument")
  call numconv_write_ordinal(-1_nc_i128, text, status, message)
  call expect(status == NC_INVALID, "negative ordinal rejected")
  call numconv_parse_radix("2", 2, value, status, message)
  call expect(status == NC_INVALID .and. index(message, "invalid (1)") == 1, "digit 2 in base 2")
  call numconv_parse_radix("zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz", 36, value, status, message)
  call expect(status == NC_OVERFLOW, "parse overflow")
  call numconv_parse_roman("", v, status, message)
  call expect(status == NC_INVALID, "empty roman")
  call numconv_parse_cardinal("one and two", value, status, message)
  call expect(status == NC_INVALID, "bad cardinal")
  call numconv_write_cardinal(huge(1_nc_i128), text, status)
  call expect(status == NC_OK .and. len(text) > 100, "largest value")
  call numconv_write_cardinal(-huge(1_nc_i128) - 1_nc_i128, text, status)
  call expect(status == NC_OK, "smallest value")
  call numconv_parse_cardinal(text, parsed, status)
  call expect(status == NC_OK .and. parsed == -huge(1_nc_i128) - 1_nc_i128, "smallest value round trip")

  if (failures > 0) then
    print '(a,i0,a)', "FAILED: ", failures, " checks"
    error stop 1
  end if
  print '(a,i0,a)', "Fortran: all 12 functions, fixture rows and error cases passed: ", n_rows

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

  function trim_cr(s) result(r)
    character(len=*), intent(in) :: s
    character(len=:), allocatable :: r
    integer :: n
    n = len_trim(s)
    if (n > 0) then
      if (s(n:n) == char(13)) n = n - 1
    end if
    r = s(1:n)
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

  ! Fields are: function, args, error, value, scale (tab separated).
  subroutine row(s)
    character(len=*), intent(in) :: s
    character(len=:), allocatable :: fn, args, err, want
    integer :: i, cnt, pos(4)
    cnt = 0
    do i = 1, len(s)
      if (s(i:i) == char(9)) then
        cnt = cnt + 1
        if (cnt <= 4) pos(cnt) = i
      end if
    end do
    if (cnt < 4) then
      call fail("bad fixture line: " // s)
      return
    end if
    fn = s(1:pos(1) - 1)
    args = s(pos(1) + 1:pos(2) - 1)
    err = s(pos(2) + 1:pos(3) - 1)
    want = s(pos(3) + 1:pos(4) - 1)
    if (fn(1:6) == "parse_") then
      call check_rejected(fn, args, err)
    else
      call check_write(fn, args, want)
    end if
  end subroutine

  subroutine check_rejected(fn, args, err)
    character(len=*), intent(in) :: fn, args, err
    integer :: v2, st
    integer(nc_i128) :: x
    select case (fn)
    case ("parse_roman")
      call numconv_parse_roman(args, v2, st)
    case ("parse_cardinal")
      call numconv_parse_cardinal(args, x, st)
    case default
      call fail("unknown parse fixture " // fn)
      return
    end select
    if (err == "invalid") then
      call expect(st == NC_INVALID, fn // " rejects '" // args // "'")
    else
      call expect(st /= NC_OK, fn // " rejects '" // args // "'")
    end if
  end subroutine

  subroutine check_write(fn, args, want)
    character(len=*), intent(in) :: fn, args, want
    integer :: semi, b, st, v2
    integer(nc_i128) :: x, back
    character(len=:), allocatable :: got
    logical :: round
    semi = index(args, ";")
    b = 0
    if (semi > 0) then
      read (args(semi + 1:), *) b
      read (args(1:semi - 1), *) x
    else
      read (args, *) x
    end if
    round = .true.
    select case (fn)
    case ("roman")
      call numconv_write_roman(int(x), got, st)
    case ("cardinal")
      call numconv_write_cardinal(x, got, st)
    case ("ordinal")
      call numconv_write_ordinal(x, got, st)
      round = .false.
    case ("ordinal_number")
      call numconv_write_ordinal_number(x, got, st)
      round = .false.
    case ("radix")
      call numconv_write_radix(x, b, got, st)
    case ("negative_radix")
      call numconv_write_negative_radix(x, b, got, st)
    case ("balanced_ternary")
      call numconv_write_balanced_ternary(x, got, st)
    case default
      call fail("unknown fixture function " // fn)
      return
    end select
    if (st /= NC_OK) then
      call fail(fn // " failed for " // args)
      return
    end if
    if (got /= want) then
      call fail(fn // " " // args // ": got '" // got // "' want '" // want // "'")
      return
    end if
    if (.not. round) return
    select case (fn)
    case ("roman")
      call numconv_parse_roman(want, v2, st)
      back = v2
    case ("cardinal")
      call numconv_parse_cardinal(want, back, st)
    case ("radix")
      call numconv_parse_radix(want, b, back, st)
    case ("negative_radix")
      call numconv_parse_negative_radix(want, b, back, st)
    case default
      call numconv_parse_balanced_ternary(want, back, st)
    end select
    call expect(st == NC_OK .and. back == x, "round trip " // fn // " " // args)
  end subroutine

end program replay
