\name{write_roman}
\alias{write_roman}
\title{Write roman}
\description{Writes a number from 1 to 3999 as a Roman numeral in upper case. Use it for dates, chapter numbers and similar labels.}
\usage{write_roman(value)}
\arguments{
\item{value}{value is a whole number from 1 to 3999, as decimal text or an exact small R number.}
}
\value{One text string. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_roman(1994), "MCMXCIV"))
}
