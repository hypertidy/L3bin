test_that("L3bin grid has the expected structure", {
  nr <- 12
  g <- L3bin(nr)
  expect_equal(g$NUMROWS, nr)
  expect_length(g$latbin, nr)
  expect_length(g$numbin, nr)
  # rows are symmetric about the equator
  expect_equal(g$numbin, rev(g$numbin))
  expect_equal(g$latbin, -rev(g$latbin))
  # bin numbering is contiguous and 1-based
  expect_equal(g$basebin[1], 1)
  expect_equal(diff(g$basebin), g$numbin[-nr])
  expect_equal(g$totbins, sum(g$numbin))
})

test_that("known total bin count is reproduced", {
  # 2160 rows is the base SeaWiFS resolution
  expect_equal(L3bin(2160)$totbins, 5940422)
})

test_that("row_from_lat is 1-based from the south and clamps at the pole", {
  expect_equal(row_from_lat(c(-90, 90), 12), c(1, 12))
  expect_equal(row_from_lat(c(-0.1, 0.1), 12), c(6, 7))
})

test_that("bin centres round trip through bin_from_lonlat", {
  for (nr in c(6, 12, 24, 96)) {
    tot <- L3bin(nr)$totbins
    bins <- seq_len(tot)
    ll <- lonlat_from_bin(bins, nr)
    expect_equal(dim(ll), c(tot, 2L))
    expect_equal(bin_from_lonlat(ll[, 1], ll[, 2], nr), bins)
  }
})

test_that("bin_from_lonlat returns valid bins, including at the poles", {
  nr <- 24
  tot <- L3bin(nr)$totbins
  lon <- c(-179.9, 0, 147, 179.9, -179.9, -179.9)
  lat <- c(0, 0, -42, 10, -90, 90)
  b <- bin_from_lonlat(lon, lat, nr)
  expect_true(all(b >= 1 & b <= tot))
  # western edge of the first and last rows
  expect_equal(b[5], 1)
  expect_equal(b[6], L3bin(nr)$basebin[nr])
})

test_that("extent_from_bin bounds contain the bin centre", {
  nr <- 12
  bins <- seq_len(L3bin(nr)$totbins)
  ex <- extent_from_bin(bins, nr)
  ll <- lonlat_from_bin(bins, nr)
  expect_equal(colnames(ex), c("xmin", "xmax", "ymin", "ymax"))
  expect_true(all(ex[, "xmin"] < ll[, 1] & ll[, 1] < ex[, "xmax"]))
  expect_true(all(ex[, "ymin"] < ll[, 2] & ll[, 2] < ex[, "ymax"]))
  # extents tile the globe in latitude
  expect_equal(min(ex[, "ymin"]), -90)
  expect_equal(max(ex[, "ymax"]), 90)
})

test_that("crop_bins returns bins covering the extent", {
  nr <- 24
  g <- L3bin(nr)
  ext <- c(100, 110, -50, -45)
  cb <- crop_bins(g, ext)
  expect_true(all(cb >= 1 & cb <= g$totbins))
  expect_false(anyDuplicated(cb) > 0)
  # a point inside the extent falls in a returned bin
  expect_true(bin_from_lonlat(105, -47, nr) %in% cb)
  expect_error(crop_bins(g, c(100, 100, -50, -45)), "invalid extent")
  expect_error(crop_bins(g, c(100, 110, -45, -50)), "invalid extent")
})

test_that("lon = 180 stays in the last bin of its row", {
  for (nr in c(12, 96)) {
    g <- L3bin(nr)
    lat <- g$latbin
    expect_equal(bin_from_lonlat(rep(180, nr), lat, nr), g$basebin + g$numbin - 1)
    expect_equal(row_from_lat(lat, nr), seq_len(nr))
    # and the western seam is the first bin of the row
    expect_equal(bin_from_lonlat(rep(-180, nr), lat, nr), g$basebin)
  }
  # all returned bins are valid for a lon sweep including both seams
  tot <- L3bin(24)$totbins
  b <- bin_from_lonlat(rep(c(-180, 0, 180), each = 5), rep(c(-90, -45, 0, 45, 90), 3), 24)
  expect_true(all(b >= 1 & b <= tot))
})

test_that("crop_bins pads both ends of each row", {
  nr <- 24
  g <- L3bin(nr)
  cb <- crop_bins(g, c(100, 110, -50, -45))
  for (row in unique(findInterval(cb, g$basebin))) {
    b <- cb[findInterval(cb, g$basebin) == row]
    ends <- bin_from_lonlat(c(100, 110), rep(g$latbin[row], 2), nr)
    expect_equal(b, seq(ends[1] - 1, ends[2] + 1))
  }
})

test_that("crop_bins handles extents crossing the seam", {
  nr <- 24
  g <- L3bin(nr)
  cb <- crop_bins(g, c(170, -170, -90, 90))
  expect_false(is.unsorted(cb, strictly = TRUE))
  expect_true(all(bin_from_lonlat(rep(c(175, 180, -180, -175), each = nr),
                                  rep(g$latbin, 4), nr) %in% cb))
  expect_false(any(bin_from_lonlat(c(0, 0), c(-10, 10), nr) %in% cb))
  # the same bins as the two sides cropped separately
  expect_equal(cb, sort(union(crop_bins(g, c(170, 180, -90, 90)),
                              crop_bins(g, c(-180, -170, -90, 90)))))
  # everything
  expect_equal(crop_bins(g, c(-180, 180, -90, 90)), seq_len(g$totbins))
  expect_equal(crop_bins(g, c(1, -1, -90, 90)), seq_len(g$totbins))
})

