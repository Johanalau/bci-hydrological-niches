# ---------------------------------------------------------------------------
# 01_build_rasters.R
#
# Builds the environmental raster layers used as MaxEnt predictors:
#   - digital elevation model (DEM) from XYZ elevation points
#   - late dry-season soil water potential (SWP), current
#   - SWP under RCP 2.6 and RCP 8.5 precipitation projections
#
# Input coordinates are in the local BCI 50-ha plot system (0-1000 x 0-500 m).
# They are shifted to UTM 17N, then reprojected to WGS84 so that the rasters
# align with the species occurrence coordinates MaxEnt expects.
#
# Author: Johana C. Lau Ortega
# ---------------------------------------------------------------------------

library(terra)

# --- paths: edit these two lines to point at your own copy of the data ------
data_dir <- "data"
out_dir  <- "output/rasters"

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# --- SW corner of the BCI 50-ha plot in UTM zone 17N -----------------------
x_offset <- 625000
y_offset <- 1011500

# Helper: read an XYZ csv, shift local plot coordinates to UTM, return a raster
build_raster <- function(csv_path, value_column) {
  df <- read.csv(csv_path)
  df$x_utm <- df$x + x_offset
  df$y_utm <- df$y + y_offset
  rast(df[, c("x_utm", "y_utm", value_column)],
       type = "xyz",
       crs  = "EPSG:32617")
}

# --- 1. elevation ----------------------------------------------------------
dem <- build_raster(file.path(data_dir, "elevation_points.csv"), "elev")

# --- 2. soil water potential, current and future ---------------------------
swp_cur <- build_raster(file.path(data_dir, "BCI_SWP_late_dry_season.csv"),
                        "swp..Mpa.")
swp_26  <- build_raster(file.path(data_dir, "future_precipitation_2.6.csv"), "swp")
swp_85  <- build_raster(file.path(data_dir, "future_precipitation_8.5.csv"), "swp")

# --- 3. reproject to WGS84 so the layers match the occurrence data ---------
layers <- list(
  dem_BCI         = dem,
  swp_current     = swp_cur,
  swp_future_2.6  = swp_26,
  swp_future_8.5  = swp_85
)

layers_wgs <- lapply(layers, project, "EPSG:4326")

# Extent should sit near -79.86, 9.15
print(layers_wgs$dem_BCI)

# --- 4. write GeoTIFF (for GIS) and ASCII grid (for MaxEnt) ----------------
for (nm in names(layers_wgs)) {
  writeRaster(layers_wgs[[nm]], file.path(out_dir, paste0(nm, "_wgs.tif")),
              overwrite = TRUE)
  writeRaster(layers_wgs[[nm]], file.path(out_dir, paste0(nm, "_wgs.asc")),
              overwrite = TRUE, NAflag = -9999)
}

cat("Rasters written to", normalizePath(out_dir), "\n")
