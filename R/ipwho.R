# Internal constants ---------------------------------------------------------

# Columns returned by every lookup function, in order. The wire keys keep
# their mixed case (`postal_Code`, `flag_Icon`); the data frame uses snake_case.
ipwho_columns <- c(
  "ip", "success", "message",
  "continent", "continent_code", "country", "country_code", "capital",
  "region", "region_code", "city", "postal_code", "dial_code", "is_in_eu",
  "latitude", "longitude", "accuracy_radius",
  "time_zone", "tz_abbr", "utc_offset_seconds", "is_dst", "utc_offset",
  "current_time",
  "flag_icon", "flag_unicode",
  "currency_code", "currency_symbol", "currency_name", "currency_name_plural",
  "asn_number", "asn_org", "isp", "org", "domain", "connection_type"
)

# Helpers ---------------------------------------------------------------------

# Pull `path` out of a nested list. JSON null, a missing key and an empty value
# all become a typed NA, so every column has a fixed type.
pick <- function(x, path, type) {
  for (p in path) {
    if (!is.list(x) || is.null(x[[p]])) {
      x <- NULL
      break
    }
    x <- x[[p]]
  }
  if (is.null(x) || length(x) != 1L || is.na(x)) {
    return(switch(type,
      character = NA_character_,
      numeric = NA_real_,
      logical = NA
    ))
  }
  switch(type,
    character = as.character(x),
    numeric = as.numeric(x),
    logical = as.logical(x)
  )
}

ipwho_row <- function(x) {
  # `x` is one parsed lookup response: list(success, data = list(...)) or, for
  # a bulk row, the same fields with `success` and `ip` at the top level.
  d <- if (is.list(x$data)) x$data else x
  ok <- isTRUE(x$success)
  data.frame(
    ip = pick(d, "ip", "character"),
    success = ok,
    message = pick(x, "message", "character"),
    continent = pick(d, c("geoLocation", "continent"), "character"),
    continent_code = pick(d, c("geoLocation", "continentCode"), "character"),
    country = pick(d, c("geoLocation", "country"), "character"),
    country_code = pick(d, c("geoLocation", "countryCode"), "character"),
    capital = pick(d, c("geoLocation", "capital"), "character"),
    region = pick(d, c("geoLocation", "region"), "character"),
    region_code = pick(d, c("geoLocation", "regionCode"), "character"),
    city = pick(d, c("geoLocation", "city"), "character"),
    postal_code = pick(d, c("geoLocation", "postal_Code"), "character"),
    dial_code = pick(d, c("geoLocation", "dial_code"), "character"),
    is_in_eu = pick(d, c("geoLocation", "is_in_eu"), "logical"),
    latitude = pick(d, c("geoLocation", "latitude"), "numeric"),
    longitude = pick(d, c("geoLocation", "longitude"), "numeric"),
    accuracy_radius = pick(d, c("geoLocation", "accuracy_radius"), "numeric"),
    time_zone = pick(d, c("timezone", "time_zone"), "character"),
    tz_abbr = pick(d, c("timezone", "abbr"), "character"),
    utc_offset_seconds = pick(d, c("timezone", "offset"), "numeric"),
    is_dst = pick(d, c("timezone", "is_dst"), "logical"),
    utc_offset = pick(d, c("timezone", "utc"), "character"),
    current_time = pick(d, c("timezone", "current_time"), "character"),
    flag_icon = pick(d, c("flag", "flag_Icon"), "character"),
    flag_unicode = pick(d, c("flag", "flag_unicode"), "character"),
    currency_code = pick(d, c("currency", "code"), "character"),
    currency_symbol = pick(d, c("currency", "symbol"), "character"),
    currency_name = pick(d, c("currency", "name"), "character"),
    currency_name_plural = pick(d, c("currency", "name_plural"), "character"),
    asn_number = pick(d, c("connection", "asn_number"), "numeric"),
    asn_org = pick(d, c("connection", "asn_org"), "character"),
    isp = pick(d, c("connection", "isp"), "character"),
    org = pick(d, c("connection", "org"), "character"),
    domain = pick(d, c("connection", "domain"), "character"),
    connection_type = pick(d, c("connection", "connection_type"), "character"),
    stringsAsFactors = FALSE
  )
}

