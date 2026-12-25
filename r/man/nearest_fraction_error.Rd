\name{nearest_fraction_error}
\alias{nearest_fraction_error}
\title{Nearest fraction error}
\description{Gives the signed error of the nearest fraction with the given denominator.}
\usage{nearest_fraction_error(x, denominator)}
\arguments{
\item{x}{x is one number.}
\item{denominator}{denominator is a whole number of 1 or more.}
}
\value{One value. Values have no units, except inches for write_feet_inches.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(round(nearest_fraction_error(2.3, 16), 6), -0.0125))
}
