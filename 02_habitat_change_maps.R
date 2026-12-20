# ---------------------------------------------------------------------------
# 02_habitat_change_maps.R
#
# Turns MaxEnt suitability output into habitat-change maps.
#
# MaxEnt is run separately for each scenario with 10 cross-validation
# replicates and Cloglog output. For every species this script takes the
# averaged suitability surface and thresholds it at the species-specific
# maximum training sensitivity plus specificity (MTSS) value, averaged over
# the replicates, which MaxEnt writes to the "(average)" row of
# maxentResults.csv.
#
# Current and future binary maps are then combined:
#
#     current * 2 + future
#       0   absent  -> absent    no habitat
#       1   absent  -> present   habitat gain
#       2   present -> absent    habitat loss
#       3   present -> present   stable habitat
#
# Output: one three-panel PNG per species (current, RCP 2.6, RCP 8.5) with the
# occurrence points overlaid, and a CSV of the class percentages.
#
# Author: Johana C. Lau Ortega
# ---------------------------------------------------------------------------

library(terra)

# --- paths: edit these to point at your own copy ---------------------------
path_26     <- "data/maxent_rcp26/"      # MaxEnt output, RCP 2.6
path_85     <- "data/maxent_rcp85/"      # MaxEnt output, RCP 8.5
path_coords <- "data/occurrences/"       # one csv per species
output_maps <- "output/habitat_maps/"

dir.create(output_maps, recursive = TRUE, showWarnings = FALSE)

threshold_col <- "Maximum.training.sensitivity.plus.specificity.Cloglog.threshold"

# --- MTSS thresholds -------------------------------------------------------
# maxentResults.csv holds one row per replicate plus a "<species> (average)"
# row. The averaged row is the one the thesis uses.
results <- read.csv(file.path(path_26, "maxentResults.csv"))
averages <- results[grepl("(average)", results$Species, fixed = TRUE), ]
averages$species <- trimws(sub("\\(average\\)$", "", averages$Species))

species_list <- averages$species
cat(length(species_list), "species found in maxentResults.csv\n\n")

# --- class colours ---------------------------------------------------------
cols_change  <- c("white", "yellow", "red", "darkgreen")
cols_current <- c("white", "darkgreen")
class_labels <- c("No habitat", "Habitat gain", "Habitat loss", "Stable habitat")

# The occurrence files drop the full stop that MaxEnt keeps in "subsp."
coords_file <- function(species) {
  file.path(path_coords,
            paste0(gsub(".", "", species, fixed = TRUE), "_maxent_realcoords.csv"))
}

summary_rows <- list()

for (species in species_list) {

  tryCatch({

    threshold <- averages[averages$species == species, threshold_col]
    cat(sprintf("%-42s MTSS = %.4f\n", species, threshold))

    current   <- rast(file.path(path_26, paste0(species, "_avg.asc")))
    future_26 <- rast(file.path(path_26, paste0(species, "_2.6_avg.asc")))
    future_85 <- rast(file.path(path_85, paste0(species, "_8.5_avg.asc")))

    cur_bin <- current   >= threshold
    f26_bin <- future_26 >= threshold
    f85_bin <- future_85 >= threshold

    change_26 <- cur_bin * 2 + f26_bin
    change_85 <- cur_bin * 2 + f85_bin

    coords <- read.csv(coords_file(species))

    png(file.path(output_maps, paste0(species, "_habitat_change.png")),
        width = 2400, height = 900, res = 200)

    par(mfrow = c(1, 3), mar = c(1, 1, 2.5, 1), oma = c(4, 0, 3, 0))

    panels <- list(
      list(r = cur_bin,   col = cols_current, title = "(a) Current"),
      list(r = change_26, col = cols_change,  title = "(b) RCP 2.6"),
      list(r = change_85, col = cols_change,  title = "(c) RCP 8.5")
    )

    for (p in panels) {
      plot(p$r, col = p$col, main = p$title,
           legend = FALSE, axes = FALSE, box = TRUE)
      points(coords$longitude, coords$latitude, pch = 16, cex = 0.3, col = "black")
    }

    # species name first: the legend block below clears the outer margin
    mtext(bquote(italic(.(gsub("_", " ", species)))),
          outer = TRUE, side = 3, line = 0.5, cex = 1.2)

    par(fig = c(0, 1, 0, 0.12), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
    plot(0, 0, type = "n", axes = FALSE, xlab = "", ylab = "")
    legend("center",
           legend = c("Stable habitat", "Habitat gain", "Habitat loss", "No habitat"),
           fill   = c("darkgreen", "yellow", "red", "white"),
           border = "black", horiz = TRUE, cex = 0.9, bty = "n")

    dev.off()

    # percentage of the mapped plot area in each class
    n_cells <- sum(!is.na(values(cur_bin)))
    pct <- function(r, k) 100 * sum(values(r) == k, na.rm = TRUE) / n_cells

    summary_rows[[species]] <- data.frame(
      species        = gsub("_", " ", species),
      mtss           = round(threshold, 4),
      current_pct    = round(100 * sum(values(cur_bin) == 1, na.rm = TRUE) / n_cells, 2),
      rcp26_stable   = round(pct(change_26, 3), 2),
      rcp26_gain     = round(pct(change_26, 1), 2),
      rcp26_loss     = round(pct(change_26, 2), 2),
      rcp85_stable   = round(pct(change_85, 3), 2),
      rcp85_gain     = round(pct(change_85, 1), 2),
      rcp85_loss     = round(pct(change_85, 2), 2)
    )

  }, error = function(e) {
    cat("    ERROR:", conditionMessage(e), "\n")
  })
}

if (length(summary_rows) > 0) {
  summary_df <- do.call(rbind, summary_rows)
  write.csv(summary_df, file.path(output_maps, "habitat_change_summary.csv"),
            row.names = FALSE)
  cat("\n")
  print(summary_df, row.names = FALSE)
}

cat("\nMaps written to", normalizePath(output_maps), "\n")
