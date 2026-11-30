# localmarks script for NFI

`run.R` computes local indices and holes for a folder of tree maps with the
[localmarks](https://github.com/Elkkuboi/localmarks) package. For each map it

1. drops the trees with DBH over `max_dbh`,
2. computes the indices at each radius in `radii`, around the points of a
   grid inside the map and around each tree, and takes their means over the
   map,
3. counts the holes with the donut test.

A map is a data frame saved as an `.rds` file, with one row per tree and the
columns `X` and `Y` (m, centre of the map at the origin), `H`, `DBH` (cm),
`Species` (1 pine, 2 spruce, 3 broadleaf), `Status` (`"Dead"` for a dead
tree) and `V`.

## Installation

On Windows, install [Rtools](https://cran.r-project.org/bin/windows/Rtools/)
for your version of R first, because divspot has to be built from source.

localmarks needs the divspot package. Its GitHub repository is private, so
ask its author for access and accept the invitation. Then make a token on
<https://github.com/settings/tokens>: choose *Generate new token (classic)*,
tick `repo` and copy the token. Then run in R:

``` r
install.packages(c("remotes", "dplyr", "igraph", "spatstat.explore", "terra"))
remotes::install_github("antiphon/divspot", auth_token = "your token")
remotes::install_github("Elkkuboi/localmarks")
```

## Settings

The settings are at the start of `run.R`:

- `map_dir`: folder of the maps
- `out_dir`: folder of the results
- `window_r`: radius of the map (m)
- `grid_step`: spacing of the grid (m)
- `radii`: radii of the neighbourhoods (m)
- `max_dbh`: largest DBH that is kept (cm)
- `hole_step`: spacing of the grid of the donut test (m)
- `hole_radii`: radii of the donuts (m)
- `theta0`, `prob`, `gap`, `drop`: settings of `lmk_donut()` and
  `lmk_holes()`

Write the full paths of the folders with forward slashes, for example
`"C:/Users/anna/nfi/maps"`.

## Running

Open `run.R` in RStudio, set the folders and click *Source*. The script
prints one line for each map. The result of each map is saved in `out_dir`
as `<map>.rds`, and a map that already has a result is skipped. If the run
stops, run the script again and it goes on from where it stopped. If you
change the settings, delete the old results first.

## Results

`indices.csv` has one row for each map, reference and radius:

- `map`: name of the map file without `.rds`
- `reference`: `grid` for the grid points, `tree` for the trees
- `r`: radius (m)
- the means of the indices over the reference points of the map:
  - `n`: number of trees within `r` (for `tree`, the tree itself is one of
    them)
  - `intensity`: trees per hectare
  - `covered`: share of the reference points that have trees within `r`
  - `ba_per_area`, `ba_con_per_area`, `ba_bl_per_area`,
    `ba_dead_per_area`: basal area of all, coniferous, broadleaf and dead
    trees (m²/ha)
  - `V_per_area`: sum of `V` per hectare
  - `con_per_area`, `bl_per_area`, `dead_per_area`: coniferous, broadleaf and
    dead trees per hectare
  - `DBH_mean`, `DBH_sd`, `DBH_max`, `DBH_gini`, `DBH_bowley` and the same
    for `H`: mean, standard deviation, maximum, Gini coefficient and Bowley
    skewness
  - `DBH_gini_conditional`, `H_gini_conditional`: conditional Gini
    coefficient, which compares the tree with the other trees within `r`,
    `NA` for the grid
  - `Species_gini_simpson`: Gini-Simpson index of the species
  - `Species_mingling`: share of the other trees within `r` that are of
    another species, `NA` for the grid

`holes.csv` has one row for each map: `map` and `n_holes`, the number of
holes.
