\name{write_fraction}
\alias{write_fraction}
\title{Write fraction}
\description{Writes a fraction such as 37/16.}
\usage{write_fraction(numerator, denominator)}
\arguments{
\item{numerator}{numerator is a whole number, as decimal text or an exact small number.}
\item{denominator}{denominator is a whole number of 1 or more.}
}
\value{One value. Values have no units, except inches for write_feet_inches.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_fraction(37, 16), "37/16"))
}
