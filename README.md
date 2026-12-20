# Hydrological niches of canopy tree species on Barro Colorado Island

Code from my MSc thesis (Ghent University and Vrije Universiteit Brussel,
2026): modelling the hydrological niches of fifteen canopy tree species in the
50-hectare forest dynamics plot on Barro Colorado Island, Panama, and
projecting how their suitable habitat changes under two precipitation
scenarios.

![Habitat change for Pouteria reticulata](Pouteria_reticulata_habitat_change.png)

## Purpose of this repository

The repository holds the spatial data preparation and the habitat-change
mapping for that thesis - the two scripted steps of the workflow.

**`01_build_rasters.R`** builds the predictor layers. Elevation points and
late dry-season soil water potential (SWP) values come as XYZ tables in the
local coordinate system of the 50-ha plot. The script shifts them to UTM zone
17N, rasterises them, reprojects to WGS84 so the layers line up with the
occurrence records, and writes GeoTIFF (for GIS) and ASCII grid (for MaxEnt).

**`02_habitat_change_maps.R`** turns MaxEnt output into habitat-change maps.
For each species it reads the averaged Cloglog suitability surface and
thresholds it at that species' maximum training sensitivity plus specificity
(MTSS) value, averaged over the ten cross-validation replicates. Current and
future binary maps are then combined as `current * 2 + future`:

| Value | Transition | Class |
|---|---|---|
| 0 | absent → absent | no habitat |
| 1 | absent → present | habitat gain |
| 2 | present → absent | habitat loss |
| 3 | present → present | stable habitat |

It writes one three-panel figure per species (current, RCP 2.6, RCP 8.5) with
the occurrence points overlaid, and a CSV of the class percentages.

The species distribution models themselves were fitted in the MaxEnt desktop
application, not from these scripts. Step 2 picks up where MaxEnt leaves off.

## My role

I am the sole author of the thesis and I wrote these scripts. I chose the
modelling approach, prepared the data, fitted and evaluated the models,
produced the figures and wrote up the results.

The underlying data are not mine. The forest census comes from the Smithsonian
Tropical Research Institute's 50-ha plot on Barro Colorado Island, and the
soil water potential surface from the study by Kupers et al.

**Use of AI.** I used Anthropic's Claude when preparing this repository. The
scripts are the ones I wrote during the thesis; Claude helped me tidy them for
publication - moving hard-coded paths into variables at the top, fixing a
variable-name error in the raster script and a plotting order bug that dropped
the species title, and translating my Spanish comments into English. A Python
script that regenerated some thesis figures was written with Claude and is
deliberately left out, because it is not my own work. I also used Claude to
check my thesis for internal consistency. The analysis, the decisions and the
conclusions are mine.

## Data

The data are not redistributed here, as they belong to STRI and to the authors
of the soil water potential study. The scripts expect:

```
data/
  elevation_points.csv              x, y, elev         (local plot coordinates)
  BCI_SWP_late_dry_season.csv       x, y, swp..Mpa.
  future_precipitation_2.6.csv      x, y, swp
  future_precipitation_8.5.csv      x, y, swp
  occurrences/
    <Species_name>_maxent_realcoords.csv    specie, longitude, latitude
  maxent_rcp26/
    maxentResults.csv               one row per replicate, plus "<sp> (average)"
    <Species_name>_avg.asc          averaged current suitability
    <Species_name>_2.6_avg.asc      averaged RCP 2.6 suitability
  maxent_rcp85/
    <Species_name>_8.5_avg.asc      averaged RCP 8.5 suitability
```

Species are read from `maxentResults.csv`, so the list is not hard-coded. Note
that MaxEnt keeps the full stop in `subsp.` while the occurrence filenames drop
it; the script handles that.

BCI forest census data: https://forestgeo.si.edu/sites/neotropics/barro-colorado-island

## How to run

**Requirements:** R 4.2 or later, the `terra` package, and MaxEnt 3.4.4 for the
modelling step.

```r
install.packages("terra")
```

**Steps**

1. Clone the repository and move into it.

   ```
   git clone https://github.com/<Johanalau>/bci-hydrological-niches.git
   cd bci-hydrological-niches
   ```

2. Put the input tables under `data/` with the names above.

3. Build the predictor rasters:

   ```
   Rscript 01_build_rasters.R
   ```

   Writes to `output/rasters/`. The printed extent should sit near -79.86, 9.15.

4. Run MaxEnt in the desktop application with the `.asc` layers as
   environmental variables and the occurrence files as samples, 10
   cross-validation replicates, Cloglog output. Save to `data/maxent_rcp26/`
   and `data/maxent_rcp85/`.

5. Produce the habitat-change maps:

   ```
   Rscript 02_habitat_change_maps.R
   ```

   Writes one PNG per species and `habitat_change_summary.csv` to
   `output/habitat_maps/`.

Both scripts read their paths from variables at the top of the file; edit those
if your data sit elsewhere. Step 2 wraps each species in `tryCatch`, so a
missing file reports an error for that species and the loop carries on.

## Example output

The files `habitat_change_summary.csv`, `Pouteria_reticulata_habitat_change.png`
and `Quararibea_asterolepis_habitat_change.png` hold results from the thesis run: the summary table for all
fifteen species and the figures for the two extremes of the community response.
Under RCP 2.6, *Pouteria reticulata* gains 52.4% of the plot while *Quararibea
asterolepis* loses 33.9% - from the same forced change in soil water.

## Author

Johana C. Lau Ortega - MSc Sustainable Land Management, Ghent University and
Vrije Universiteit Brussel.
