#' Bins on a regular grid
#'
#' Find the bin at the centre of each pixel of a regular grid (a raster), or
#' create the grid of values from values in bins.
#'
#' Each pixel gets the bin that contains its centre, there is no interpolation or
#' averaging. Pixels smaller than the bins repeat values, and pixels larger than
#' the bins miss some bins out. To make a coarse grid, first aggregate the bins
#' with [combine_stats()] and [parent_from_bin()].
#'
#' The default grid is global in longitude and latitude, with two columns for
#' every row of bins, as used for NASA's Standard Mapped Images. At the equator
#' its pixels are the same as the bins.
#'
#' `bin_from_grid()` depends only on the grids, so for many sets of values on the
#' same grid run it once and look up each set with [match()], which is what
#' `grid_from_bin()` does, see the examples.
#'
#' With a `crs` the PROJ package is used to find the longitude and latitude of
#' each pixel. Pixels that aren't on the globe are missing, including those where
#' the projection repeats or folds back on itself.
#' @param NUMROWS number of rows of bins
#' @param dimension number of columns and rows of pixels, `c(ncol, nrow)`. By
#'   default the pixels are `180 / NUMROWS` degrees, or as near as fits the extent
#' @param extent outer edges of the grid `c(xmin, xmax, ymin, ymax)`, in the units
#'   of `crs`. In longitude and latitude `xmax` may be more than 180, such as
#'   `c(0, 360, -90, 90)`
#' @param crs map projection of the grid, anything understood by PROJ, or `NULL`
#'   for longitude and latitude. `dimension` and `extent` are required with a `crs`
#' @param bin bin number of each value, without duplicates
#' @param value vector of values, the same length as `bin`
#' @return `bin_from_grid()` returns a vector of bin numbers, one for each pixel by
#'   row from the top left, `NA` for pixels that aren't on the globe.
#'
#'   `grid_from_bin()` returns a matrix of values, with the northern (top) row
#'   first, and attributes `extent` and `crs`. Pixels in bins that have no value
#'   are `NA`.
#' @seealso [bin_stats()] to create values in bins
#' @export
#' @examples
#' ## each bin's own number
#' bin <- 1:L3bin(24)$totbins
#' m <- grid_from_bin(bin, bin %% 7, 24, dimension = c(360, 180))
#' ex <- attr(m, "extent")
#' plot(ex[1:2], ex[3:4], type = "n", asp = 1, xlab = "", ylab = "")
#' rasterImage(as.raster(m / 6), ex[1], ex[3], ex[2], ex[4], interpolate = FALSE)
#'
#' ## the lookup can be used again for other values
#' idx <- match(bin_from_grid(24, dimension = c(360, 180)), bin)
#' m2 <- matrix((bin %% 5)[idx], 180, byrow = TRUE)
#'
#' if (requireNamespace("PROJ", quietly = TRUE)) {
#'   ex <- c(-1, 1, -1, 1) * 6e6
#'   m <- grid_from_bin(bin, bin %% 7, 24, dimension = c(200, 200), extent = ex,
#'                      crs = "+proj=laea +lat_0=-90")
#' }
bin_from_grid <- function(NUMROWS, dimension = NULL, extent = NULL, crs = NULL) {
  bins <- L3bin(NUMROWS)
  spec <- .grid_spec(NUMROWS, dimension, extent, crs)
  nc <- spec$dimension[1L]
  nr <- spec$dimension[2L]
  ex <- spec$extent
  x <- ex[1L] + (seq_len(nc) - 0.5) * (ex[2L] - ex[1L]) / nc
  y <- ex[4L] - (seq_len(nr) - 0.5) * (ex[4L] - ex[3L]) / nr

  out <- .as_bin(rep(NA_real_, nc * nr), bins)
  ## blocks of rows of about a million pixels, to limit memory use
  size <- max(1, 1e6 %/% nc)
  for (first in seq(1, nr, by = size)) {
    rows <- seq(first, min(first + size - 1, nr))
    lon <- rep(x, length(rows))
    lat <- rep(y[rows], each = nc)
    if (is.null(crs)) {
      lat[abs(lat) > 90] <- NA
    } else {
      ll <- .lonlat_from_xy(lon, lat, crs, spec)
      lon <- ll[, 1L]
      lat <- ll[, 2L]
    }
    out[(first - 1) * nc + seq_along(lon)] <- .find_bin(lon, lat, bins)
  }
  out
}

#' @rdname bin_from_grid
#' @export
grid_from_bin <- function(bin, value, NUMROWS, dimension = NULL, extent = NULL, crs = NULL) {
  .check_bin(bin, L3bin(NUMROWS))
  if (length(value) != length(bin)) stop("bin and value must be the same length")
  if (anyDuplicated(bin[!is.na(bin)])) {
    stop("bin has duplicates, use combine_stats() for one value in each bin")
  }
  spec <- .grid_spec(NUMROWS, dimension, extent, crs)
  pixel <- bin_from_grid(NUMROWS, spec$dimension, spec$extent, crs)
  idx <- match(pixel, bin, incomparables = NA)
  out <- matrix(value[idx], spec$dimension[2L], spec$dimension[1L], byrow = TRUE)
  attr(out, "extent") <- spec$extent
  attr(out, "crs") <- if (is.null(crs)) wk::wk_crs_longlat() else crs
  out
}

## complete and check the dimension and extent
.grid_spec <- function(NUMROWS, dimension, extent, crs) {
  if (!is.null(crs) && (is.null(dimension) || is.null(extent))) {
    stop("dimension and extent are required with a crs")
  }
  if (is.null(extent)) extent <- c(-180, 180, -90, 90)
  if (!is.numeric(extent) || length(extent) != 4L || !all(is.finite(extent)) ||
      extent[1L] >= extent[2L] || extent[3L] >= extent[4L]) {
    stop("invalid extent, must be c(xmin, xmax, ymin, ymax)")
  }
  extent <- as.double(extent)
  if (is.null(dimension)) {
    dimension <- pmax(1, round(c(extent[2L] - extent[1L], extent[4L] - extent[3L]) *
                                 NUMROWS / 180))
  }
  if (!is.numeric(dimension) || length(dimension) != 2L || !all(is.finite(dimension)) ||
      any(dimension < 1 | dimension != trunc(dimension))) {
    stop("invalid dimension, must be c(ncol, nrow)")
  }
  list(dimension = as.double(dimension), extent = extent)
}

## longitude and latitude of projected coordinates, NA where they aren't on the map
.lonlat_from_xy <- function(x, y, crs, spec) {
  if (!requireNamespace("PROJ", quietly = TRUE)) {
    stop("the PROJ package is required to use a crs")
  }
  ll <- PROJ::proj_trans(cbind(x, y, deparse.level = 0), "OGC:CRS84", source = crs)
  ## outside the map some projections give the coordinates of a different place, so
  ## check that they lead back to the same pixel
  xy <- PROJ::proj_trans(ll, crs, source = "OGC:CRS84")
  dx <- (spec$extent[2L] - spec$extent[1L]) / spec$dimension[1L]
  dy <- (spec$extent[4L] - spec$extent[3L]) / spec$dimension[2L]
  ok <- is.finite(ll[, 1L]) & is.finite(ll[, 2L]) &
    is.finite(xy[, 1L]) & is.finite(xy[, 2L]) &
    abs(xy[, 1L] - x) < dx / 2 & abs(xy[, 2L] - y) < dy / 2
  ll[!ok, ] <- NA
  ll
}
