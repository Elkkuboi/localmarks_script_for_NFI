# localmarks script for NFI

`run.R` goes through a folder of tree maps and gives two tables:

- `indices.csv`: local indices of each map, such as the basal area, volume
  and number of trees per hectare, the size of the trees and the mixture of
  species. They are computed within 10, 20 and 30 m around the points of a
  10 m grid and around each tree, and averaged over the map.
- `holes.csv`: the number of holes, or gaps in the forest, in each map,
  found with a donut test.

Each map is an `.rds` file with one row per tree and the columns `X` and `Y`
(m, the centre of the map at the origin), `H` (m), `DBH` (cm), `Species`
(1 pine, 2 spruce, 3 broadleaf), `Status` (`"Dead"` for a dead tree) and `V`
(m³).

## Installation

The packages are in the `packages` folder of the delivery. Set the working
directory of R to the delivery folder, or write the full paths of the files.

1. Install the packages that divspot needs from CRAN:

   ``` r
   install.packages(c("Rcpp", "RcppParallel", "dplyr", "igraph", "spatstat.explore", "terra"))
   ```

2. Install divspot. `divspot_0.9.1.zip` is built for Windows and R 4.6, so
   it does not need Rtools:

   ``` r
   install.packages("packages/divspot_0.9.1.zip", repos = NULL, type = "win.binary")
   ```

3. Install localmarks:

   ``` r
   install.packages("packages/localmarks_0.0.0.9000.tar.gz", repos = NULL, type = "source")
   ```

If your R is not 4.6, the divspot binary does not work. Then install
[Rtools](https://cran.r-project.org/bin/windows/Rtools/) for your version
of R and install divspot from its source instead of step 2:

``` r
install.packages("packages/divspot_0.9.1.tar.gz", repos = NULL, type = "source")
```

The code is also on GitHub, both
[localmarks](https://github.com/Elkkuboi/localmarks) and
[this script](https://github.com/Elkkuboi/localmarks_script_for_NFI).

## Running

Open `run.R` in RStudio and write the folders at the start: `map_dir` for
the maps and `out_dir` for the results. Use full paths with forward slashes,
for example `"C:/Users/anna/nfi/maps"`. Then click *Source*.

The script first prints how many maps are already done and how many it
computes, and then a line for each map that is done, for example
`3/527 plot_17: done`. A map takes about half a minute. The result of each
map is saved in `out_dir` right away, so if the run stops, click *Source*
again and the maps that are already done are skipped. If you stopped the run
yourself, wait a minute first, because the R sessions still finish the maps
they are computing. If a map fails, the run stops with an error that names
the map: fix the map or move it out of `map_dir`, and click *Source* again.
When all maps are done, the script writes `indices.csv` and `holes.csv` to
`out_dir`.

`workers` at the start of `run.R` is the number of maps that are computed at
the same time, each in its own R session. The maps are computed in groups of
`workers` maps, and the lines of a group are printed when the whole group is
done. Changing `workers` does not change the results.

Each map needs about 1.5 GB of memory and a large map up to 2 GB, so 8
workers need 12 to 16 GB. Each R session also gets a copy of everything in
the Environment pane of RStudio, so remove large objects from it before you
click *Source*. Keep `workers` at most the number of cores, which
`parallel::detectCores()` gives, and make it smaller if the computer runs out
of memory.

The first time, Windows may ask whether R may use the network. The R
sessions only talk to each other inside the computer, so *Cancel* is fine.

The other settings are also at the start of `run.R`. If you change them,
delete the old results first.

## Results

`indices.csv` has six rows for each map, one for each reference and radius:

- `map`: name of the map file without `.rds`
- `reference`: `grid` for the grid points, `tree` for the trees
- `r`: radius of the neighbourhood (m)
- `n`: number of trees within `r`
- `intensity`: trees per hectare
- `covered`: share of the reference points with at least one tree within `r`
  (0–1)
- `ba_per_area`: basal area (m²/ha)
- `ba_con_per_area`: basal area of conifers (m²/ha)
- `ba_bl_per_area`: basal area of broadleaf trees (m²/ha)
- `ba_dead_per_area`: basal area of dead trees (m²/ha)
- `V_per_area`: volume (m³/ha)
- `con_per_area`: conifers per hectare
- `bl_per_area`: broadleaf trees per hectare
- `dead_per_area`: dead trees per hectare
- `DBH_mean`: mean DBH (cm)
- `DBH_sd`: standard deviation of DBH (cm)
- `DBH_max`: largest DBH (cm)
- `DBH_gini`: Gini coefficient of DBH (0–1)
- `DBH_bowley`: Bowley skewness of DBH (from −1 to 1)
- `DBH_gini_conditional`: conditional Gini coefficient of DBH, how much the
  tree differs from the other trees within `r` (0 or more, usually below 1;
  `NA` for the grid)
- `H_mean`: mean height (m)
- `H_sd`: standard deviation of height (m)
- `H_max`: largest height (m)
- `H_gini`: Gini coefficient of height (0–1)
- `H_bowley`: Bowley skewness of height (from −1 to 1)
- `H_gini_conditional`: conditional Gini coefficient of height (0 or more,
  usually below 1; `NA` for the grid)
- `Species_gini_simpson`: Gini-Simpson index of the species, the share of
  pairs of trees within `r` that are of different species (0–1)
- `Species_mingling`: share of the other trees within `r` that are of
  another species than the tree (0–1, `NA` for the grid)

All columns from `n` on are means over the grid points or the trees of the
map. A mean leaves out the points where the index is `NA`, such as the
standard deviation where there are fewer than two trees.

`holes.csv` has one row for each map:

- `map`: name of the map file without `.rds`
- `n_holes`: number of holes

## Good to know

- The indices around a tree include the tree itself, except
  `Species_mingling` and the `_gini_conditional` columns, which compare the
  tree with the other trees.
- The numbers of holes differ a little from the earlier forestindices
  delivery, because the implementation differs in details.
- The indices of the grid differ from the September delivery. Then the grid
  reached out to the farthest tree of the map, now it reaches exactly 300 m
  from the centre.