bind_rows_base <- function(rows) {
  if (length(rows) == 0L) {
    return(ipwho_row(list())[0L, , drop = FALSE])
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

check_key <- function(api_key) {
  if (!is.character(api_key) || length(api_key) != 1L || is.na(api_key) ||
    !nzchar(trimws(api_key))) {
    stop(
      "No API key. Pass `api_key` or set the IPWHO_API_KEY environment ",
      "variable. A free key is available at https://www.ipwho.org/free-plan",
      call. = FALSE
    )
  }
  trimws(api_key)
}

check_base_url <- function(base_url) {
  if (!is.character(base_url) || length(base_url) != 1L || is.na(base_url) ||
    !grepl("^https://", base_url)) {
    stop("`base_url` must be a single https:// URL.", call. = FALSE)
  }
  sub("/+$", "", base_url)
}

check_timeout <- function(timeout) {
  if (!is.numeric(timeout) || length(timeout) != 1L || is.na(timeout) ||
    timeout <= 0) {
    stop("`timeout` must be a single positive number of seconds.",
      call. = FALSE
    )
  }
  timeout
}

# Send one GET request. The key travels in the X-API-Key header, never in the
# URL, so it cannot end up in a logged URL or in one of our error messages.
ipwho_request <- function(path, api_key, base_url, timeout) {
  req <- httr2::request(paste0(base_url, path))
  req <- httr2::req_headers(
    req,
    `X-API-Key` = api_key, Accept = "application/json",
    .redact = "X-API-Key"
  )
  # Never follow a redirect: libcurl would resend the key header to the new host.
  req <- httr2::req_options(req, followlocation = FALSE)
  req <- httr2::req_user_agent(
    req,
    paste0("ipwho-r/", as.character(utils::packageVersion("ipwho")))
  )
  req <- httr2::req_timeout(req, timeout)
  req <- httr2::req_error(req, is_error = function(resp) FALSE)
  resp <- httr2::req_perform(req)

  status <- httr2::resp_status(resp)
  body <- tryCatch(
    httr2::resp_body_json(resp, simplifyVector = FALSE),
    error = function(e) NULL
  )
  if (status >= 300L || !is.list(body)) {
    # Errors carry `message` (e.g. invalid IP) or `error` (e.g. invalid key).
    msg <- if (status < 300L) {
      "the response was not valid JSON"
    } else {
      "no error message in the response"
    }
    if (is.list(body)) {
      txt <- c(body$message, body$error)
      txt <- txt[vapply(txt, is.character, logical(1L))]
      if (length(txt) > 0L) msg <- txt[[1L]]
    }
    hint <- switch(as.character(status),
      "401" = " Check your API key.",
      "403" = " Check your API key and plan.",
      "429" = " Rate limit reached; wait and retry.",
      ""
    )
    stop(
      structure(
        class = c("ipwho_error", "error", "condition"),
        list(
          message = sprintf("IPWho request failed (HTTP %d): %s.%s", status, msg, hint),
          call = NULL,
          status = status
        )
      )
    )
  }
  body
}

# Exported ---------------------------------------------------------------------

ipwho_key <- function() {
  Sys.getenv("IPWHO_API_KEY", unset = "")
}

ipwho_parse <- function(x) {
  if (is.character(x) && length(x) == 1L) {
    x <- jsonlite::parse_json(x, simplifyVector = FALSE)
  }
  if (!is.list(x)) {
    stop("`x` must be a JSON string or a list parsed from JSON.", call. = FALSE)
  }
  items <- if (is.list(x$data) && !is.null(x$data$responseArray)) {
    x$data$responseArray
  } else if (is.null(names(x))) {
    x
  } else {
    list(x)
  }
  bind_rows_base(lapply(items, ipwho_row))
}

ipwho_lookup <- function(ip, api_key = ipwho_key(), base_url = "https://api.ipwho.org",
                         timeout = 30) {
  if (!is.character(ip) || length(ip) != 1L || is.na(ip) || !nzchar(trimws(ip))) {
    stop("`ip` must be a single IPv4 or IPv6 address as a string. ",
      "Use ipwho_bulk() for several addresses.",
      call. = FALSE
    )
  }
  key <- check_key(api_key)
  url <- check_base_url(base_url)
  timeout <- check_timeout(timeout)
  path <- paste0("/ip/", utils::URLencode(trimws(ip), reserved = TRUE, repeated = TRUE))
  ipwho_parse(ipwho_request(path, key, url, timeout))
}

ipwho_me <- function(api_key = ipwho_key(), base_url = "https://api.ipwho.org",
                     timeout = 30) {
  key <- check_key(api_key)
  url <- check_base_url(base_url)
  timeout <- check_timeout(timeout)
  ipwho_parse(ipwho_request("/me", key, url, timeout))
}

ipwho_bulk <- function(ips, api_key = ipwho_key(), base_url = "https://api.ipwho.org",
                       chunk_size = 50L, timeout = 30) {
  if (!is.character(ips) || length(ips) < 1L || anyNA(ips) ||
    any(!nzchar(trimws(ips)))) {
    stop("`ips` must be a character vector of IPv4 or IPv6 addresses, ",
      "with no missing or empty values.",
      call. = FALSE
    )
  }
  if (!is.numeric(chunk_size) || length(chunk_size) != 1L ||
    !is.finite(chunk_size) || chunk_size < 1) {
    stop("`chunk_size` must be a single whole number of at least 1.",
      call. = FALSE
    )
  }
  key <- check_key(api_key)
  url <- check_base_url(base_url)
  timeout <- check_timeout(timeout)
  ips <- trimws(ips)
  chunks <- split(ips, ceiling(seq_along(ips) / floor(chunk_size)))
  rows <- lapply(chunks, function(chunk) {
    path <- paste0(
      "/bulk/",
      paste(utils::URLencode(chunk, reserved = TRUE, repeated = TRUE), collapse = ",")
    )
    out <- ipwho_parse(ipwho_request(path, key, url, timeout))
    if (nrow(out) != length(chunk)) {
      warning(
        "The API returned ", nrow(out), " rows for ", length(chunk),
        " addresses; rows may not line up with `ips`.",
        call. = FALSE
      )
    }
    out
  })
  bind_rows_base(rows)
}