test_that("crop_bins works for extents smaller than a bin", {
  g <- L3bin(24)
  for (lat in c(-89.9, -46, 0.1, 7.4, 89.8)) {
    cb <- crop_bins(g, c(10, 10.01, lat, lat + 0.01))
    expect_true(bin_from_lonlat(10.005, lat + 0.005, 24) %in% cb)
  }
})

test_that("longitudes wrap and latitudes clamp", {
  nr <- 24
  lon <- c(-175, -20, 0, 100, 175)
  for (shift in c(-720, -360, 360, 720)) {
    expect_equal(bin_from_lonlat(lon + shift, 10, nr), bin_from_lonlat(lon, 10, nr))
  }
  expect_equal(bin_from_lonlat(540, 10, nr), bin_from_lonlat(180, 10, nr))
  expect_equal(bin_from_lonlat(-540, 10, nr), bin_from_lonlat(-180, 10, nr))
  expect_equal(bin_from_lonlat(5, c(-120, 95), nr), bin_from_lonlat(5, c(-90, 90), nr))
  g <- L3bin(nr)
  expect_equal(crop_bins(g, c(170, 190, -50, -40)), crop_bins(g, c(170, -170, -50, -40)))
  expect_equal(crop_bins(g, c(0, 360, -90, 90)), seq_len(g$totbins))
})

test_that("lon and lat are recycled, and missing values propagate", {
  expect_equal(bin_from_lonlat(c(0, 180), 0, 12), bin_from_lonlat(c(0, 180), c(0, 0), 12))
  expect_equal(bin_from_lonlat(0, c(-10, 10), 12), bin_from_lonlat(c(0, 0), c(-10, 10), 12))
  expect_equal(bin_from_lonlat(numeric(), 0, 12), integer())
  expect_equal(is.na(bin_from_lonlat(c(NA, 1, 1), c(1, NA, 1), 12)), c(TRUE, TRUE, FALSE))
  expect_equal(is.na(lonlat_from_bin(c(1, NA), 12)[, "lon"]), c(FALSE, TRUE))
  expect_equal(is.na(extent_from_bin(c(1, NA), 12)[, "xmin"]), c(FALSE, TRUE))
})

test_that("invalid bins and NUMROWS are errors", {
  for (bad in list(0, -1, L3bin(12)$totbins + 1, 1.5)) {
    expect_error(lonlat_from_bin(bad, 12), "invalid bin")
    expect_error(extent_from_bin(bad, 12), "invalid bin")
  }
  for (bad in list(0, -1, 2.5, NA, "a", c(2, 3), Inf)) {
    expect_error(L3bin(bad), "invalid NUMROWS")
  }
})

test_that("grids with more bins than the largest integer work", {
  expect_lte(L3bin(41068)$totbins, .Machine$integer.max)
  expect_gt(L3bin(41069)$totbins, .Machine$integer.max)
  nr <- 43200
  bins <- c(1, 2^31 - 1, 2^31, 2.3e9, L3bin(nr)$totbins)
  ll <- lonlat_from_bin(bins, nr)
  expect_equal(bin_from_lonlat(ll[, 1], ll[, 2], nr), bins)
  ex <- extent_from_bin(bins, nr)
  expect_true(all(ex[, 1] < ll[, 1] & ll[, 1] < ex[, 2]))
  p <- parent_from_bin(bins, nr)
  expect_true(all(mapply(`%in%`, bins, children_from_bin(p, nr / 2))))
})

test_that("crop_bins includes every bin that overlaps the extent", {
  nr <- 24
  g <- L3bin(nr)
  ex <- extent_from_bin(seq_len(g$totbins), nr)
  for (e in list(c(100, 110, -50, -45), c(-20, 30, -60, -10), c(-3, 3, 70, 90),
                 c(10, 10.1, 7.4, 7.6))) {
    overlap <- which(ex[, 1] < e[2] & ex[, 2] > e[1] & ex[, 3] < e[4] & ex[, 4] > e[3])
    expect_true(all(overlap %in% crop_bins(g, e)))
  }
})

test_that("bins match the NASA reference code", {
  # values from the Perl code in inst/l3bins/l3bins.md
  lon <- c(147, -180, 180, 190, -190, 12.5)
  lat <- c(-42, -90, 90, 0, 0, 67.3)
  expect_equal(bin_from_lonlat(lon, lat, 180),
               c(7070, 1, 41252, 20637, 20977, 39687))
  expect_equal(bin_from_lonlat(lon, lat, 4320),
               c(3936835, 1, 23761676, 11881079, 11889239, 22842481))
})

test_that("infinite coordinates have no bin", {
  expect_equal(is.na(bin_from_lonlat(c(Inf, 0, -Inf, 0), c(0, Inf, 0, 0), 12)),
               c(TRUE, TRUE, TRUE, FALSE))
})
