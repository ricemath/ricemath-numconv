\name{decimal_text_to_fraction}
\alias{decimal_text_to_fraction}
\title{Decimal text to fraction}
\description{Reads a decimal text such as 1.50 as an exact fraction in lowest terms.}
\usage{decimal_text_to_fraction(text)}
\arguments{
\item{text}{text is one decimal text.}
}
\value{A named character vector with the numerator and the denominator as decimal text, because R has no 128-bit integer. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(decimal_text_to_fraction("1.50"), c(numerator = "3", denominator = "2")))
}
