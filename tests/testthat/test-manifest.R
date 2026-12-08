# A double given by its 64 bits in big-endian hexadecimal. The tests build their
# doubles this way so that no decimal reader stands between the value meant and
# the value tested: as.numeric() can land one unit in the last place away where
# long double is no wider than double.
dbl <- function(h) vapply(h, function(s) readBin(as.raw(strtoi(
    substring(s, seq(1L, 15L, 2L), seq(2L, 16L, 2L)), 16L)), "double",
    endian = "big"), 0, USE.NAMES = FALSE)

test_that("numbers are written the way the manifest reader expects", {
    j <- volumr:::json_number
    expect_identical(j(-6), "-6.0")
    expect_identical(j(0), "0.0")
    expect_identical(j(-0), "-0.0")
    expect_identical(j(250), "250.0")
    expect_identical(j(12.5), "12.5")
    expect_identical(j(dbl("4042255560000000")), "36.29166793823242")
    expect_identical(j(dbl("3fd1501b82185338")), "0.27051437096206454")
    expect_identical(j(1e-5), "1e-05")
    expect_identical(j(1e-4), "0.0001")
    expect_identical(j(1e16), "1e+16")
    expect_identical(j(1e15), "1000000000000000.0")
    expect_identical(j(15L), "15")
})

test_that("a value JSON cannot hold is refused", {
    j <- volumr:::json_number
    for (x in list(NA_integer_, NA_real_, NaN, Inf, -Inf))
        expect_error(j(x), "JSON has no representation")
})

test_that("a double is written as the shortest text that reads back as itself", {
    # The reference text is Python's repr() of each double (made by
    # data-raw/json_number_reference.R): the doubles R draws in the next test,
    # every power of two and of ten, the edges of the fixed form, short decimals
    # and random bit patterns.
    ref <- utils::read.delim(test_path("fixtures", "json_number.tsv"),
                             colClasses = "character")
    got <- vapply(dbl(ref$bits), volumr:::json_number, "")
    expect_identical(got[got != ref$text], ref$text[got != ref$text])
})

test_that("the text reads back as the same double", {
    # jsonlite reads the numbers with the C library strtod(), a reader apart from
    # the integer arithmetic that chose the digits
    set.seed(4)
    x <- c(runif(50, -1e3, 1e3), rnorm(50) * 1e-3, 2^(-1074:1023))
    txt <- vapply(x, volumr:::json_number, "")
    back <- jsonlite::parse_json(paste0("[", paste(txt, collapse = ","), "]"),
                                 simplifyVector = TRUE)
    expect_identical(back, x)
})

test_that("the two layouts differ only in their spacing", {
    x <- list(a = 1L, b = c(1, 2), c = list(d = "s"))
    expect_identical(volumr:::to_json(x),
                     "{\"a\":1,\"b\":[1.0,2.0],\"c\":{\"d\":\"s\"}}")
    expect_identical(volumr:::to_json(x, indent = 1L),
                     "{\n \"a\": 1,\n \"b\": [\n  1.0,\n  2.0\n ],\n \"c\": {\n  \"d\": \"s\"\n }\n}")
})

test_that("a string with a quote or a backslash survives", {
    expect_identical(volumr:::json_string('a"b\\c'), "\"a\\\"b\\\\c\"")
})
