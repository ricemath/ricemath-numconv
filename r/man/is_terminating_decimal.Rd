\name{is_terminating_decimal}
\alias{is_terminating_decimal}
\title{Is terminating decimal}
\description{Tells whether 1/denominator has a finite decimal form.}
\usage{is_terminating_decimal(denominator)}
\arguments{
\item{denominator}{denominator is a whole number of 1 or more.}
}
\value{One value. Values have no units, except inches for write_feet_inches.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(is_terminating_decimal(8), TRUE))
}
