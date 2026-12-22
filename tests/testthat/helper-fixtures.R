# Recorded shape of a real reply for 76.102.11.203 (shortened where noted).
fixture_ok <- list(
  success = TRUE,
  data = list(
    ip = "76.102.11.203",
    geoLocation = list(
      continent = "North America", continentCode = "NA",
      country = "United States", countryCode = "US", capital = "Washington",
      region = "California", regionCode = "CA", city = "Los Altos",
      postal_Code = "94022", dial_code = "+1", is_in_eu = FALSE,
      latitude = 37.3793, longitude = -122.12, accuracy_radius = 10
    ),
    timezone = list(
      time_zone = "America/Los_Angeles", abbr = "PST", offset = -28800,
      is_dst = FALSE, utc = "-08:00", current_time = "2026-12-21T18:31:06-08:00"
    ),
    flag = list(flag_Icon = "\U0001F1FA\U0001F1F8", flag_unicode = "U+1F1FA U+1F1F8"),
    currency = list(
      code = "USD", symbol = "$", name = "US Dollar", name_plural = "US dollars"
    ),
    connection = list(
      asn_number = 7922, asn_org = "Comcast Cable Communications, LLC",
      isp = "Comcast Cable", org = "Comcast Cable", domain = "comcast.net",
      connection_type = "Cable/DSL"
    )
  )
)

# An address with little data: region and city null, no currency.
fixture_sparse <- list(
  ip = "1.1.1.1", success = TRUE,
  geoLocation = list(
    country = NULL, region = NULL, city = NULL, is_in_eu = TRUE,
    latitude = NULL
  ),
  currency = NULL,
  connection = list(asn_number = 13335, asn_org = "Cloudflare, Inc.",
                    domain = NULL, connection_type = "Corporate")
)

fixture_bad_row <- list(
  ip = "999.1.1.1", success = FALSE, message = "Reserved range/Invalid IP address"
)
