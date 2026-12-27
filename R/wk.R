#' Bins as geometry vectors
#'
#' Create wk geometry vectors from bin number: centre points, rectangles, or
#' polygons.
#'
#' The wk package provides lightweight geometry vectors that other packages
#' understand, so the result can be converted with for example
#' `sf::st_as_sfc()`. All have the longitude latitude coordinate reference system
#' [wk::wk_crs_longlat()].
#'
#' `rct_from_bin()` is the most compact way to store bin boundaries.
#'
#' The north and south edges of a bin are parallels of latitude, but tools that
#' work on the sphere, such as s2 and bigcurve, read the edge between two points
#' as a great circle. For the wide bins near the poles these are very different.
#' Set `tolerance` in `polygon_from_bin()` to add points along the parallels, only
#' as many as needed for great circles between them to stay that close to the
#' parallel. The east and west edges are meridians, which are great circles
#' already.
#'
#' To reproject bins, use `tolerance` and then `bigcurve::densify()`, which adds
#' the points needed for a particular map projection. The transformation can be
#' done with [wk::wk_transform()] and `PROJ::proj_trans_create()`.
#' @param bin bin number
#' @param NUMROWS number of rows in the grid
#' @param tolerance largest distance in metres allowed between a parallel and the
#'   great circles that follow it, or `NULL` for only the four corners
#' @return vector the same length as `bin`, missing where `bin` is missing
#'   - `xy_from_bin()` a [wk::xy()] vector of bin centres
#'   - `rct_from_bin()` a [wk::rct()] vector of bin boundaries
#'   - `polygon_from_bin()` a [wk::wkb()] vector of polygons
#' @seealso [lonlat_from_bin()] and [extent_from_bin()] for the same values in a
#'   matrix
#' @export
#' @examples
#' xy_from_bin(1:3, 12)
#' rct_from_bin(1:3, 12)
#'
#' bins <- crop_bins(L3bin(24), c(100, 180, -90, -20))
#' plot(rct_from_bin(bins, 24))
#' plot(xy_from_bin(bins, 24), add = TRUE, pch = "+")
#'
#' polygon_from_bin(4, 12)
#' polygon_from_bin(4, 12, tolerance = 50000)
xy_from_bin <- function(bin, NUMROWS) {
  ll <- lonlat_from_bin(bin, NUMROWS)
  wk::xy(ll[, "lon"], ll[, "lat"], crs = wk::wk_crs_longlat())
}

#' @rdname xy_from_bin
#' @export
rct_from_bin <- function(bin, NUMROWS) {
  ex <- extent_from_bin(bin, NUMROWS)
  wk::rct(ex[, "xmin"], ex[, "ymin"], ex[, "xmax"], ex[, "ymax"],
          crs = wk::wk_crs_longlat())
}

#' @rdname xy_from_bin
#' @export
polygon_from_bin <- function(bin, NUMROWS, tolerance = NULL) {
  if (!is.null(tolerance) && (!is.numeric(tolerance) || length(tolerance) != 1L ||
                              !is.finite(tolerance) || tolerance <= 0)) {
    stop("invalid tolerance, must be a single positive number or NULL")
  }
  ex <- extent_from_bin(bin, NUMROWS)
  out <- wk::wkb(rep(list(NULL), length(bin)), crs = wk::wk_crs_longlat())
  ok <- which(!is.na(bin))
  if (length(ok) < 1) return(out)

  xmin <- ex[ok, "xmin"]
  xmax <- ex[ok, "xmax"]
  south <- .parallel_segments(ex[ok, "ymin"], xmax - xmin, tolerance)
  north <- .parallel_segments(ex[ok, "ymax"], xmax - xmin, tolerance)

  ## anticlockwise, the southern edge from the west then the northern edge from
  ## the east, wk_polygon() closes the ring
  n <- south + north + 2
  index <- rep(seq_along(ok), n)
  i <- sequence(n) - 1
  is_south <- i <= south[index]
  x <- ifelse(is_south, i / south[index],
              1 - (i - south[index] - 1) / north[index])
  ## weighted so that corners are exactly the bin boundaries
  lon <- xmin[index] * (1 - x) + xmax[index] * x
  lat <- ifelse(is_south, ex[ok, "ymin"][index], ex[ok, "ymax"][index])
  out[ok] <- wk::as_wkb(wk::wk_polygon(
    wk::xy(lon, lat, crs = wk::wk_crs_longlat()), feature_id = index))
  out
}

## number of great circle segments needed to follow a parallel of the given width
## (degrees) to within tolerance (metres)
.parallel_segments <- function(lat, width, tolerance) {
  if (is.null(tolerance)) return(rep(1, length(lat)))
  lat <- abs(lat) * pi / 180
  ## a great circle between points on a parallel is furthest from it midway, at
  ## latitude atan(tan(lat) / cos(half width))
  furthest <- lat + tolerance / 6371008
  ## anywhere up to the pole is within tolerance
  half <- acos(ifelse(furthest < pi / 2, tan(lat) / tan(furthest), 0))
  pmax(ceiling(width * pi / 360 / half), 1)
}
