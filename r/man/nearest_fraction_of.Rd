\name{nearest_fraction_of}
\alias{nearest_fraction_of}
\title{Nearest fraction of}
\description{Splits x into a whole part, a numerator and a denominator at a fixed denominator. The result is not reduced.}
\usage{nearest_fraction_of(x, denominator)}
\arguments{
\item{x}{x is one number.}
\item{denominator}{denominator is a whole number of 1 or more.}
}
\value{A named character vector with whole, numerator and denominator as decimal text. The result is not reduced.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(nearest_fraction_of(2.3, 16), c(whole = "2", numerator = "5", denominator = "16")))
}
