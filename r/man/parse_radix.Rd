\name{parse_radix}
\alias{parse_radix}
\title{Parse radix}
\description{Reads digits in a base from 2 to 36 and gives the number, for example -FF in base 16 gives −255.}
\usage{parse_radix(text, base)}
\arguments{
\item{text}{text is one string in the form described above.}
\item{base}{A whole R number from 2 to 36. For a negative base, give its positive size.}
}
\value{One signed 128-bit value as decimal text. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(parse_radix("-FF", 16), "-255"))
}
