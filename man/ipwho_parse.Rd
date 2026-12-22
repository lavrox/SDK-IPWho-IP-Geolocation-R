\name{ipwho_parse}
\alias{ipwho_parse}
\title{Turn an 'IPWho.org' JSON Response into a Data Frame}
\usage{
ipwho_parse(x)
}
\arguments{
\item{x}{A JSON string, or the same JSON already parsed into a list (for
example with \code{jsonlite::fromJSON(txt, simplifyVector = FALSE)}). It can
be the response for one address or a bulk response.}
}
\value{
A data frame with the same columns as \code{\link{ipwho_lookup}}.
}
\description{
Works offline: it only reads the JSON you give it. It is the function the lookup functions use on every
response, and is useful with responses you saved earlier.
}
\examples{
json <- '{"success":true,"data":{"ip":"76.102.11.203",
  "geoLocation":{"country":"United States","countryCode":"US",
  "region":"California","city":"Los Altos","latitude":37.3793,
  "longitude":-122.12},
  "timezone":{"time_zone":"America/Los_Angeles"},
  "connection":{"asn_number":7922,"asn_org":"Comcast Cable Communications, LLC",
  "connection_type":"Cable/DSL"}}}'
ipwho_parse(json)[, c("ip", "country", "city", "time_zone", "asn_number")]
}
