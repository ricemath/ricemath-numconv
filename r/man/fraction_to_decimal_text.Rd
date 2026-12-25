\name{fraction_to_decimal_text}
\alias{fraction_to_decimal_text}
\title{Fraction to decimal text}
\description{Writes a fraction as decimal text with the given digits after the point.}
\usage{fraction_to_decimal_text(numerator, denominator, digits, rounding = "half-even")}
\arguments{
\item{numerator}{numerator is a whole number, as decimal text or an exact small number.}
\item{denominator}{denominator is a whole number of 1 or more.}
\item{digits}{digits is the number of digits after the point.}
\item{rounding}{rounding is "half-even", "half-up" or "toward-zero".}
}
\value{A list with text and exact. exact is TRUE when no digit was lost.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(fraction_to_decimal_text(1, 8, 3), list(text = "0.125", exact = TRUE)))
}
