# volumr 0.1.2

<br>

## Changed

* The info glyph of the console output is "¡" (U+00A1) in place of "ℹ" (U+2139), as in lucifer and the other packages of the suite; `get_colored_symbol()` is the copy of lucifer. `require_package()` and `require_packages()` keep their checks without an install, which the CRAN audit of 2026-11-10 introduced.

<br>

# volumr 0.1.1

* The manifest writes each double with the fewest significant digits that round back to the same double, a test made in exact integer arithmetic, so its text is the same on every platform. On a platform where R has no long double wider than double, such as macOS on Apple silicon, version 0.1.0 chose the digits with R's own reader: a manifest it wrote there may hold surplus digits, and a value below 1e-5 or above 1e16 may name a neighbouring double. `vol_payload()` writes the manifest again.
* An exact power of two is written with its shortest text. Version 0.1.0 wrote one digit more at 46 of the 2,098 powers of two, all of them below 1e-5 or above 1e16.
* The manifest writer refuses a missing integer, as it refuses a missing double, since JSON has no token for it.

<br>

# volumr 0.1.0

First release, by Pablo Almaraz, Manuel Fernandez-Barba and DataLab ICMAN.

<br>

## The workflow

* `vol_field()` wraps a gridded three-dimensional field with its coordinate
  vectors, its units and its provenance, and ships `print`, `summary` and `plot`
  methods that report the grid, the coverage of each level and the vertical
  profile.
* `vol_field_from_df()` builds a field from a long data frame, taking the grid
  from the distinct values of the three coordinate columns and recognising both
  the longitude, latitude and depth naming and the `x`, `y` and `z` naming.
* `vol_read_npy()` and `vol_read_netcdf()` read a field from a NumPy array or a
  NetCDF file, whatever the storage order of its axes.
* `vol_mask()` marks the grid points that fall inside a polygon set, for the
  opaque sheet the renderer draws at zero depth.
* `vol_resample()` puts the depth axis on a uniform grid that starts at the
  shallowest measured depth, choosing by default the coarsest spacing that
  reproduces every measured depth. Each measured level is copied unchanged, so a
  cell keeps its value at a measured depth whatever the levels around it hold.
* `vol_encode()` carries the field into 8 bits through a square-root or a linear
  transfer, and reports the error that costs against the values from which it started.
  Its default takes the square root for a non-negative field and the linear ramp
  for any other.
* `vol_payload()` writes the browser payload: one image per level, the opaque
  sheet, the colour tables and a manifest recording the grid, the transfer, the
  display defaults and a SHA-256 of every file it names.
* `vol_standalone()` inlines a payload into one HTML file that opens with no
  server.
* `vol_colormaps()` names the five colour tables the payload carries.

<br>

## The viewer and the application

* `vol_widget()`, `vol_widget_output()`, `render_vol_widget()`, `vol_set()` and
  `vol_snapshot()` expose the viewer to `shiny` and to R Markdown.
* `shinyVolumr()` runs the whole workflow as a `shinydashboard` application,
  with an upload for a field of the reader's own (`.rds`, `.rda`, NetCDF or a
  `.csv` of one row per cell). Its volume tab shows the control panel of the
  page itself, so there is one control surface and not two.
* The page carries a depth slab that slides a window of fixed thickness through
  the column and holds its opacity, a white background, a map view from above on
  a parallel projection, and a rotating view.
* Hovering over the volume reports the position and the value under the cursor,
  taken from the place along the ray where the accumulated opacity first passes
  a half. Checked against the source arrays: the readout differs from the field
  at that position by 0.15 degC.days, a seventh of one 8-bit code step.
* The box is drawn in the proportions the data has. A geographic grid is scaled
  by the cosine of the latitude of its own middle, and the panel reports the
  vertical exaggeration that implies, about 5,200 for the case study. A field
  whose three axes carry one unit is drawn to scale in all three.
* The depth range of the page frames the box: the box, its depth ticks and the
  vertical exaggeration it reports follow `d0` and `d1`, and the opacity is
  quoted across that range, so a shallow layer of a deep field opens in the
  framing of a field that ends at that depth. The slab slides inside the range,
  and the land sheet is drawn only when the range starts at the surface.
* The viewer opens opaque, with the opacity across the full depth at the top of
  its slider and independent of the intensity. A payload may say otherwise
  through the `od` and `ow` elements of its `display` list.
* The renderer honours the transfer the payload declares, so a field carried by
  the linear transfer is decoded linearly.
* `plot.vol_field()` draws its map as an equirectangular projection at the
  standard parallel of the domain, the convention the viewer follows when it
  looks straight down.

<br>

## Data

* `med_mhw` is the case study: marine heatwave cumulative intensity in the
  Mediterranean Sea over the 0 to 250 m layer, at an eighth of a degree, every
  third point of the native grid of the study.
* `vol_example_payload()` is the case study at the native twenty-fourth of a
  degree, already written as a payload, so the picture at full resolution costs
  one line and no build. `shinyVolumr()` opens its volume tab on it.
