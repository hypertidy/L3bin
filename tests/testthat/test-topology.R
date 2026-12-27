# neighbours by comparing every pair of extents, on a sphere
brute_neighbours <- function(nr, corners) {
  g <- L3bin(nr)
  row <- rep(seq_len(nr), g$numbin)
  ex <- extent_from_bin(seq_len(g$totbins), nr)
  eps <- 1e-7
  lapply(seq_len(g$totbins), function(b) {
    # width of the overlap in longitude, negative if separate
    lap <- pmax(-Inf, sapply(c(-360, 0, 360), function(d) {
      pmin(ex[, 2] + d, ex[b, 2]) - pmax(ex[, 1] + d, ex[b, 1])
    }))
    lap <- apply(matrix(lap, ncol = 3), 1, max)
    touch <- if (corners) lap > -eps else lap > eps
    which((abs(row - row[b]) == 1 & touch) |
            (row == row[b] & lap > -eps & seq_along(row) != b))
  })
}

test_that("neighbours match a brute force comparison of extents", {
  for (nr in c(2, 3, 6, 12, 20)) {
    bins <- seq_len(L3bin(nr)$totbins)
    for (corners in c(FALSE, TRUE)) {
      expect_equal(neighbours_from_bin(bins, nr, corners = corners),
                   brute_neighbours(nr, corners))
    }
  }
})

test_that("neighbours are symmetric, valid and exclude the bin itself", {
  nr <- 90
  tot <- L3bin(nr)$totbins
  for (corners in c(FALSE, TRUE)) {
    nb <- neighbours_from_bin(seq_len(tot), nr, corners = corners)
    from <- rep(seq_len(tot), lengths(nb))
    to <- unlist(nb)
    expect_true(all(to >= 1 & to <= tot))
    expect_false(any(from == to))
    expect_setequal(paste(from, to), paste(to, from))
  }
})

test_that("neighbours wrap at the seam and meet at the poles", {
  g <- L3bin(12)
  first <- g$basebin
  last <- g$basebin + g$numbin - 1
  expect_true(all(mapply(`%in%`, last, neighbours_from_bin(first, 12))))
  expect_true(all(mapply(`%in%`, first, neighbours_from_bin(last, 12))))
  expect_true(all(2:3 %in% neighbours_from_bin(1, 12)[[1]]))
})

test_that("parent contains the centre of each bin", {
  for (nr in c(12, 48, 180)) {
    for (f in 2:3) {
      bins <- seq_len(L3bin(nr)$totbins)
      p <- parent_from_bin(bins, nr, f)
      ll <- lonlat_from_bin(bins, nr)
      ex <- extent_from_bin(p, nr / f)
      eps <- 1e-9
      expect_true(all(ll[, 1] >= ex[, 1] - eps & ll[, 1] < ex[, 2] - eps))
      expect_true(all(ll[, 2] > ex[, 3] & ll[, 2] < ex[, 4]))
    }
  }
})

test_that("children are the inverse of parent", {
  for (nr in c(2, 12, 60)) {
    for (f in 1:4) {
      bins <- seq_len(L3bin(nr)$totbins)
      ch <- children_from_bin(bins, nr, f)
      expect_true(all(lengths(ch) > 0))
      # every bin in the finer grid is a child exactly once
      expect_equal(sort(unlist(ch)), seq_len(L3bin(nr * f)$totbins))
      expect_equal(parent_from_bin(unlist(ch), nr * f, f), rep(bins, lengths(ch)))
    }
  }
})

test_that("missing and invalid input is handled", {
  expect_equal(parent_from_bin(c(1, NA), 12), c(1L, NA))
  expect_equal(children_from_bin(c(NA, 1), 12)[[1]], NA_integer_)
  expect_equal(neighbours_from_bin(c(NA, 1), 12)[[1]], NA_integer_)
  expect_equal(neighbours_from_bin(NA, 12), list(NA_integer_))
  expect_length(neighbours_from_bin(integer(), 12), 0)
  expect_length(children_from_bin(integer(), 12), 0)
  tot <- L3bin(12)$totbins
  for (bad in list(0, tot + 1, 1.5)) {
    expect_error(neighbours_from_bin(bad, 12), "invalid bin")
    expect_error(parent_from_bin(bad, 12), "invalid bin")
    expect_error(children_from_bin(bad, 12), "invalid bin")
  }
  expect_error(parent_from_bin(1, 12, 5), "multiple of factor")
  expect_error(parent_from_bin(1, 12, 1.5), "invalid factor")
  expect_error(children_from_bin(1, 12, 0), "invalid factor")
})
