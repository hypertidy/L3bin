centres <- function(dimension, extent) {
  dx <- (extent[2] - extent[1]) / dimension[1]
  dy <- (extent[4] - extent[3]) / dimension[2]
  cbind(rep(extent[1] + (seq_len(dimension[1]) - 0.5) * dx, dimension[2]),
        rep(extent[4] - (seq_len(dimension[2]) - 0.5) * dy, each = dimension[1]))
}

test_that("each pixel has the bin at its centre", {
  for (ex in list(c(-180, 180, -90, 90), c(100, 160, -60, -10), c(0, 360, -90, 90))) {
    xy <- centres(c(50, 30), ex)
    expect_equal(bin_from_grid(24, c(50, 30), ex), bin_from_lonlat(xy[, 1], xy[, 2], 24))
  }
  # more than one block of rows
  xy <- centres(c(1500, 1500), c(-180, 180, -90, 90))
  expect_equal(bin_from_grid(96, c(1500, 1500)), bin_from_lonlat(xy[, 1], xy[, 2], 96))
})

test_that("the default grid matches the bins at the equator", {
  nr <- 24
  g <- L3bin(nr)
  b <- matrix(bin_from_grid(nr), nr, byrow = TRUE)
  expect_equal(dim(b), c(24, 48))
  south <- nr / 2
  expect_equal(b[south + 1, ], g$basebin[south] + 0:47)
  # every bin is in the grid
  expect_setequal(b, seq_len(g$totbins))
  # pixels keep the same size for part of the globe
  expect_equal(length(bin_from_grid(nr, extent = c(0, 90, -45, 0))), 12 * 6)
})

test_that("pixels beyond the poles are missing", {
  b <- matrix(bin_from_grid(12, c(4, 6), c(-180, 180, -135, 135)), 6, byrow = TRUE)
  expect_equal(is.na(b[, 1]), c(TRUE, FALSE, FALSE, FALSE, FALSE, TRUE))
})

test_that("grid_from_bin gives values with north at the top", {
  nr <- 24
  bin <- seq_len(L3bin(nr)$totbins)
  m <- grid_from_bin(bin, lonlat_from_bin(bin, nr)[, "lat"], nr)
  expect_equal(m[, 1], rev(L3bin(nr)$latbin))
  expect_equal(attr(m, "extent"), c(-180, 180, -90, 90))
  expect_equal(attr(m, "crs"), wk::wk_crs_longlat())

  lon <- grid_from_bin(bin, lonlat_from_bin(bin, nr)[, "lon"], nr)
  expect_false(is.unsorted(lon[nr / 2, ]))
})

test_that("bins without a value are missing, and order doesn't matter", {
  bin <- c(200, 5, NA, 77)
  value <- c("a", "b", "c", "d")
  m <- grid_from_bin(bin, value, 24, c(90, 45))
  idx <- matrix(bin_from_grid(24, c(90, 45)), 45, byrow = TRUE)
  expect_true(all(m[idx == 200] == "a"))
  expect_true(all(m[idx == 5] == "b"))
  expect_true(all(is.na(m[!idx %in% bin])))
  # a missing bin isn't the value for missing pixels
  m <- grid_from_bin(c(1, NA), c(1, 99), 12, c(4, 6), c(-180, 180, -135, 135))
  expect_false(99 %in% m)
})

test_that("projected grids match the bins at the projected centres", {
  skip_if_not_installed("PROJ")
  crs <- "+proj=laea +lat_0=-90 +lon_0=147"
  ex <- c(-1, 1, -1, 1) * 5e6
  ll <- PROJ::proj_trans(centres(c(40, 40), ex), "OGC:CRS84", source = crs)
  expect_equal(bin_from_grid(48, c(40, 40), ex, crs), bin_from_lonlat(ll[, 1], ll[, 2], 48))
  m <- grid_from_bin(1, 1, 48, c(40, 40), ex, crs)
  expect_equal(attr(m, "crs"), crs)
})

test_that("pixels off the edge of a projection are missing", {
  skip_if_not_installed("PROJ")
  R <- 6378137
  # orthographic is a disc
  b <- bin_from_grid(24, c(200, 200), c(-1, 1, -1, 1) * R * 1.2, "+proj=ortho +lat_0=-40 +R=6378137")
  xy <- centres(c(200, 200), c(-1, 1, -1, 1) * 1.2)
  r <- sqrt(rowSums(xy^2))
  expect_false(anyNA(b[r < 0.99]))
  expect_true(all(is.na(b[r > 1.01])))
  # these give coordinates beyond the edge of the map, from somewhere else
  b <- bin_from_grid(24, c(200, 100), c(-2, 2, -0.5, 0.5) * pi * R, "+proj=merc +R=6378137")
  inside <- abs(centres(c(200, 100), c(-2, 2, -0.5, 0.5))[, 1]) < 1
  expect_equal(!is.na(b), inside)
  b <- matrix(bin_from_grid(24, c(200, 100), c(-1.8e7, 1.8e7, -9e6, 9e6), "+proj=eqearth"),
              100, byrow = TRUE)
  expect_true(all(is.na(b[c(1, 100), ])))
  expect_false(anyNA(b[50, 10:190]))
})

test_that("invalid grids are errors", {
  expect_error(bin_from_grid(12, crs = "EPSG:3031"), "required with a crs")
  expect_error(bin_from_grid(12, extent = c(1, 0, 0, 1)), "invalid extent")
  expect_error(bin_from_grid(12, extent = 1:3), "invalid extent")
  expect_error(bin_from_grid(12, dimension = 5), "invalid dimension")
  expect_error(bin_from_grid(12, dimension = c(0, 5)), "invalid dimension")
  expect_error(grid_from_bin(c(1, 1), 1:2, 12), "duplicates")
  expect_error(grid_from_bin(1:2, 1, 12), "same length")
  expect_error(grid_from_bin(0, 1, 12), "invalid bin")
})
