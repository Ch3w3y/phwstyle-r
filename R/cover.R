# The PHW cover for Word and HTML documents. The PDF cover is in
# phw-header.tex; all three show the gradient, the white logo, the title,
# subtitle, organisation, team, authors and date.

# Word ----------------------------------------------------------------------

# A post-processor that turns the title block pandoc writes at the top of a
# .docx into a cover page. A document without a title is left as it is.
add_docx_cover <- function(prev, team = NULL) {
  force(prev)
  force(team)
  function(metadata, input_file, output_file, clean, verbose) {
    if (is.function(prev)) output_file <- prev(metadata, input_file, output_file, clean, verbose)
    docx_add_cover(output_file, team)
    output_file
  }
}

# Pandoc writes the title block as the first paragraphs of the body, styled
# Title, Subtitle, Author and Date. The cover moves them into a first section
# of their own, restyled in white in the lower half of the page, with the
# gradient behind and the logo at the top left. That section has no
# header or footer, so the band and page numbers start on the next page.
docx_add_cover <- function(file, team = NULL) {
  dir <- tempfile()
  on.exit(unlink(dir, recursive = TRUE), add = TRUE)
  utils::unzip(file, exdir = dir)
  doc_file <- file.path(dir, "word", "document.xml")
  doc <- read_utf8(doc_file)

  body <- regexpr("<w:body>", doc, fixed = TRUE)
  if (body < 0) return(invisible(file))
  start <- body + attr(body, "match.length")
  styles <- c(Title = "PHWCoverTitle", Subtitle = "PHWCoverSubtitle",
              Author = "PHWCoverText", Date = "PHWCoverDate")
  block <- character()
  pos <- start
  repeat {
    rest <- substr(doc, pos, nchar(doc))
    # Pandoc 3.2 and later indent the XML, so allow white space between
    # paragraphs.
    para <- regmatches(rest, regexpr("(?s)^\\s*<w:p>.*?</w:p>", rest, perl = TRUE))
    if (!length(para)) break
    style <- sub('(?s).*?<w:pStyle w:val="([^"]+)".*', "\\1", para, perl = TRUE)
    if (!style %in% names(styles)) break
    block <- c(block, stats::setNames(trimws(para), style))
    pos <- pos + nchar(para)
  }
  if (!length(block) || names(block)[1] != "Title") return(invisible(file))

  # Restyle the title block and put the organisation and team after the
  # title and subtitle, as on the PDF cover.
  restyled <- vapply(seq_along(block), function(i) {
    sub(sprintf('<w:pStyle w:val="%s" ?/>', names(block)[i]),
        sprintf('<w:pStyle w:val="%s"/>', styles[[names(block)[i]]]), block[[i]], perl = TRUE)
  }, character(1))
  org <- c(docx_cover_para("PHWCoverOrg", phw_org),
           if (!is.null(team)) docx_cover_para("PHWCoverText", team))
  heads <- names(block) %in% c("Title", "Subtitle")
  paras <- c(restyled[heads], org, restyled[!heads])

  # The gradient and the logo are anchored to the page, in the title paragraph.
  rels_file <- file.path(dir, "word", "_rels", "document.xml.rels")
  rels <- read_utf8(rels_file)
  media <- file.path(dir, "word", "media")
  dir.create(media, showWarnings = FALSE)
  size <- docx_page_size(doc)
  file.copy(phw_graphic("cover"), file.path(media, "phw-cover.jpg"), overwrite = TRUE)
  rels <- docx_add_rel(rels, "rIdPhwCover", "media/phw-cover.jpg")
  pictures <- docx_anchor("rIdPhwCover", 0, 0, size[["w"]] * 635, size[["h"]] * 635,
                          id = 90001L, name = "PHW cover", descr = "", behind = TRUE)
  logo <- phw_logo("white", "png")
  if (!is.null(logo)) {
    file.copy(logo, file.path(media, "phw-cover-logo.png"), overwrite = TRUE)
    rels <- docx_add_rel(rels, "rIdPhwCoverLogo", "media/phw-cover-logo.png")
    px <- png_size(logo)
    h <- 792000 # 2.2 cm
    pictures <- c(pictures, docx_anchor("rIdPhwCoverLogo", 648000, 648000, round(h * px[1] / px[2]), h,
                                        id = 90002L, name = "PHW logo",
                                        descr = "Iechyd Cyhoeddus Cymru / Public Health Wales"))
  }
  paras[1] <- sub("</w:pPr>", paste0("</w:pPr>", paste(pictures, collapse = "")), paras[1], fixed = TRUE)

  # The last cover paragraph ends the cover's section. The text starts 14 cm
  # down, 1.8 cm in, as on the PDF cover. A top margin rather than bottom
  # alignment (w:vAlign), which LibreOffice ignores.
  sect <- sprintf(paste0('<w:sectPr><w:pgSz w:w="%d" w:h="%d"/>',
                         '<w:pgMar w:top="7938" w:right="2098" w:bottom="1134" w:left="1021" ',
                         'w:header="0" w:footer="0" w:gutter="0"/></w:sectPr>'),
                  size[["w"]], size[["h"]])
  last <- length(paras)
  paras[last] <- sub("</w:pPr>", paste0(sect, "</w:pPr>"), paras[last], fixed = TRUE)

  doc <- paste0(substr(doc, 1, start - 1), paste(paras, collapse = ""), substr(doc, pos, nchar(doc)))
  write_utf8(doc, doc_file)
  write_utf8(rels, rels_file)
  styles_file <- file.path(dir, "word", "styles.xml")
  write_utf8(sub("</w:styles>", paste0(docx_cover_styles(), "</w:styles>"), read_utf8(styles_file),
                 fixed = TRUE), styles_file)
  types_file <- file.path(dir, "[Content_Types].xml")
  types <- read_utf8(types_file)
  mime <- c(jpg = "image/jpeg", png = "image/png")
  if (is.null(logo)) mime <- mime["jpg"]
  for (ext in names(mime)) {
    if (!grepl(sprintf('Extension="%s"', ext), types, fixed = TRUE)) {
      types <- sub("<Default ", sprintf('<Default Extension="%s" ContentType="%s"/><Default ', ext, mime[[ext]]),
                   types, fixed = TRUE)
    }
  }
  write_utf8(types, types_file)
  zip_dir(dir, file)
  invisible(file)
}

