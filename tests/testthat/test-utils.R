test_that("the console glyphs are the ones of the lab mapping", {
    # The information glyph is U+00A1, as in lucifer and the rest of the suite
    # (decided 2026-12-07; U+2139 from 2026-11-10 to 2026-12-07).
    expect_identical(unname(get_colored_symbol("info", color = FALSE)), "\u00A1")
    expect_identical(unname(get_colored_symbol("success", color = FALSE)), "\u2714")
})

test_that("a missing suggested package stops with the reason and installs nothing", {
    expect_error(require_package("volumrNoSuchPackage"),
                 "install.packages\\(\"volumrNoSuchPackage\"\\)")
    expect_true(require_package("tools"))
    expect_false("package:tools" %in% search())
})
