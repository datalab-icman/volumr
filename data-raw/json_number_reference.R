# ============================ #
# Reference text of doubles    #
# ============================ #
#
# Builds tests/testthat/fixtures/json_number.tsv, the text that Python's repr()
# gives for a set of doubles, against which json_number() is tested. Run from
# the package root:
#
#   Rscript data-raw/json_number_reference.R
#
# R draws the doubles of the round-trip test, which the Python script reads by
# their bits and joins to its own powers of two and of ten, edge values, short
# decimals and random bit patterns.

root <- here::here()
set.seed(4)
seeded <- c(stats::runif(50, -1e3, 1e3), stats::rnorm(50) * 1e-3)
hex <- vapply(seeded, function(v) paste(writeBin(v, raw(), endian = "big"),
                                        collapse = ""), "")
tmp <- tempfile(fileext = ".txt")
writeLines(hex, tmp)
out <- file.path(root, "tests", "testthat", "fixtures", "json_number.tsv")
dir.create(dirname(out), showWarnings = FALSE)
st <- system2("python3", c(shQuote(file.path(root, "data-raw", "json_number_reference.py")),
                           shQuote(tmp), shQuote(out)))
if (st != 0L) stop("the Python script failed with status ", st, call. = FALSE)
