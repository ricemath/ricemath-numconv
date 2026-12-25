\name{decimal_digits_needed}
\alias{decimal_digits_needed}
\title{Decimal digits needed}
\description{Gives the number of decimal digits that 1/denominator needs.}
\usage{decimal_digits_needed(denominator)}
\arguments{
\item{denominator}{denominator is a whole number of 1 or more with a finite decimal form.}
}
\value{One value. Values have no units, except inches for write_feet_inches.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(decimal_digits_needed(8), 3L))
}
