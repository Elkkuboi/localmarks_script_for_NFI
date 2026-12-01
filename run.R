# Computes local indices and the number of holes for each tree map in a
# folder, with the localmarks package. The script has three parts: the
# settings, small functions for the steps and the run over the maps. Set the
# folders and run the whole script with Source.

library(localmarks)

# Folders of the maps (.rds files) and of the results
map_dir <- "maps"
out_dir <- "results"

# Number of maps that are computed at the same time, each taking about 1.5 GB
# of memory
workers <- 8

# Radius of the map (m) and the largest DBH (cm) that is kept
map_radius <- 300
max_dbh <- 150

# Indices: spacing of the grid (m) and radii of the neighbourhoods (m)
grid_step <- 10
radii <- c(10, 20, 30)

# Columns to sum, to describe with statistics and to treat as classes
total_columns <- c("ba", "ba_con", "ba_bl", "ba_dead", "V", "con", "bl", "dead")
value_columns <- c("DBH", "H")
class_columns <- "Species"

# Area that the sums are given for: 1e4 m², which is a hectare
per_area <- 1e4

# Holes: radius of the hole grid (m), which stays 1 m inside the edge of the
# map as in the forestindices delivery, and spacing of the grid (m)
hole_grid_radius <- 299
hole_step <- 1

# Radii of the donuts (m) and the settings of lmk_donut() and lmk_holes()
hole_radii <- c(7, 9, 11, 13, 15, 17)
theta0 <- 0.85
prob <- 0.85
gap <- 3
drop <- 25.5

# Trees of a map with DBH at most max_dbh
read_trees <- function(file) {
  trees <- readRDS(file)
  return(trees[which(trees$DBH <= max_dbh), ])
}

# Adds basal area (m²) and conifer, broadleaf and dead columns to the trees
add_columns <- function(trees) {
  trees$ba <- pi * (trees$DBH / 200)^2
  trees$con <- trees$Species %in% 1:2
  trees$bl <- trees$Species == 3
  trees$dead <- trees$Status == "Dead"
  trees$ba_con <- trees$ba * trees$con
  trees$ba_bl <- trees$ba * trees$bl
  trees$ba_dead <- trees$ba * trees$dead
  return(trees)
}

# Grid points within a radius from the centre of the map
circle_grid <- function(radius, step) {
  grid <- lmk_grid_points(c(-radius, radius), c(-radius, radius), step)
  inside <- grid$x^2 + grid$y^2 <= radius^2
  return(grid[inside, ])
}

# Indices around the points of at, or around each tree when at is NULL
point_indices <- function(trees, r, at) {
  nb <- lmk_neighbourhoods(trees$X, trees$Y, r = r, at = at)
  indices <- lmk_indices(
    trees, nb,
    total = total_columns, value = value_columns, class = class_columns,
    per = per_area
  )
  return(indices)
}

# Mean of each index over the reference points, as a data frame of one row
mean_indices <- function(indices) {
  indices$x <- NULL
  indices$y <- NULL
  means <- colMeans(indices, na.rm = TRUE)
  return(as.data.frame(as.list(means)))
}

# Means of the indices with one row for each radius
radius_means <- function(trees, at) {
  rows <- NULL
  for (r in radii) {
    indices <- point_indices(trees, r, at)
    rows <- rbind(rows, mean_indices(indices))
  }
  return(rows)
}

# Means around the grid points; the conditional Gini and mingling are NA
grid_means <- function(trees) {
  grid <- circle_grid(map_radius, grid_step)
  means <- radius_means(trees, grid)
  means[paste0(value_columns, "_gini_conditional")] <- NA
  means[paste0(class_columns, "_mingling")] <- NA
  return(means)
}

# Index means of a map, first around the grid points and then around the trees
map_indices <- function(trees, map) {
  grid <- grid_means(trees)
  tree <- radius_means(trees, NULL)
  indices <- rbind(
    data.frame(map = map, reference = "grid", grid[names(tree)]),
    data.frame(map = map, reference = "tree", tree)
  )
  return(indices)
}

# Donut tests at each radius around the points of the hole grid
donut_tests <- function(trees) {
  grid <- circle_grid(hole_grid_radius, hole_step)
  donuts <- NULL
  for (r in hole_radii) {
    donut <- lmk_donut(trees$X, trees$Y, r = r, at = grid, theta0 = theta0)
    donuts <- rbind(donuts, donut)
  }
  return(donuts)
}

# Number of holes in a map
count_holes <- function(trees) {
  holes <- lmk_holes(donut_tests(trees), prob = prob, gap = gap, drop = drop)
  return(length(unique(holes$hole)))
}

# Index means and number of holes of a map
map_result <- function(file, map) {
  trees <- add_columns(read_trees(file))
  indices <- map_indices(trees, map)
  holes <- data.frame(map = map, n_holes = count_holes(trees))
  return(list(indices = indices, holes = holes))
}

# Computes map i and saves its result in out_dir, naming the map in an error
compute_map <- function(i) {
  result <- tryCatch(
    map_result(files[i], maps[i]),
    error = function(e) stop(maps[i], ": ", conditionMessage(e), call. = FALSE)
  )
  saveRDS(result, result_files[i])
  return(invisible(NULL))
}

# Computes the maps in todo, workers maps at a time, in separate R sessions
run_maps <- function(todo) {
  cluster <- parallel::makeCluster(workers)
  on.exit(parallel::stopCluster(cluster))
  parallel::clusterEvalQ(cluster, library(localmarks))
  parallel::clusterExport(cluster, ls(globalenv()))
  # Split the maps into groups, each with as many maps as there are workers
  groups <- split(todo, ceiling(seq_along(todo) / workers))
  for (group in groups) {
    parallel::parLapply(cluster, group, compute_map)
    for (i in group) {
      cat(sprintf("%d/%d %s: done\n", i, length(files), maps[i]))
    }
  }
  return(invisible(NULL))
}

# Run: each map without a result in out_dir is computed and its result saved,
# and then the results of all maps are written to indices.csv and holes.csv
files <- list.files(map_dir, pattern = "\\.rds$", full.names = TRUE)
maps <- sub("\\.rds$", "", basename(files))
result_files <- file.path(out_dir, basename(files))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

todo <- which(!file.exists(result_files))
cat(sprintf(
  "%d of %d maps already done, %d to compute\n",
  length(files) - length(todo), length(files), length(todo)
))
run_maps(todo)

indices <- NULL
holes <- NULL
for (file in result_files) {
  result <- readRDS(file)
  indices <- rbind(indices, result$indices)
  holes <- rbind(holes, result$holes)
}
write.csv(indices, file.path(out_dir, "indices.csv"), row.names = FALSE)
write.csv(holes, file.path(out_dir, "holes.csv"), row.names = FALSE)
