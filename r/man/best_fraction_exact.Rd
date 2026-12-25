\name{best_fraction_exact}
\alias{best_fraction_exact}
\title{Best fraction exact}
\description{Gives the fraction nearest to numerator/denominator with a denominator of at most max_denominator.}
\usage{best_fraction_exact(numerator, denominator, max_denominator)}
\arguments{
\item{numerator}{numerator is a whole number, as decimal text or an exact small number.}
\item{denominator}{denominator is a whole number of 1 or more.}
\item{max_denominator}{max_denominator is a whole number of 1 or more.}
}
\value{A named character vector with the numerator and the denominator as decimal text, because R has no 128-bit integer. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(best_fraction_exact("355", "113", 10), c(numerator = "22", denominator = "7")))
}
