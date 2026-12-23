\name{write_balanced_ternary}
\alias{write_balanced_ternary}
\title{Write balanced ternary}
\description{Writes a whole number in balanced ternary, base 3 with the digits −1, 0 and +1. For example 2 is +-. Use it to study this system, which some early computers used.}
\usage{write_balanced_ternary(value)}
\arguments{
\item{value}{value is a signed 128-bit whole number, as decimal text or an exact small R number.}
}
\value{One text string. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_balanced_ternary(2), "+-"))
}
