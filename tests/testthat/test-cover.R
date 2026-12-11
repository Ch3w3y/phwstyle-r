# The cover of phw_word_document() and phw_html_document().

cover_rmd <- function(dir, title = TRUE) {
  rmd <- file.path(dir, "report.Rmd")
  # Without a title, pagetitle names the HTML page without making a cover.
  head <- if (title) {
    c("title: 'Weekly report & summary'", "subtitle: Week 48",
      "author:", "  - A One", "  - B Two", "date: 2026-12-11")
  } else {
    "pagetitle: Report"
  }
  writeLines(c("---", head, "---", "", "# Summary", "", "Body text."), rmd)
  rmd
}

docx_part <- function(file, part) {
  dir <- withr::local_tempdir()
  utils::unzip(file, part, exdir = dir, junkpaths = TRUE)
  paste(readLines(file.path(dir, basename(part)), warn = FALSE, encoding = "UTF-8"), collapse = "")
}

fake_white_logo <- function(env = parent.frame()) {
  skip_if_not_installed("png")
  dir <- withr::local_tempdir(.local_envir = env)
  png::writePNG(array(1, c(50, 120, 4)), file.path(dir, "phw-logo-white.png"))
  withr::local_options(phwstyle.logo_dir = dir, .local_envir = env)
}

test_that("a Word document with a title starts with a cover page", {
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("xml2")
  skip_if_not(rmarkdown::pandoc_available(), "pandoc is not available")
  local_ggplot_state()
  withr::local_options(phwstyle.logo_dir = withr::local_tempdir())
  rmd <- cover_rmd(withr::local_tempdir())
  out <- rmarkdown::render(rmd, phw_word_document(team = "CDSC <team>"), quiet = TRUE)
  doc <- docx_part(out, "word/document.xml")

  # The title block opens the body, restyled for the cover, with the
  # organisation and team after the subtitle, then the report.
  # Pandoc 3.2 and later indent the XML.
  expect_match(doc, '<w:body>\\s*<w:p>\\s*<w:pPr>\\s*<w:pStyle w:val="PHWCoverTitle"/>', perl = TRUE)
  # Pandoc puts each word in a run of its own, so look in the text.
  words <- docx_text(out)
  text <- c("Weekly report &amp; summary", "Week 48", "Public Health Wales", "CDSC &lt;team&gt;",
            "A One", "B Two", "2026-12-11", "Summary")
  at <- vapply(text, function(x) regexpr(x, words, fixed = TRUE)[[1]], numeric(1))
  expect_true(all(at > 0))
  expect_identical(order(at), seq_along(at))
  expect_no_match(doc, 'w:pStyle w:val="Title"', fixed = TRUE)

  # The cover is a section of its own with no header or footer; the report's
  # section keeps the band and page numbers.
  sect <- regmatches(doc, gregexpr("<w:sectPr>.*?</w:sectPr>", doc, perl = TRUE))[[1]]
  expect_length(sect, 2)
  expect_no_match(sect[1], "headerReference|footerReference")
  expect_match(sect[2], "headerReference")
  expect_match(doc, 'r:embed="rIdPhwCover"', fixed = TRUE)
  # No logo is installed here, so the cover has none.
  expect_no_match(doc, "rIdPhwCoverLogo", fixed = TRUE)

  # Every changed part is well formed, and the picture is in the file.
  for (part in c("word/document.xml", "word/styles.xml", "word/_rels/document.xml.rels", "[Content_Types].xml")) {
    expect_no_error(xml2::read_xml(docx_part(out, part)))
  }
  expect_match(docx_part(out, "word/styles.xml"), 'w:styleId="PHWCoverTitle"', fixed = TRUE)
  expect_match(docx_part(out, "[Content_Types].xml"), 'Extension="jpg"', fixed = TRUE)
  expect_true("word/media/phw-cover.jpg" %in% utils::unzip(out, list = TRUE)$Name)
})

test_that("the Word cover shows the white logo when there is one", {
  skip_if_not_installed("rmarkdown")
  skip_if_not(rmarkdown::pandoc_available(), "pandoc is not available")
  local_ggplot_state()
  fake_white_logo()
  out <- rmarkdown::render(cover_rmd(withr::local_tempdir()), phw_word_document(), quiet = TRUE)
  doc <- docx_part(out, "word/document.xml")
  expect_match(doc, 'r:embed="rIdPhwCoverLogo"', fixed = TRUE)
  expect_match(doc, 'descr="Iechyd Cyhoeddus Cymru / Public Health Wales"', fixed = TRUE)
  expect_true("word/media/phw-cover-logo.png" %in% utils::unzip(out, list = TRUE)$Name)
})

