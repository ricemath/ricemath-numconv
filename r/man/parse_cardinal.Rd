\name{parse_cardinal}
\alias{parse_cardinal}
\title{Parse cardinal}
\description{Reads English number words and gives the number, for example "one million one" gives 1000001. Use it to read text that write_cardinal wrote.}
\usage{parse_cardinal(text)}
\arguments{
\item{text}{text is one string in the form described above.}
}
\value{One signed 128-bit value as decimal text. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(parse_cardinal("minus one hundred twenty-one"), "-121"))
}
