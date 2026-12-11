# Document covers (PDF, Word, HTML)

All three R Markdown formats take `cover = TRUE` and `team = NULL` and show the same cover: gradient, white logo, title, subtitle, "Public Health Wales", team, authors, date. No title means no cover.

- **PDF:** `\maketitle` in `inst/rmarkdown/resources/phw-header.tex`.
- **Word:** `docx_add_cover()` in `R/cover.R` post-processes the .docx. Pandoc writes the title block as the first body paragraphs (`Title`, `Subtitle`, `Author`, `Date`). They are restyled to `PHWCover*` styles added to `styles.xml` at render time, so the reference .docx is untouched. The background and the logo are page-anchored pictures in the title paragraph. The cover ends with a paragraph `sectPr` that has no header or footer references.
  - Position the text with the cover section's top margin, not `w:vAlign="bottom"`: LibreOffice ignores `vAlign`.
  - Pandoc puts each word in its own run, so test for text with `docx_text()`, not with the raw XML.
- **HTML:** the `before_body` file is rewritten in the pre-processor, which is the first point where the metadata shows whether there is a title. An `after_body` script moves pandoc's rendered `#header` contents into the cover, so markdown and inline R in the title still render. It then moves the cover to the start of `<body>`, out of the `toc_float` column.
  - rmarkdown's floating contents is `position: fixed` with no `top`, so it stays at its position in the page flow, which is off-screen below a cover. `phw-html-document.css` makes it `sticky` above 768px.
  - Pandoc escapes `'` in attributes as `&#39;`, so the data URI in `url()` is unquoted.
- **R gotcha:** a helper that opens a file for writing (`file(path, "wb")`) empties it before a lazily evaluated argument that reads the same file is forced. `write_utf8()` calls `force(text)` first.
- **Tests that render PHW documents** must call `local_ggplot_state()`. Rendering sets the PHW ggplot theme for the session, and later tests then fail (test-plotly.R did).
