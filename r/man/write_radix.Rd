\name{write_radix}
\alias{write_radix}
\title{Write radix}
\description{Writes a whole number in a base from 2 to 36, for example −255 in base 16 as -ff. Use it to print binary, octal or hexadecimal numbers.}
\usage{write_radix(value, base)}
\arguments{
\item{value}{value is a signed 128-bit whole number, as decimal text or an exact small R number.}
\item{base}{A whole R number from 2 to 36. For a negative base, give its positive size.}
}
\value{One text string. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_radix(-255, 16), "-ff"))
}
