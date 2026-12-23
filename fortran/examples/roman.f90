program roman
  use ricemath_numconv
  implicit none
  character(len=:), allocatable :: text
  integer :: status
  integer(nc_i128) :: value

  call numconv_write_roman(2026, text, status)
  print '(a)', text
  call numconv_write_cardinal(-121_nc_i128, text, status)
  print '(a)', text
  call numconv_write_radix(255_nc_i128, 16, text, status)
  print '(a)', text
  call numconv_parse_radix("ff", 16, value, status)
  print '(i0)', value
end program roman
