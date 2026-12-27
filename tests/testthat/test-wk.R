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

# every edge as text that identifies the exact coordinates, in either direction
edges <- function(p) {
  xy <- wk::wk_coords(p)
  pt <- sprintf("%a %a", xy$x, xy$y)
  i <- which(diff(xy$feature_id) == 0)
  data.frame(bin = xy$feature_id[i], x0 = xy$x[i], x1 = xy$x[i + 1],
             y0 = xy$y[i], y1 = xy$y[i + 1],
             key = paste(pmin(pt[i], pt[i + 1]), pmax(pt[i], pt[i + 1])))
}

test_that("nodes give edges that are shared exactly", {
  for (nr in c(3, 12, 50)) {
    tot <- L3bin(nr)$totbins
    for (tol in list(NULL, 10000)) {
      e <- edges(polygon_from_bin(seq_len(tot), nr, tolerance = tol, nodes = TRUE))
      outer <- (abs(e$y0) == 90 & e$y0 == e$y1) | (abs(e$x0) == 180 & e$x0 == e$x1)
      n <- table(e$key)[e$key]
      # all are shared by two bins, except at the seam and the poles
      expect_true(all(n[!outer] == 2))
      expect_true(all(n[outer] == 1))

      # and those are the neighbours, other than across the seam
      pairs <- split(e$bin[!outer], e$key[!outer])
      pairs <- unique(do.call(rbind, c(pairs, lapply(pairs, rev))))
      nb <- neighbours_from_bin(seq_len(tot), nr)
      nb <- cbind(rep(seq_len(tot), lengths(nb)), unlist(nb))
      g <- L3bin(nr)
      seam <- function(a, b) a %in% g$basebin & b == a + g$numbin[match(a, g$basebin)] - 1
      nb <- nb[!(seam(nb[, 1], nb[, 2]) | seam(nb[, 2], nb[, 1])), ]
      expect_setequal(paste(pairs[, 1], pairs[, 2]), paste(nb[, 1], nb[, 2]))
    }
  }
})

test_that("nodes don't change the shape of a bin, or depend on the others given", {
  bins <- c(4, 50, 184, 100)
  p <- polygon_from_bin(bins, 12)
  n <- polygon_from_bin(bins, 12, nodes = TRUE)
  expect_equal(wk::wk_envelope(n), wk::wk_envelope(p))
  expect_true(all(table(wk::wk_coords(n)$feature_id) >= table(wk::wk_coords(p)$feature_id)))
  expect_equal(n[2], polygon_from_bin(50, 12, nodes = TRUE))
  expect_equal(is.na(polygon_from_bin(c(1, NA), 12, nodes = TRUE)), c(FALSE, TRUE))
})
