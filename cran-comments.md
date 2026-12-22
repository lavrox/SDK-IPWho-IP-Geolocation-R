## Submission

This is a new submission of ipwho 0.1.0, a client for the 'IPWho.org' IP
geolocation web API.

## Test environments

* Local: R 4.6.2 on Ubuntu 26.04 (R from conda-forge), `R CMD check --as-cran
  --no-manual` (no LaTeX installed locally, so the PDF manual was not built).
* TODO before submission: win-builder (release and devel) and the GitHub Actions
  R-CMD-check run on release and oldrel-1.

## R CMD check results

0 errors | 0 warnings | 1 note (22 Dec 2026, local run above).

The note is "checking CRAN incoming feasibility": New submission. It also showed
the placeholder maintainer and a 404 for the GitHub URL in DESCRIPTION, because
the repository did not exist yet. TODO: re-run once the repository exists and
the maintainer details are filled in, and paste the final result here.

## Notes for the CRAN reviewers

* The package talks to a web API that needs an API key. Every example that
  calls the API is wrapped in `\donttest{}` and guarded by
  `nzchar(ipwho_key())`, so no example makes a network request during the
  check when no key is set. The tests mock all HTTP traffic with `httr2::local_mocked_responses()`;
  the one live test is skipped on CRAN and when no key is set. The vignette
  runs offline: its lookup chunks use `eval = FALSE` and the rest parses saved
  JSON.
* The API key is sent in a request header and never in the URL or in error
  messages.
* The package does not write to the user's home directory or the working
  directory, and does not change options or the search path.
* Single quotes around 'IPWho.org' in the Title and Description are the name
  of the web service.
* The URLs in DESCRIPTION (www.ipwho.org, www.ipwho.org/docs,
  www.ipwho.org/free-plan) are live.
