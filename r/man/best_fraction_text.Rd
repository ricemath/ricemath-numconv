\name{best_fraction_text}
\alias{best_fraction_text}
\title{Best fraction text}
\description{Gives the best fraction of a decimal text with a denominator of at most max_denominator.}
\usage{best_fraction_text(text, max_denominator)}
\arguments{
\item{text}{text is one decimal text.}
\item{max_denominator}{max_denominator is a whole number of 1 or more.}
}
\value{A named character vector with the numerator and the denominator as decimal text, because R has no 128-bit integer. The largest numerator is 2^127 - 1 and the largest denominator is 2^128 - 1.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(best_fraction_text("0.333", 10), c(numerator = "1", denominator = "3")))
}
