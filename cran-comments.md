## Submission

This is the first submission of volumr.

## Test environments

* Ubuntu 24.04, R 4.6.2: `R CMD check --as-cran`

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release.

## Notes for the reviewer

The package writes files only where the caller says or under `tempdir()`. The
case-study dataset `med_mhw` (1.6 MB) keeps every third point of the native
grid of the study; the payload in `inst/extdata/med_payload` (1.5 MB) holds the
same field at the native grid, already encoded as the 8-bit images the browser
reads.
