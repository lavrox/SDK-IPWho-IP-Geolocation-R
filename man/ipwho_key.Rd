\name{ipwho_key}
\alias{ipwho_key}
\title{Read the 'IPWho.org' API Key from the Environment}
\usage{
ipwho_key()
}
\value{
The value of the \code{IPWHO_API_KEY} environment variable, or an empty
string when it is not set.
}
\description{
This is the default for the \code{api_key} argument of the lookup functions.
Set the variable in your \file{.Renviron} file or with \code{Sys.setenv()}.
}
\examples{
nzchar(ipwho_key())
}
