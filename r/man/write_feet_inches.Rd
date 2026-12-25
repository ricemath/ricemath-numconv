\name{write_feet_inches}
\alias{write_feet_inches}
\title{Write feet inches}
\description{Writes a length in inches as feet, inches and a fraction, such as 5' 3 7/16".}
\usage{write_feet_inches(total_inches, denominator)}
\arguments{
\item{total_inches}{total_inches is one number, in inches.}
\item{denominator}{denominator is a whole number of 1 or more.}
}
\value{One value. Values have no units, except inches for write_feet_inches.}
\details{Invalid input or integer overflow raises an R error with an argument and reason. C errors also give a status name and number.}
\examples{
stopifnot(identical(write_feet_inches(63.44, 16), "5' 3 7/16\""))
}
