\name{parse_roman}
\alias{parse_roman}
\title{Parse roman}
\description{Reads a Roman numeral in upper case and gives its value. It accepts only the standard form, so IIII and IC are errors.}
\usage{parse_roman(text)}
\arguments{
\item{text}{text is one string in the form described above.}
}
\value{One R integer from 1 to 3999. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(parse_roman("MCMXCIV"), 1994L))
}
