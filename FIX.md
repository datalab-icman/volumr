# Defects to fix

Defects found by a cross-package consistency scan of the RElab packages on 2026-11-12 and not yet repaired, each with its evidence and a minimal example; an entry moves to `PRIVATE/FIXED.md` once it is repaired.

<br>

## S3 classes `vol_encoding`, `vol_field` and `vol_payload` shared with nonautonomeR

Status: resolved on 2026-11-12 by nonautonomeR 0.30.1, with no change in this package; see `nonautonomeR/PRIVATE/FIXED.md`.

Affected files: `R/encode.R`, `R/field.R` and `R/payload.R`. On the nonautonomeR side: `nonautonomeR/R/volume-core.R` and `nonautonomeR/R/volume-payload.R`, which make the same three classes.

Observed: the two packages share nine `print` and `summary` methods for these classes, and all nine bodies differ. The package attached last owns the methods. The effect on the output was not reproduced.

Expected: one implementation of each class in the family.

Proposed fix: no change in volumr. The proposed fix removes the volume code from nonautonomeR; the full entry is in `nonautonomeR/FIX.md`.
