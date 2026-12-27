#' Bin statistics that can be combined
#'
#' Summarize values in bins as sums, which can be combined later over time,
#' between files, or to a coarser grid, without going back to the original data.
#'
#' `bin_stats()` stores the number of values in each bin, and the sums of the
#' weights, the values, and the squares of the values. `combine_stats()` adds
#' these up for each bin. Combining the statistics for parts of a data set gives
#' the same result as `bin_stats()` on all of it, up to rounding error, in any
#' order or grouping.
#'
#' Statistics for each bin are then arithmetic on the columns:
#'   - mean `sumwx / sumw`
#'   - variance `sumwx2 / sumw - (sumwx / sumw)^2`, which can be very slightly
#'     negative from rounding error when the values are nearly equal
#'   - without weights, the sample variance as given by [stats::var()] is that variance
#'     multiplied by `n / (n - 1)`
#'
#' Means and variances themselves can't be combined correctly, so keep the sums.
#'
#' Combine only statistics from the same grid. To aggregate to a coarser grid
#' replace the bin numbers using [parent_from_bin()] and then use
#' `combine_stats()`, see the examples.
#'
#' NASA Level 3 bin files store the same kind of sums. Their bin number, nobs,
#' weights, sum, and sum squared are the columns `bin`, `n`, `sumw`, `sumwx`, and
#' `sumwx2`.
#' @param bin bin number of each value, from [bin_from_lonlat()]
#' @param value numeric vector of values, the same length as `bin`
#' @param weight weight for each value, zero or more, a single number or the same
#'   length as `bin`
#' @param ... data frames from `bin_stats()` or `combine_stats()`, or lists of
#'   them
#' @return data frame with a row for each bin that has values, in increasing order
#'   of bin, and columns
#'   - `bin` bin number
#'   - `n` number of values
#'   - `sumw` sum of weights
#'   - `sumwx` sum of weight * value
#'   - `sumwx2` sum of weight * value^2
#'
#'   Values are ignored where `bin` is missing, or `value` or `weight` isn't
#'   finite. Any other columns given to `combine_stats()` are dropped.
#' @export
#' @examples
#' lon <- runif(1000, 140, 150)
#' lat <- runif(1000, -50, -40)
#' bin <- bin_from_lonlat(lon, lat, 48)
#' day1 <- bin_stats(bin, rnorm(1000, 10))
#' day2 <- bin_stats(bin, rnorm(1000, 12))
#'
#' both <- combine_stats(day1, day2)
#' both$mean <- both$sumwx / both$sumw
#' head(both)
#'
#' ## aggregate to 24 rows
#' both$bin <- parent_from_bin(both$bin, 48)
#' combine_stats(both)
bin_stats <- function(bin, value, weight = 1) {
  if (!is.numeric(value) && !is.logical(value)) stop("invalid value, must be numeric")
  if (length(value) != length(bin)) stop("bin and value must be the same length")
  if (!is.numeric(weight) || !length(weight) %in% c(1L, length(bin))) {
    stop("invalid weight, must be numeric and a single value or the same length as bin")
  }
  if (any(weight < 0, na.rm = TRUE)) stop("invalid weight, must not be negative")
  .check_bin_number(bin)

  value <- as.double(value)
  weight <- rep_len(as.double(weight), length(bin))
  ok <- !is.na(bin) & is.finite(value) & is.finite(weight)
  value <- value[ok]
  weight <- weight[ok]
  .sum_by_bin(bin[ok], cbind(n = rep(1, length(value)), sumw = weight,
                             sumwx = weight * value, sumwx2 = weight * value^2))
}

#' @rdname bin_stats
#' @export
combine_stats <- function(...) {
  x <- list(...)
  is_list <- vapply(x, function(d) is.list(d) && !is.data.frame(d), logical(1))
  x <- c(x[!is_list], unlist(x[is_list], recursive = FALSE))
  cols <- c("n", "sumw", "sumwx", "sumwx2")
  for (d in x) {
    if (!is.data.frame(d) || !all(c("bin", cols) %in% names(d))) {
      stop("inputs must be data frames with columns ",
           paste(c("bin", cols), collapse = ", "))
    }
    .check_bin_number(d$bin)
    if (anyNA(d$bin)) stop("invalid bin, must not be missing")
  }
  bin <- unlist(lapply(x, function(d) as.vector(d$bin)))
  sums <- lapply(x, function(d) {
    vapply(cols, function(col) as.double(d[[col]]), double(nrow(d)))
  })
  sums <- do.call(rbind, lapply(sums, matrix, ncol = length(cols)))
  if (is.null(sums)) sums <- matrix(double(), 0, length(cols))
  colnames(sums) <- cols
  .sum_by_bin(if (is.null(bin)) integer() else bin, sums)
}

## the grid isn't known, so only check for numbers that could be a bin
.check_bin_number <- function(bin) {
  if (!is.numeric(bin) && !all(is.na(bin)) ||
      any(bin < 1 | bin != trunc(bin), na.rm = TRUE)) {
    stop("invalid bin, must be positive whole numbers")
  }
}

## data frame of the sums of each column of x for each bin, in order of bin
.sum_by_bin <- function(bin, x) {
  if (length(bin) < 1) return(data.frame(bin = as.integer(bin), x))
  ## rowsum() uses this same order
  out <- rowsum(x, bin, reorder = TRUE)
  rownames(out) <- NULL
  data.frame(bin = sort(unique(bin)), out)
}
