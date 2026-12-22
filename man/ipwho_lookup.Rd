\name{ipwho_lookup}
\alias{ipwho_lookup}
\alias{ipwho_me}
\alias{ipwho_bulk}
\title{Look Up IP Addresses with the 'IPWho.org' API}
\usage{
ipwho_lookup(ip, api_key = ipwho_key(), base_url = "https://api.ipwho.org",
  timeout = 30)

ipwho_me(api_key = ipwho_key(), base_url = "https://api.ipwho.org",
  timeout = 30)

ipwho_bulk(ips, api_key = ipwho_key(), base_url = "https://api.ipwho.org",
  chunk_size = 50L, timeout = 30)
}
\arguments{
\item{ip}{A single IPv4 or IPv6 address, as a string.}

\item{ips}{A character vector of IPv4 or IPv6 addresses.}

\item{api_key}{Your 'IPWho.org' API key. Defaults to the \code{IPWHO_API_KEY}
environment variable. The key is sent in the \code{X-API-Key} request header
and is never put in the URL.}

\item{base_url}{The API host. Must start with \code{https://}. The key is sent
to this host, so only change it for an endpoint you trust.}

\item{chunk_size}{How many addresses \code{ipwho_bulk()} sends in one request.
Longer vectors are split into several requests and the rows are combined.
If the API returns a different number of rows than addresses sent, a warning
is given.}

\item{timeout}{Seconds to wait for each request.}
}
\value{
A data frame with one row per address and these columns:
\describe{
  \item{ip, success, message}{The address, whether the API answered
    successfully for it, and the API's error message when it did not.}
  \item{continent, continent_code, country, country_code, capital, region,
    region_code, city, postal_code, dial_code}{Location names and codes
    (character).}
  \item{is_in_eu}{Logical.}
  \item{latitude, longitude, accuracy_radius}{Numeric.}
  \item{time_zone, tz_abbr, utc_offset, current_time}{Time zone name,
    abbreviation, offset as text such as \code{"-08:00"}, and the local time
    at the address as text.}
  \item{utc_offset_seconds}{Numeric offset from UTC in seconds.}
  \item{is_dst}{Logical.}
  \item{flag_icon, flag_unicode}{The country flag emoji and its Unicode
    code points.}
  \item{currency_code, currency_symbol, currency_name,
    currency_name_plural}{The currency of the country.}
  \item{asn_number, asn_org, isp, org, domain, connection_type}{The network
    that announces the address. \code{connection_type} is one of
    \code{"Cable/DSL"}, \code{"Cellular"}, \code{"Corporate"},
    \code{"Satellite"} or \code{NA}.}
}
Any value the API does not have is \code{NA}; \code{region} and \code{city} in
particular can be \code{NA}. In \code{ipwho_bulk()} an address the API rejects
gives a row with \code{success = FALSE}, a \code{message} and \code{NA}
everywhere else.
}
\description{
\code{ipwho_lookup()} looks up one address, \code{ipwho_me()} looks up the
public address your request comes from, and \code{ipwho_bulk()} looks up
several addresses.

A free API key is available at \url{https://www.ipwho.org/free-plan}. The
column names are the API's field names in snake_case. The data frame holds
location, time zone, flag, currency and network fields.
}
\details{
All three functions stop with an error of class \code{ipwho_error} when the API
answers with an HTTP error, for example for an address that is invalid or
reserved (HTTP 404), a wrong key (HTTP 401) or the rate limit (HTTP 429). With
no key set they stop before sending a request, and connection failures raise
the errors of the httr2 package. The error message never contains the API key.
In \code{ipwho_bulk()}, if one request of several fails, the rows already
fetched are discarded.
}
\examples{
\donttest{
# These examples call the live API and need a key in IPWHO_API_KEY.
if (nzchar(ipwho_key())) {
  ipwho_lookup("76.102.11.203")
  ipwho_bulk(c("76.102.11.203", "1.1.1.1"))
}
}
}
