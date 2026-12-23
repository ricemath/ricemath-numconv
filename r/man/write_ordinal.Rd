\name{write_ordinal}
\alias{write_ordinal}
\title{Write ordinal}
\description{Writes a position in English words, for example "one thousand twenty-first". Use it for "first", "second", "third" in running text.}
\usage{write_ordinal(value)}
\arguments{
\item{value}{value is an unsigned 128-bit whole number, as decimal text or an exact small R number.}
}
\value{One text string. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_ordinal(1021), "one thousand twenty-first"))
}
