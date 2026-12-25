\name{parse_fraction}
\alias{parse_fraction}
\title{Parse fraction}
\description{Reads 37/16 or 2 5/16 as a fraction in lowest terms.}
\usage{parse_fraction(text)}
\arguments{
\item{text}{text is one fraction text.}
}
\value{A named character vector with the numerator and the denominator as decimal text, because R has no 128-bit integer. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(parse_fraction("2 5/16"), c(numerator = "37", denominator = "16")))
}
