# ipwho: IP geolocation in R with the IPWho.org API

R client for the [IPWho.org](https://www.ipwho.org) IP geolocation API. Look up
the location and network details of IPv4 and IPv6 addresses and get data frames
back: country, region, city, coordinates, time zone, currency, flag and the
network (ASN, ISP) that announces the address. The three calls are `lookup`,
`me` and `bulk`, like the other [IPWho.org SDKs](https://www.ipwho.org/docs).

- Product: [ipwho.org](https://www.ipwho.org)
- API docs: [ipwho.org/docs](https://www.ipwho.org/docs)
- Free API key: [ipwho.org/free-plan](https://www.ipwho.org/free-plan)
- API host: `https://api.ipwho.org`

## Installation

Once the package is on CRAN:

```r
install.packages("ipwho")
```

From GitHub:

```r
# install.packages("remotes")
remotes::install_github("lavrox/SDK-IPWho-IP-Geolocation-R")
```

Requires R 4.1 or newer. Imports `httr2` and `jsonlite`.

## API key

Create a free key at [ipwho.org/free-plan](https://www.ipwho.org/free-plan) and
store it in the `IPWHO_API_KEY` environment variable, for example in
`~/.Renviron`:

```
IPWHO_API_KEY=your-key-here
```

The key is sent in the `X-API-Key` request header, never in the URL.

## Quick start

```r
library(ipwho)

ipwho_lookup("76.102.11.203")                    # GET /ip/{ip}
ipwho_me()                                       # GET /me
ipwho_bulk(c("76.102.11.203", "1.1.1.1"))        # GET /bulk/{a,b,c}
```

Each call returns a data frame with one row per address:

| Column group | Columns |
|---|---|
| Request | `ip`, `success`, `message` |
| Location | `continent`, `continent_code`, `country`, `country_code`, `capital`, `region`, `region_code`, `city`, `postal_code`, `dial_code`, `is_in_eu`, `latitude`, `longitude`, `accuracy_radius` |
| Time | `time_zone`, `tz_abbr`, `utc_offset_seconds`, `is_dst`, `utc_offset`, `current_time` |
| Flag | `flag_icon`, `flag_unicode` |
| Currency | `currency_code`, `currency_symbol`, `currency_name`, `currency_name_plural` |
| Network | `asn_number`, `asn_org`, `isp`, `org`, `domain`, `connection_type` |

Values the API does not have are `NA`. `region` and `city` can be `NA`, so check
before you use them. In `ipwho_bulk()`, an address the API rejects gives a row
with `success = FALSE` and a `message`.

`connection_type` is `"Cable/DSL"`, `"Cellular"`, `"Corporate"`, `"Satellite"`
or `NA`.

## Errors

A single lookup that fails stops with an error of class `ipwho_error` and the
HTTP status in the message (404 for an invalid or reserved address, 401 for a
wrong key, 429 for the rate limit). With no key set the functions stop before
sending a request, and connection failures raise httr2's own errors. Error
messages never contain the API key.

```r
res <- tryCatch(ipwho_lookup("not-an-address"), ipwho_error = function(e) NULL)
```

## Offline parsing

`ipwho_parse()` turns a saved JSON response into the same data frame, with no
network call. The vignette (`vignette("ipwho")`) shows it.

## License

MIT, see [LICENSE.md](LICENSE.md).
