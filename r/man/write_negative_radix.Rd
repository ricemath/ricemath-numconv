\name{write_negative_radix}
\alias{write_negative_radix}
\title{Write negative radix}
\description{Writes a whole number in a negative base such as −2, with no minus sign. For example −9 in base −2 is 1011. Use it to study or test this unusual number system.}
\usage{write_negative_radix(value, base)}
\arguments{
\item{value}{value is a signed 128-bit whole number, as decimal text or an exact small R number.}
\item{base}{A whole R number from 2 to 36. For a negative base, give its positive size.}
}
\value{One text string. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_negative_radix(-9, 2), "1011"))
}
