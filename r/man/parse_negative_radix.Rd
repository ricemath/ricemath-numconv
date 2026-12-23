\name{parse_negative_radix}
\alias{parse_negative_radix}
\title{Parse negative radix}
\description{Reads signless digits in a negative base such as −2 and gives the number. For example 1011 in base −2 gives −9.}
\usage{parse_negative_radix(text, base)}
\arguments{
\item{text}{text is one string in the form described above.}
\item{base}{A whole R number from 2 to 36. For a negative base, give its positive size.}
}
\value{One signed 128-bit value as decimal text. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(parse_negative_radix("1011", 2), "-9"))
}
