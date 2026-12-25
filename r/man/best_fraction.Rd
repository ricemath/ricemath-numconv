\name{best_fraction}
\alias{best_fraction}
\title{Best fraction}
\description{Gives the fraction nearest to x with a denominator of at most max_denominator.}
\usage{best_fraction(x, max_denominator)}
\arguments{
\item{x}{x is one number.}
\item{max_denominator}{max_denominator is a whole number of 1 or more, as an exact small number or decimal text.}
}
\value{A named character vector with the numerator and the denominator as decimal text, because R has no 128-bit integer. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(best_fraction(3.141592653589793, 10), c(numerator = "22", denominator = "7")))
}
