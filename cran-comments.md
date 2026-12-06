## Resubmission

This is a resubmission. phwstyle is not yet on CRAN. Version 0.1.2 was
reviewed on 2026-11-09 and returned with two requests, both addressed here:

* Software, package and API names in the Description are now in single
  quotes, including 'Word', 'Quarto', 'Excel' and 'R Markdown'.
* phw_colours.Rd and phw_palettes.Rd now have a \value section.

The version is 0.4.1 rather than 0.1.3 because development continued on
GitHub after 0.1.2 was submitted. The changes since then are listed in
NEWS.md. The main ones:

* Functions that take columns accept unquoted column names (via
  'tidyselect', a new import). Column names as strings still work.
* Every function checks its inputs and stops with an informative message
  instead of drawing a wrong chart or failing inside another package.
* The minimum version of R is now 4.3.

The fixes from the pre-tests of 0.1.0 and 0.1.1 (temp-directory detritus
from the phw_datatable() example, misspelled words and file URIs) are
still in place.

## R CMD check results

0 errors | 0 warnings | 2 notes

* New submission.
* Installed size is 10.0Mb (doc 5.8Mb, fonts 2.1Mb). The package bundles
  the Ubuntu font family so that outputs render the same way offline, and
  the HTML vignette embeds those fonts so it shows in the house style
  without an internet connection.

## Test environments

* Local, R 4.3.3 (the minimum R version) on Ubuntu 24.04: R CMD check
  --as-cran with every suggested package installed. Tests: 2806 passed,
  0 failed. The examples with --run-donttest, the vignette and the PDF
  manual all pass.
* GitHub Actions: R CMD check --as-cran on ubuntu-latest (R-release), as
  run before each release.
* Local, R 4.3.3, 4.4.3, 4.5.3 and 4.6.0 on Linux with current packages, and
  R 4.3 to 4.5 with CRAN as it was on six dates from June 2024 to April
  2026: the test suite passes on each.

## Notes for CRAN

* The package bundles the Ubuntu font family (Ubuntu Font Licence 1.0) so
  that outputs render the same way offline. The licence and copyright holder
  are listed in inst/COPYRIGHTS and inst/fonts/UFL.txt.
* No organisation logos are bundled. phw_download_logos() downloads the
  Public Health Wales logo only when the user asks, and asks for
  confirmation in interactive sessions.
* phw_boundaries() downloads public boundary files from the ONS Open
  Geography Portal or DataMapWales, but only when the user calls it.
  Nothing is downloaded at install time. Downloads are cached in
  tools::R_user_dir("phwstyle", "cache"). If the service is unavailable,
  the function either uses the cached copy with a warning or stops with an
  informative error, as the CRAN policy asks. Examples that need the
  internet are wrapped in \donttest{} and interactive(), and the tests that
  need it use skip_on_cran() and skip_if_offline().
* The functions that write files (use_phw_quarto(), phw_save(),
  phw_write_xlsx(), phw_install_fonts(), phw_download_logos(),
  phw_boundaries()) write only where the user asks, or to the user cache
  directory. Examples and tests write only to tempdir().
* Tests that render documents with Quarto or XeLaTeX use skip_on_cran().
