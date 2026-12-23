\name{write_cardinal}
\alias{write_cardinal}
\title{Write cardinal}
\description{Writes a whole number in English words, for example "minus one hundred twenty-one". Use it when a person must read the number as text.}
\usage{write_cardinal(value)}
\arguments{
\item{value}{value is a signed 128-bit whole number, as decimal text or an exact small R number.}
}
\value{One text string. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_cardinal(-121), "minus one hundred twenty-one"))
}
