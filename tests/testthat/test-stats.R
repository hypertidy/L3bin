set.seed(42)
n <- 5000
nr <- 24
bin <- bin_from_lonlat(runif(n, -180, 180), runif(n, -90, 90), nr)
value <- rnorm(n, 15, 3)
weight <- runif(n)

test_that("bin_stats matches direct calculation", {
  s <- bin_stats(bin, value, weight)
  expect_named(s, c("bin", "n", "sumw", "sumwx", "sumwx2"))
  expect_equal(s$bin, sort(unique(bin)))
  expect_equal(s$n, as.vector(table(bin)))
  expect_equal(s$sumw, as.vector(tapply(weight, bin, sum)))
  expect_equal(s$sumwx / s$sumw,
               as.vector(sapply(split(seq_len(n), bin), function(i) weighted.mean(value[i], weight[i]))))
  expect_equal(s$sumwx2, as.vector(tapply(weight * value^2, bin, sum)))
})

test_that("the documented variances are right", {
  s <- bin_stats(bin, value)
  expect_equal(s$sumw, s$n)
  v <- s$sumwx2 / s$sumw - (s$sumwx / s$sumw)^2
  many <- s$n > 1
  expect_equal((v * s$n / (s$n - 1))[many], as.vector(tapply(value, bin, var))[many])
})

test_that("combining parts is the same as doing it all at once", {
  all <- bin_stats(bin, value, weight)
  part <- sample(4, n, replace = TRUE)
  s <- lapply(1:4, function(i) bin_stats(bin[part == i], value[part == i], weight[part == i]))
  expect_equal(combine_stats(s), all)
  expect_equal(combine_stats(s[[3]], s[[1]], s[[4]], s[[2]]), all)
  expect_equal(combine_stats(combine_stats(s[1:2]), s[3:4]), all)
  expect_equal(combine_stats(all), all)
})

test_that("statistics aggregate to a coarser grid", {
  s <- bin_stats(bin, value, weight)
  s$bin <- parent_from_bin(s$bin, nr)
  expect_equal(combine_stats(s), bin_stats(parent_from_bin(bin, nr), value, weight))
})

test_that("missing values are ignored", {
  s <- bin_stats(c(1, 1, NA, 2, 3, 3, 4), c(5, NA, 1, Inf, NaN, 7, 1), c(1, 1, 1, 1, 1, 2, NA))
  expect_equal(s, data.frame(bin = c(1, 3), n = 1, sumw = c(1, 2),
                             sumwx = c(5, 14), sumwx2 = c(25, 98)))
  # integers and large values don't overflow
  expect_equal(bin_stats(c(1L, 1L), c(2e9L, 2e9L))$sumwx2, 8e18)
})

test_that("empty input gives no rows, and can be combined", {
  s <- bin_stats(bin, value)
  for (e in list(bin_stats(integer(), numeric()), bin_stats(NA, 1), combine_stats(),
                 combine_stats(list()))) {
    expect_equal(nrow(e), 0)
    expect_named(e, names(s))
    expect_equal(combine_stats(e, s), s)
  }
})

test_that("bins beyond the largest integer are kept", {
  b <- c(2376170532, 2376170531, 2376170532)
  s <- combine_stats(bin_stats(b, 1:3), bin_stats(5L, 1))
  expect_equal(s$bin, c(5, 2376170531, 2376170532))
  expect_equal(s$sumwx, c(1, 2, 4))
})

test_that("one row and extra columns are combined", {
  s <- bin_stats(c(1, 2), c(3, 4))
  s$mean <- s$sumwx / s$sumw
  expect_equal(combine_stats(s[1, ], s[2, ]), bin_stats(c(1, 2), c(3, 4)))
})

test_that("invalid input is an error", {
  expect_error(bin_stats(1:2, 1), "same length")
  expect_error(bin_stats(1, "a"), "invalid value")
  expect_error(bin_stats(1:3, 1:3, 1:2), "invalid weight")
  expect_error(bin_stats(1, 1, -1), "must not be negative")
  expect_error(bin_stats(0, 1), "invalid bin")
  expect_error(bin_stats("1", 1), "invalid bin")
  expect_error(combine_stats(data.frame(bin = 1)), "columns")
  expect_error(combine_stats(1), "columns")
  s <- bin_stats(1, 1)
  s$bin <- NA
  expect_error(combine_stats(s), "invalid bin")
})
