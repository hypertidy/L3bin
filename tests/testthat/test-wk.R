test_that("xy and rct have the same values as the matrix functions", {
  bins <- seq_len(L3bin(12)$totbins)
  xy <- xy_from_bin(bins, 12)
  rct <- rct_from_bin(bins, 12)
  expect_s3_class(xy, "wk_xy")
  expect_s3_class(rct, "wk_rct")
  ll <- lonlat_from_bin(bins, 12)
  ex <- extent_from_bin(bins, 12)
  expect_equal(unclass(xy)$x, ll[, "lon"], ignore_attr = TRUE)
  expect_equal(unclass(xy)$y, ll[, "lat"], ignore_attr = TRUE)
  for (nm in colnames(ex)) {
    expect_equal(unclass(rct)[[nm]], ex[, nm], ignore_attr = TRUE)
  }
})

test_that("polygons have the boundary of the bin", {
  bins <- seq_len(L3bin(12)$totbins)
  ex <- extent_from_bin(bins, 12)
  for (tol in list(NULL, 50000, 1000)) {
    p <- polygon_from_bin(bins, 12, tolerance = tol)
    expect_s3_class(p, "wk_wkb")
    expect_length(p, length(bins))
    expect_equal(as.data.frame(unclass(wk::wk_envelope(p))[c("xmin", "xmax", "ymin", "ymax")]),
                 as.data.frame(ex))
    # anticlockwise, with the area of the rectangle
    xy <- wk::wk_coords(p)
    area <- sapply(split(xy, xy$feature_id), function(d) {
      i <- seq_len(nrow(d) - 1)
      sum(d$x[i] * d$y[i + 1] - d$x[i + 1] * d$y[i]) / 2
    })
    expect_equal(as.vector(area), as.vector((ex[, 2] - ex[, 1]) * (ex[, 4] - ex[, 3])))
  }
  expect_true(all(table(wk::wk_coords(polygon_from_bin(bins, 12))$feature_id) == 5))
})

test_that("great circles along the parallels are within tolerance", {
  # distance in metres from the parallel to the middle of a great circle, by
  # averaging the ends as unit vectors
  departure <- function(lat, width) {
    lat <- lat * pi / 180
    half <- width * pi / 360
    mid <- atan2(sin(lat), cos(lat) * cos(half))
    abs(mid - lat) * 6371008
  }
  for (nr in c(12, 96, 2160)) {
    g <- L3bin(nr)
    ex <- extent_from_bin(g$basebin, nr)
    width <- ex[, "xmax"] - ex[, "xmin"]
    for (tol in c(10, 1000, 50000)) {
      for (edge in c("ymin", "ymax")) {
        n <- .parallel_segments(ex[, edge], width, tol)
        expect_true(all(departure(ex[, edge], width / n) <= tol * (1 + 1e-6)))
        # and no more segments than needed
        more <- n > 1
        expect_true(all(departure(ex[more, edge], width[more] / (n[more] - 1)) > tol * (1 - 1e-6)))
      }
    }
  }
})

test_that("geometry vectors have a crs, and keep length and missing values", {
  for (f in list(xy_from_bin, rct_from_bin, polygon_from_bin)) {
    g <- f(c(1, NA, 50, 50), 12)
    expect_length(g, 4)
    expect_equal(is.na(g), c(FALSE, TRUE, FALSE, FALSE))
    expect_equal(wk::wk_crs(g), wk::wk_crs_longlat())
    expect_length(f(integer(), 12), 0)
    expect_equal(is.na(f(NA, 12)), TRUE)
    expect_error(f(0, 12), "invalid bin")
  }
  for (bad in list(0, -1, NA, "a", 1:2, Inf)) {
    expect_error(polygon_from_bin(1, 12, tolerance = bad), "invalid tolerance")
  }
})
