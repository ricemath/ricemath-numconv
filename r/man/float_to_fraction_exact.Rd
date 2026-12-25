\name{float_to_fraction_exact}
\alias{float_to_fraction_exact}
\title{Float to fraction exact}
\description{Gives the exact value of a double as a fraction in lowest terms.}
\usage{float_to_fraction_exact(x)}
\arguments{
\item{x}{x is one number.}
}
\value{A named character vector with the numerator and the denominator as decimal text, because R has no 128-bit integer. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(float_to_fraction_exact(0.5), c(numerator = "1", denominator = "2")))
}