docx_cover_para <- function(style, text) {
  sprintf('<w:p><w:pPr><w:pStyle w:val="%s"/></w:pPr><w:r><w:t xml:space="preserve">%s</w:t></w:r></w:p>',
          style, htmltools::htmlEscape(text))
}

# White versions of the title block styles. Sizes follow the PDF cover.
docx_cover_styles <- function() {
  style <- function(id, name, based, ppr, size) {
    sprintf(paste0('<w:style w:type="paragraph" w:customStyle="1" w:styleId="%s"><w:name w:val="%s"/>',
                   '<w:basedOn w:val="%s"/><w:qFormat/><w:pPr><w:keepNext/><w:keepLines/>%s</w:pPr>',
                   '<w:rPr><w:color w:val="FFFFFF"/><w:sz w:val="%d"/><w:szCs w:val="%d"/></w:rPr></w:style>'),
            id, name, based, ppr, size, size)
  }
  paste0(
    style("PHWCoverTitle", "PHW Cover Title", "Title", '<w:spacing w:before="0" w:after="120"/>', 60),
    style("PHWCoverSubtitle", "PHW Cover Subtitle", "Subtitle", '<w:spacing w:before="0" w:after="0"/>', 32),
    style("PHWCoverOrg", "PHW Cover Organisation", "Normal", '<w:spacing w:before="360" w:after="40"/>', 26),
    style("PHWCoverText", "PHW Cover Text", "Normal", '<w:spacing w:before="0" w:after="40"/>', 22),
    style("PHWCoverDate", "PHW Cover Date", "Normal", '<w:spacing w:before="120" w:after="0"/>', 22)
  )
}

