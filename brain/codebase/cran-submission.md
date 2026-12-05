# CRAN submission

- phwstyle is **not yet on CRAN**. 0.1.0 and 0.1.1 failed pre-tests; 0.1.2 was reviewed on 2026-11-09 and returned. Until one is accepted, `cran-comments.md` opens with "## Resubmission" (list what the last review asked for and how each was fixed), not "This is an update from x to y".
- Resubmit the current release from main, not a patch of the rejected version. CRAN only needs the version to be higher than the last submission, so jumping from 0.1.2 to 0.4.0 is fine; say why in `cran-comments.md`.
- Reviewer rules to keep:
  - Every software, package and API name in Title and Description goes in single quotes, case-sensitive ('Word', 'Quarto', 'Excel', 'R Markdown', 'PowerPoint'). Plain formats (HTML, PDF) and R itself stay unquoted.
  - Every exported Rd needs `\value`, data objects included: give `@returns` alongside `@format`.
