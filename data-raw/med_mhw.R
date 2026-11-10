# ============================ #
# The case-study dataset       #
# ============================ #
#
# Builds data/med_mhw.rda and inst/extdata/med_land.rds from the arrays the
# study produced, and records a SHA-256 of every one of them so the packaged
# field can be traced back. Run from the package root, with the full-resolution
# arrays reachable at the path below:
#
#   Rscript data-raw/med_mhw.R --source ../Original_MHWs_ref_1993-2022
#
# The packaged field keeps every third point of the native grid of a
# twenty-fourth of a degree, an eighth of a degree, so that the package stays
# within the size CRAN accepts; the payload in inst/extdata/med_payload keeps the
# native grid. Pass --step 1 for the native field.

suppressMessages({ library(sf); library(digest) })
pkgload::load_all(".", quiet = TRUE)

arg <- function(flag, default) {
    a <- commandArgs(trailingOnly = TRUE)
    i <- match(flag, a)
    if (is.na(i)) default else a[i + 1L]
}
src <- arg("--source", "../Original_MHWs_ref_1993-2022")
step <- as.integer(arg("--step", "3"))
shp <- arg("--land", path.expand(file.path("~", ".local", "share", "cartopy",
    "shapefiles", "natural_earth", "physical", "ne_10m_land.shp")))

DEPTHS <- c(0, 12.5, 25, 37.5, 50, 62.5, 75, 87.5, 100, 125, 150, 175, 200, 225, 250)
DIRS <- c("0m", "12_5m", "25m", "37_5m", "50m", "62_5m", "75m", "87_5m",
          "100m", "125m", "150m", "175m", "200m", "225m", "250m")

message("Reading the fifteen measured depths from ", src)
cum <- lapply(DIRS, function(d) vol_read_npy(file.path(src, d, "MHW_cum.npy")))
lon <- vol_read_npy(file.path(src, "0m", "lon.npy"))
lat <- vol_read_npy(file.path(src, "0m", "lat.npy"))
values <- array(NA_real_, c(length(DEPTHS), length(lat), length(lon)))
for (k in seq_along(cum)) values[k, , ] <- cum[[k]]

message("Cutting the land polygons to the domain")
suppressMessages(sf_use_s2(FALSE))
g <- st_make_valid(st_geometry(st_read(shp, quiet = TRUE)))
box <- st_as_sfc(st_bbox(c(xmin = min(lon) - 0.5, xmax = max(lon) + 0.5,
                           ymin = min(lat) - 0.5, ymax = max(lat) + 0.5)),
                 crs = st_crs(g))
land <- suppressWarnings(st_union(st_crop(g, box)))
saveRDS(land, "inst/extdata/med_land.rds", version = 2)

provenance <- list(
    name = basename(src),
    product = "MEDSEA_MULTIYEAR_PHY_006_004",
    doi = "10.25423/CMCC/MEDSEA_MULTIYEAR_PHY_006_004_E3R1",
    reference_period = "1993-2022",
    sha256 = vapply(DIRS, function(d)
        digest(file.path(src, d, "MHW_cum.npy"), algo = "sha256", file = TRUE), ""),
    land_shapefile_sha256 = digest(shp, algo = "sha256", file = TRUE))

full <- vol_field(values, lon = lon, lat = lat, depth = DEPTHS,
                  name = "MHW cumulative intensity", unit = "\u00b0C\u00b7days",
                  mask = vol_mask(lon, lat, land),
                  source = provenance)

message("Decimating the horizontal grid by ", step)
ix <- seq(1L, length(lon), by = step)
iy <- seq(1L, length(lat), by = step)
med_mhw <- vol_field(full$values[, iy, ix, drop = FALSE],
                     lon = lon[ix], lat = lat[iy], depth = DEPTHS,
                     name = full$name, unit = full$unit,
                     mask = full$mask[iy, ix, drop = FALSE],
                     source = c(provenance, list(step = step)))
save(med_mhw, file = "data/med_mhw.rda", compress = "xz", version = 2)
message("Wrote data/med_mhw.rda, ", round(file.size("data/med_mhw.rda") / 1e6, 2), " MB")