test_that("a Word document without a title, or with cover = FALSE, has no cover", {
  skip_if_not_installed("rmarkdown")
  skip_if_not(rmarkdown::pandoc_available(), "pandoc is not available")
  local_ggplot_state()
  dir <- withr::local_tempdir()
  untitled <- rmarkdown::render(cover_rmd(dir, title = FALSE), phw_word_document(), quiet = TRUE)
  expect_no_match(docx_part(untitled, "word/document.xml"), "PHWCover", fixed = TRUE)
  expect_false("word/media/phw-cover.jpg" %in% utils::unzip(untitled, list = TRUE)$Name)

  plain <- rmarkdown::render(cover_rmd(dir), phw_word_document(cover = FALSE),
                             output_file = "plain.docx", quiet = TRUE)
  doc <- docx_part(plain, "word/document.xml")
  expect_match(doc, 'w:pStyle w:val="Title"', fixed = TRUE)
  expect_no_match(doc, "PHWCover", fixed = TRUE)
})

test_that("an HTML document with a title opens with a cover in place of the band", {
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("bslib")
  skip_if_not(rmarkdown::pandoc_available(), "pandoc is not available")
  local_ggplot_state()
  dir <- withr::local_tempdir()
  read <- function(f) paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")

  html <- read(rmarkdown::render(cover_rmd(dir), phw_html_document(team = "CDSC <team>"), quiet = TRUE))
  expect_match(html, '<header class="phw-cover" style="background-image: url(data:image/jpeg;base64,',
               fixed = TRUE)
  expect_match(html, '<p class="phw-cover-team">CDSC &lt;team&gt;</p>', fixed = TRUE)
  expect_match(html, "document.body.insertBefore(cover", fixed = TRUE)
  expect_no_match(html, '<div class="phw-band">', fixed = TRUE)

  untitled <- read(rmarkdown::render(cover_rmd(dir, title = FALSE), phw_html_document(),
                                     output_file = "untitled.html", quiet = TRUE))
  expect_match(untitled, '<div class="phw-band">', fixed = TRUE)
  expect_no_match(untitled, '<header class="phw-cover"', fixed = TRUE)

  plain <- read(rmarkdown::render(cover_rmd(dir), phw_html_document(cover = FALSE),
                                  output_file = "plain.html", quiet = TRUE))
  expect_match(plain, '<div class="phw-band">', fixed = TRUE)
  expect_no_match(plain, "phw-cover-title", fixed = TRUE)
})

test_that("in a browser, the HTML cover holds the title block above the contents", {
  skip_on_cran()
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("bslib")
  skip_if_not(rmarkdown::pandoc_available(), "pandoc is not available")
  local_ggplot_state()
  chrome <- Sys.which(c("google-chrome", "google-chrome-stable", "chromium", "chromium-browser"))
  chrome <- chrome[nzchar(chrome)]
  skip_if(!length(chrome), "Chrome is not installed")
  dir <- withr::local_tempdir()
  out <- rmarkdown::render(cover_rmd(dir), phw_html_document(), quiet = TRUE)
  # As in test-formats.R: TMPDIR keeps Chrome's temporary folders in dir.
  chrome_tmp <- file.path(dir, "chrome-tmp")
  dir.create(chrome_tmp)
  dom <- withr::with_envvar(c(TMPDIR = chrome_tmp), suppressWarnings(
    system2(chrome[[1]], c("--headless", "--disable-gpu", "--no-sandbox", "--window-size=1280,720",
                           "--virtual-time-budget=5000", "--dump-dom",
                           paste0("file://", normalizePath(out, "/"))),
            stdout = TRUE, stderr = FALSE)))
  dom <- paste(dom, collapse = " ")
  skip_if(!grepl("phw-cover", dom, fixed = TRUE), "Chrome did not load the page")
  cover <- regmatches(dom, regexpr('<header class="phw-cover".*?</header>', dom, perl = TRUE))
  expect_length(cover, 1)
  for (x in c('class="title', "Weekly report &amp; summary", "Week 48", "A One", "B Two", "2026-12-11")) {
    expect_match(cover, x, fixed = TRUE)
  }
  # The cover is the first thing in the page, and pandoc's title block is gone.
  # MathJax 2, when it loads, puts a hidden message div at the top of the body.
  dom <- gsub('<div id="MathJax_Message"[^>]*>.*?</div>', "", dom, perl = TRUE)
  expect_match(dom, '<body[^>]*>\\s*<header class="phw-cover"', perl = TRUE)
  expect_no_match(dom, 'id="header"', fixed = TRUE)
})
