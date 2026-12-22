test_that("ipwho_parse flattens a single response with the right types", {
  df <- ipwho_parse(fixture_ok)
  expect_s3_class(df, "data.frame")
  expect_identical(nrow(df), 1L)
  expect_identical(names(df), ipwho:::ipwho_columns)
  expect_identical(df$ip, "76.102.11.203")
  expect_true(df$success)
  expect_identical(df$postal_code, "94022")
  expect_identical(df$flag_unicode, "U+1F1FA U+1F1F8")
  expect_identical(df$latitude, 37.3793)
  expect_identical(df$asn_number, 7922)
  expect_identical(df$connection_type, "Cable/DSL")
  expect_identical(df$is_in_eu, FALSE)
  expect_identical(df$utc_offset_seconds, -28800)
})

test_that("ipwho_parse reads a JSON string", {
  json <- jsonlite::toJSON(fixture_ok, auto_unbox = TRUE)
  df <- ipwho_parse(as.character(json))
  expect_identical(df$city, "Los Altos")
})

test_that("null values become typed NA", {
  df <- ipwho_parse(list(success = TRUE, data = fixture_sparse))
  expect_true(is.na(df$region))
  expect_true(is.na(df$city))
  expect_true(is.na(df$currency_code))
  expect_true(is.na(df$domain))
  expect_type(df$latitude, "double")
  expect_type(df$region, "character")
  expect_type(df$is_dst, "logical")
  expect_identical(df$asn_number, 13335)
})

test_that("bulk rows, including rejected addresses, give one row each", {
  resp <- list(success = TRUE, data = list(responseArray = list(
    c(fixture_ok$data, list(success = TRUE)),
    fixture_bad_row
  )))
  df <- ipwho_parse(resp)
  expect_identical(nrow(df), 2L)
  expect_identical(df$success, c(TRUE, FALSE))
  expect_identical(df$message[2], "Reserved range/Invalid IP address")
  expect_true(is.na(df$country[2]))
  expect_identical(df$country[1], "United States")
})

test_that("ipwho_parse rejects other input", {
  expect_error(ipwho_parse(42), "JSON string")
})

test_that("ipwho_lookup sends the key in a header, not the URL", {
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(body = fixture_ok)
  })
  df <- ipwho_lookup("76.102.11.203", api_key = "test-key-123")
  expect_identical(df$country_code, "US")
  expect_identical(seen$url, "https://api.ipwho.org/ip/76.102.11.203")
  expect_false(grepl("test-key-123", seen$url, fixed = TRUE))
  expect_true("X-API-Key" %in% names(seen$headers))
})

test_that("IPv6 addresses are encoded in the path", {
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(body = fixture_ok)
  })
  ipwho_lookup("2001:db8::1", api_key = "k")
  expect_match(seen$url, "/ip/2001%3Adb8%3A%3A1$")
})

test_that("ipwho_me calls /me", {
  seen <- NULL
  httr2::local_mocked_responses(function(req) {
    seen <<- req
    httr2::response_json(body = fixture_ok)
  })
  ipwho_me(api_key = "k")
  expect_identical(seen$url, "https://api.ipwho.org/me")
})

test_that("ipwho_bulk joins addresses with commas and splits into chunks", {
  urls <- character()
  httr2::local_mocked_responses(function(req) {
    urls <<- c(urls, req$url)
    ips <- strsplit(sub(".*/bulk/", "", req$url), ",")[[1]]
    rows <- lapply(ips, function(i) list(ip = i, success = FALSE, message = "x"))
    httr2::response_json(body = list(success = TRUE, data = list(responseArray = rows)))
  })
  df <- ipwho_bulk(c("1.1.1.1", "2.2.2.2", "3.3.3.3"), api_key = "k", chunk_size = 2)
  expect_identical(urls, c(
    "https://api.ipwho.org/bulk/1.1.1.1,2.2.2.2",
    "https://api.ipwho.org/bulk/3.3.3.3"
  ))
  expect_identical(df$ip, c("1.1.1.1", "2.2.2.2", "3.3.3.3"))
})

test_that("HTTP errors raise ipwho_error without the key", {
  httr2::local_mocked_responses(function(req) {
    httr2::response_json(
      status_code = 404L,
      body = list(success = FALSE, message = "Reserved range/Invalid IP address")
    )
  })
  err <- expect_error(
    ipwho_lookup("notanip", api_key = "secret-key-xyz"),
    class = "ipwho_error"
  )
  expect_match(conditionMessage(err), "HTTP 404")
  expect_match(conditionMessage(err), "Invalid IP")
  expect_false(grepl("secret-key-xyz", conditionMessage(err), fixed = TRUE))
})

test_that("rate limit and key errors carry a hint", {
  httr2::local_mocked_responses(function(req) {
    httr2::response_json(status_code = 429L, body = list(success = FALSE, message = "Too many"))
  })
  expect_error(ipwho_me(api_key = "k"), "Rate limit")
  httr2::local_mocked_responses(function(req) {
    httr2::response_json(status_code = 401L, body = list(success = FALSE, message = "bad"))
  })
  expect_error(ipwho_me(api_key = "k"), "Check your API key")
})

test_that("an error body with an `error` field is reported", {
  httr2::local_mocked_responses(function(req) {
    httr2::response_json(status_code = 401L, body = list(error = "invalid_api_key"))
  })
  expect_error(ipwho_me(api_key = "k"), "invalid_api_key", class = "ipwho_error")
})

test_that("a non-JSON error body still gives a clean error", {
  httr2::local_mocked_responses(function(req) {
    httr2::response(status_code = 502L, body = charToRaw("<html>bad gateway</html>"))
  })
  expect_error(ipwho_me(api_key = "k"), "HTTP 502", class = "ipwho_error")
})

test_that("argument checks fail early", {
  withr_env <- Sys.getenv("IPWHO_API_KEY", unset = NA)
  Sys.unsetenv("IPWHO_API_KEY")
  on.exit(if (!is.na(withr_env)) Sys.setenv(IPWHO_API_KEY = withr_env))
  expect_error(ipwho_lookup("1.1.1.1"), "No API key")
  expect_error(ipwho_lookup(c("1.1.1.1", "2.2.2.2"), api_key = "k"), "single")
  expect_error(ipwho_lookup(NA_character_, api_key = "k"), "single")
  expect_error(ipwho_bulk(character(), api_key = "k"), "character vector")
  expect_error(ipwho_bulk(c("1.1.1.1", NA), api_key = "k"), "missing")
  expect_error(ipwho_lookup("1.1.1.1", api_key = "k", base_url = "http://x"), "https")
  expect_error(ipwho_lookup("1.1.1.1", api_key = "k", timeout = -1), "timeout")
  expect_error(ipwho_bulk("1.1.1.1", api_key = "k", chunk_size = 0), "chunk_size")
})

test_that("ipwho_key reads the environment", {
  old <- Sys.getenv("IPWHO_API_KEY", unset = NA)
  on.exit(if (is.na(old)) Sys.unsetenv("IPWHO_API_KEY") else Sys.setenv(IPWHO_API_KEY = old))
  Sys.setenv(IPWHO_API_KEY = "from-env")
  expect_identical(ipwho_key(), "from-env")
})

test_that("live lookup works when a key is set", {
  skip_on_cran()
  key <- Sys.getenv("IPWHO_API_KEY", unset = "")
  skip_if(!nzchar(key), "IPWHO_API_KEY not set")
  df <- ipwho_lookup("76.102.11.203")
  expect_true(df$success)
  expect_identical(df$country_code, "US")
})