# A picture anchored to the page at (x, y), in EMU.
docx_anchor <- function(rid, x, y, cx, cy, id, name, descr, behind = FALSE) {
  sprintf(paste0(
    '<w:r><w:drawing><wp:anchor distT="0" distB="0" distL="0" distR="0" simplePos="0" ',
    'relativeHeight="%d" behindDoc="%d" locked="1" layoutInCell="1" allowOverlap="1">',
    '<wp:simplePos x="0" y="0"/>',
    '<wp:positionH relativeFrom="page"><wp:posOffset>%.0f</wp:posOffset></wp:positionH>',
    '<wp:positionV relativeFrom="page"><wp:posOffset>%.0f</wp:posOffset></wp:positionV>',
    '<wp:extent cx="%.0f" cy="%.0f"/><wp:effectExtent l="0" t="0" r="0" b="0"/><wp:wrapNone/>',
    '<wp:docPr id="%d" name="%s" descr="%s"/><wp:cNvGraphicFramePr/>',
    '<a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">',
    '<a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">',
    '<pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">',
    '<pic:nvPicPr><pic:cNvPr id="%d" name="%s"/><pic:cNvPicPr/></pic:nvPicPr>',
    '<pic:blipFill><a:blip r:embed="%s"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>',
    '<pic:spPr bwMode="auto"><a:xfrm><a:off x="0" y="0"/><a:ext cx="%.0f" cy="%.0f"/></a:xfrm>',
    '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData></a:graphic>',
    '</wp:anchor></w:drawing></w:r>'),
    if (behind) 0L else 1L, as.integer(behind), x, y, cx, cy, id, name, descr, id, name, rid, cx, cy)
}

docx_add_rel <- function(rels, id, target) {
  rel <- sprintf(paste0('<Relationship Id="%s" Type="http://schemas.openxmlformats.org/officeDocument/',
                        '2006/relationships/image" Target="%s"/>'), id, target)
  sub("</Relationships>", paste0(rel, "</Relationships>"), rels, fixed = TRUE)
}

# The page size of the document's last section, in twentieths of a point.
# A4 if none is given.
docx_page_size <- function(doc) {
  m <- regmatches(doc, regexpr('<w:pgSz [^>]*/>', doc))
  get <- function(attr, default) {
    v <- if (length(m)) sub(sprintf('.*w:%s="([0-9]+)".*', attr), "\\1", m) else ""
    if (grepl("^[0-9]+$", v)) as.numeric(v) else default
  }
  c(w = get("w", 11906), h = get("h", 16838))
}

# Width and height of a PNG, from its header.
png_size <- function(path) {
  readBin(readBin(path, "raw", 24)[17:24], "integer", n = 2, size = 4, endian = "big")
}

read_utf8 <- function(path) {
  paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
}

write_utf8 <- function(text, path) {
  # Forced first: `text` may read the file that opening it empties.
  force(text)
  con <- file(path, open = "wb")
  on.exit(close(con), add = TRUE)
  writeBin(charToRaw(enc2utf8(text)), con)
}

# HTML ----------------------------------------------------------------------

# A full-screen panel in place of the header band. The script, which runs as
# the page loads, moves the title, subtitle, authors and date that pandoc
# wrote into the panel, so markdown and inline R in them keep their output,
# and moves the panel to the top of the page, out of the column the text is
# in. Without JavaScript the title stays where pandoc put it.
html_cover <- function(team = NULL) {
  uri <- logo_data_uri("white")
  logo <- if (is.null(uri)) "" else {
    sprintf(paste0('<a href="https://phw.nhs.wales/" class="phw-cover-logo">',
                   '<img src="%s" alt="Iechyd Cyhoeddus Cymru / Public Health Wales"></a>'), uri)
  }
  team <- if (is.null(team)) "" else sprintf('<p class="phw-cover-team">%s</p>', htmltools::htmlEscape(team))
  c(
    sprintf('<header class="phw-cover" style="background-image: url(%s);">',
            base64_uri(phw_graphic("cover_wide"), "image/jpeg")),
    logo,
    '<div class="phw-cover-text"><div class="phw-cover-title"></div>',
    sprintf('<p class="phw-cover-org">%s</p>%s<div class="phw-cover-meta"></div></div>', phw_org, team),
    "</header>"
  )
}

html_cover_script <- function() {
  c("<script>",
    "(function () {",
    "  var cover = document.querySelector('.phw-cover'), head = document.getElementById('header');",
    "  if (!cover || !head) return;",
    "  var title = cover.querySelector('.phw-cover-title'), meta = cover.querySelector('.phw-cover-meta');",
    "  head.querySelectorAll('.title, .subtitle').forEach(function (el) { title.appendChild(el); });",
    "  head.querySelectorAll('.author, .date').forEach(function (el) { meta.appendChild(el); });",
    "  if (!head.textContent.trim()) head.parentNode.removeChild(head);",
    "  // Above the floating contents and the text, across the whole window.",
    "  document.body.insertBefore(cover, document.body.firstChild);",
    "})();",
    "</script>")
}

has_title <- function(metadata) {
  title <- unlist(metadata$title)
  length(title) > 0 && any(nzchar(trimws(as.character(title))))
}
