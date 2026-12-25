\name{write_mixed}
\alias{write_mixed}
\title{Write mixed}
\description{Writes a mixed number such as 133 15/26.}
\usage{write_mixed(numerator, denominator)}
\arguments{
\item{numerator}{numerator is a whole number, as decimal text or an exact small number.}
\item{denominator}{denominator is a whole number of 1 or more.}
}
\value{One value. Values have no units, except inches for write_feet_inches.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_mixed(3473, 26), "133 15/26"))
}
