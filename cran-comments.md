## Submission

This is version 0.1.2, an update of volumr 0.1.0, published on 2026-12-02; version 0.1.1 was not submitted. It fixes the test failures that the CRAN checks report on r-release-macos-arm64 and r-oldrel-macos-arm64 and in the noLD additional check, which are to be fixed before 2027-01-11, and it changes the information glyph of the console output.

<br>

## Fix

The manifest writer chose the fewest digits of a double by reading candidate texts back with `as.numeric()`. Where long double is no wider than double, R's reader can return a neighbouring double, so the digits depended on the platform and the test that read the text back with `as.numeric()` failed there. This version decides the digits in exact integer arithmetic in compiled code, with no floating-point reader. A first build that tested the candidates with the C library `strtod()` failed on win-builder, since the Windows `strtod()` read texts that round to the double below a power of two as the power of two itself, and 49 of 4,102 reference doubles came out different from Python's. The tests build their doubles from bit patterns, compare the text with Python's `repr()` of 4,102 doubles, and read the text back with jsonlite.

<br>

## Test environments

* Ubuntu 24.04, R 4.6.2: `R CMD check --as-cran`
* Ubuntu 24.04, R 4.6.2 built with `--disable-long-double`: `R CMD check --no-stop-on-test-error`, status OK. With this build the tests of version 0.1.0 reproduce the 8 failures of the noLD log, with the same values.
* macOS builder, r-release-macosx-arm64 (Apple M1, R 4.6.1 Patched): status OK, 0 errors, 0 warnings, 0 notes.
* win-builder, R-devel (2026-11-17 r90926 ucrt), Windows Server 2022 x64: 0 errors, 0 warnings, 1 note (days since last update).

<br>

## R CMD check results

0 errors | 0 warnings | 1 note

* Days since last update: 5. This update fixes the check failures above.
