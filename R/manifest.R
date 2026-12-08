# ============================ #
# The manifest                 #
# ============================ #

# The manifest travels inside the page, so its bytes are part of the artefact
# and three things about them are load bearing. A whole-valued double keeps its
# trailing ".0" and an integer does not have one, so the R type of every field
# matters. A double is written with the fewest digits that read back as the same
# number when rounded to the nearest double, a test made in exact integer
# arithmetic (src/json_number.cpp), so the text is the same on every platform.
# The indented form puts one space per level and a space after the colon, and
# the compact form has no spaces at all. jsonlite writes valid JSON and not this
# JSON, which is why the writer is here.

#' @noRd
json_number <- function(x) {
    if (is.integer(x) && !is.na(x)) return(as.character(x))
    if (!is.finite(x)) stop("JSON has no representation for ", x, call. = FALSE)
    if (x == 0) return(if (1 / x < 0) "-0.0" else "0.0")
    # s is the shortest %e text, such as "-9.5367431640625e-07"; the digits of
    # its mantissa and its exponent give either form without rounding again
    s <- shortest_e_text(x)
    sign <- if (x < 0) "-" else ""
    e <- as.integer(sub(".*e", "", s))
    m <- sub("e.*", "", sub("^-", "", s))
    if (grepl(".", m, fixed = TRUE)) m <- sub("\\.$", "", sub("0+$", "", m))
    if (e > -5L && e < 16L) {
        dg <- sub(".", "", m, fixed = TRUE)
        if (e >= 0L) {
            dg <- paste0(dg, strrep("0", max(0L, e + 1L - nchar(dg))))
            int <- substr(dg, 1L, e + 1L)
            frac <- substring(dg, e + 2L)
        } else {
            int <- "0"
            frac <- paste0(strrep("0", -e - 1L), dg)
        }
        frac <- sub("0+$", "", frac)
        paste0(sign, int, ".", if (nzchar(frac)) frac else "0")
    } else {
        sprintf("%s%se%s%02d", sign, m, if (e < 0L) "-" else "+", abs(e))
    }
}

#' @noRd
json_string <- function(x) {
    x <- gsub("\\", "\\\\", x, fixed = TRUE)
    x <- gsub("\"", "\\\"", x, fixed = TRUE)
    x <- gsub("\n", "\\n", x, fixed = TRUE)
    x <- gsub("\t", "\\t", x, fixed = TRUE)
    x <- gsub("\r", "\\r", x, fixed = TRUE)
    paste0("\"", x, "\"")
}

# `indent` of NULL gives the compact form. A named list is an object; a list
# without names, or an atomic vector of length other than one, is an array.
#' @noRd
to_json <- function(x, indent = NULL, level = 0L) {
    nl <- function(k) if (is.null(indent)) "" else
        paste0("\n", strrep(" ", indent * (level + k)))
    colon <- if (is.null(indent)) ":" else ": "
    if (is.list(x)) {
        if (length(x) == 0L) return(if (!is.null(names(x))) "{}" else "[]")
        parts <- vapply(x, to_json, "", indent = indent, level = level + 1L)
        if (!is.null(names(x))) {
            body <- paste0(json_string(names(x)), colon, parts, collapse = paste0(",", nl(1)))
            paste0("{", nl(1), body, nl(0), "}")
        } else {
            paste0("[", nl(1), paste(parts, collapse = paste0(",", nl(1))), nl(0), "]")
        }
    } else if (is.character(x)) {
        if (length(x) == 1L && !inherits(x, "AsIs")) json_string(x)
        else paste0("[", nl(1), paste(vapply(x, json_string, ""),
                                      collapse = paste0(",", nl(1))), nl(0), "]")
    } else if (is.logical(x) && length(x) == 1L) {
        if (x) "true" else "false"
    } else {
        if (length(x) == 1L && !inherits(x, "AsIs")) json_number(x)
        else paste0("[", nl(1), paste(vapply(x, json_number, ""),
                                      collapse = paste0(",", nl(1))), nl(0), "]")
    }
}
