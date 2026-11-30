# Local indices and holes of tree maps, computed with the localmarks package.
# Set the folders and settings below and run the whole script. A map whose
# result is already in out_dir is skipped, so a stopped run goes on from where
# it stopped.

library(localmarks)

# Folders of the maps (.rds files) and of the results
map_dir <- "maps"
out_dir <- "results"

# Indices: radius of the map (m), spacing of the grid (m), radii of the
# neighbourhoods (m) and the largest DBH (cm) that is kept
window_r <- 300
grid_step <- 10
radii <- c(10, 20, 30)
max_dbh <- 150

# Holes: spacing of the grid (m), radii of the donuts (m) and the settings of
# lmk_donut() and lmk_holes()
hole_step <- 1
hole_radii <- c(7, 9, 11, 13, 15, 17)
theta0 <- 0.85
prob <- 0.85
gap <- 3
drop <- 25.5

# Trees of a map with DBH at most max_dbh, and the columns to sum
read_map <- function(file) {
  trees <- readRDS(file)
  trees <- trees[which(trees$DBH <= max_dbh), ]
  trees$ba <- pi * (trees$DBH / 200)^2
  trees$con <- trees$Species %in% 1:2
  trees$bl <- trees$Species == 3
  trees$dead <- trees$Status == "Dead"
  trees$ba_con <- trees$ba * trees$con
  trees$ba_bl <- trees$ba * trees$bl
  trees$ba_dead <- trees$ba * trees$dead
  return(trees)
}

# Grid points inside a circle of radius r around the origin
circle_grid <- function(r, step) {
  grid <- lmk_grid_points(c(-r, r), c(-r, r), step)
  return(grid[grid$x^2 + grid$y^2 <= r^2, ])
}

# Means of the indices over the map, one row per radius, around the points of
# at or, when at is NULL, around the trees
mean_indices <- function(trees, at) {
  rows <- NULL
  for (r in radii) {
    nb <- lmk_neighbourhoods(trees$X, trees$Y, r = r, at = at)
    res <- lmk_indices(
      trees, nb,
      total = c("ba", "ba_con", "ba_bl", "ba_dead", "V", "con", "bl", "dead"),
      value = c("DBH", "H"), class = "Species", per = 1e4
    )
    res$x <- NULL
    res$y <- NULL
    rows <- rbind(rows, as.data.frame(t(colMeans(res, na.rm = TRUE))))
  }
  return(rows)
}

# Number of holes in a map
count_holes <- function(trees) {
  at <- circle_grid(window_r - 1, hole_step)
  donut <- do.call(rbind, lapply(hole_radii, function(r) {
    return(lmk_donut(trees$X, trees$Y, r = r, at = at, theta0 = theta0))
  }))
  holes <- lmk_holes(donut, prob = prob, gap = gap, drop = drop)
  return(length(unique(holes$hole)))
}

# Indices and number of holes of one map
map_result <- function(file, map) {
  trees <- read_map(file)
  grid_means <- mean_indices(trees, circle_grid(window_r, grid_step))
  tree_means <- mean_indices(trees, NULL)
  # The conditional Gini and mingling are computed only around the trees, so
  # the grid gets NA for them
  grid_means[setdiff(names(tree_means), names(grid_means))] <- NA
  indices <- rbind(
    data.frame(map = map, reference = "grid", grid_means[names(tree_means)]),
    data.frame(map = map, reference = "tree", tree_means)
  )
  holes <- data.frame(map = map, n_holes = count_holes(trees))
  return(list(indices = indices, holes = holes))
}

files <- list.files(map_dir, pattern = "\\.rds$", full.names = TRUE)
maps <- sub("\\.rds$", "", basename(files))
out_files <- file.path(out_dir, basename(files))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

for (i in seq_along(files)) {
  progress <- sprintf("%d/%d %s:", i, length(files), maps[i])
  if (file.exists(out_files[i])) {
    cat(progress, "already done\n")
    next
  }
  saveRDS(map_result(files[i], maps[i]), out_files[i])
  cat(progress, "done\n")
}

results <- lapply(out_files, readRDS)
indices <- do.call(rbind, lapply(results, function(x) x$indices))
holes <- do.call(rbind, lapply(results, function(x) x$holes))
write.csv(indices, file.path(out_dir, "indices.csv"), row.names = FALSE)
write.csv(holes, file.path(out_dir, "holes.csv"), row.names = FALSE)
