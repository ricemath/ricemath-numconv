\name{write_ordinal_number}
\alias{write_ordinal_number}
\title{Write ordinal number}
\description{Writes a position as digits with a short ending, for example "21st" or "112th". Use it for labels such as "3rd place".}
\usage{write_ordinal_number(value)}
\arguments{
\item{value}{value is an unsigned 128-bit whole number, as decimal text or an exact small R number.}
}
\value{One text string. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_ordinal_number(112), "112th"))
}
