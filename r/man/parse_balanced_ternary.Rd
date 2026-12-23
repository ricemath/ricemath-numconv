\name{parse_balanced_ternary}
\alias{parse_balanced_ternary}
\title{Parse balanced ternary}
\description{Reads balanced ternary text made of -, 0 and + and gives the number. For example +- gives 2.}
\usage{parse_balanced_ternary(text)}
\arguments{
\item{text}{text is one string in the form described above.}
}
\value{One signed 128-bit value as decimal text. Values have no units.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(parse_balanced_ternary("+-"), "2"))
}
