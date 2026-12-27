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
#' Bins in adjacent rows don't line up, so a bin edge along a parallel usually has
#' corners of other bins part way along it. With `nodes = TRUE` those are included
#' in the polygon. Bins then share whole edges with their neighbours, with exactly
#' the same coordinates (also when `tolerance` is used), as needed for topology
#' tools such as wkpool. The seam at longitude 180 is still two separate edges, at
#' -180 and 180.
#'
#' To reproject bins, use `tolerance` and then `bigcurve::densify()`, which adds
#' the points needed for a particular map projection. The transformation can be
#' done with [wk::wk_transform()] and `PROJ::proj_trans_create()`.
#' @param bin bin number
#' @param NUMROWS number of rows in the grid
#' @param tolerance largest distance in metres allowed between a parallel and the
#'   great circles that follow it, or `NULL` to not add points
#' @param nodes include the corners of bins in the adjacent rows?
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
#' polygon_from_bin(4, 12, nodes = TRUE)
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
polygon_from_bin <- function(bin, NUMROWS, tolerance = NULL, nodes = FALSE) {
  if (!is.null(tolerance) && (!is.numeric(tolerance) || length(tolerance) != 1L ||
                              !is.finite(tolerance) || tolerance <= 0)) {
    stop("invalid tolerance, must be a single positive number or NULL")
  }
  grid <- L3bin(NUMROWS)
  .check_bin(bin, grid)
  out <- wk::wkb(rep(list(NULL), length(bin)), crs = wk::wk_crs_longlat())
  ok <- which(!is.na(bin))
  if (length(ok) < 1) return(out)

  ## anticlockwise, the southern edge from the west then the northern edge from
  ## the east, wk_polygon() closes the ring
  south <- .parallel_edge(bin[ok], grid, -1, tolerance, nodes)
  north <- .parallel_edge(bin[ok], grid, 1, tolerance, nodes)
  north <- lapply(north, rev)
  index <- c(south$index, north$index)
  o <- order(index)
  out[ok] <- wk::as_wkb(wk::wk_polygon(
    wk::xy(c(south$lon, north$lon)[o], c(south$lat, north$lat)[o],
           crs = wk::wk_crs_longlat()),
    feature_id = index[o]))
  out
}

## points from west to east along the southern (side = -1) or northern (side = 1)
## edge of each bin, with the index of the bin
.parallel_edge <- function(bin, grid, side, tolerance, nodes) {
  row <- findInterval(bin, grid$basebin)
  P <- grid$numbin[row]
  i <- bin - grid$basebin[row]
  index <- rep(seq_along(bin), 2)
  lon <- c(.edge_lon(i, P), .edge_lon(i + 1, P))

  if (nodes) {
    k <- which(row + side >= 1 & row + side <= grid$NUMROWS)
    C <- grid$numbin[row[k] + side]
    ## edges of the adjacent row strictly between those of the bin
    s <- .seq_ranges((i[k] * C) %/% P[k] + 1,
                     .ceiling_div((i[k] + 1) * C, P[k]) - 1)
    index <- c(index, k[s$index])
    lon <- c(lon, .edge_lon(s$value, C[s$index]))
    o <- order(index, lon)
    index <- index[o]
    lon <- lon[o]
  } else {
    o <- order(index)
    index <- index[o]
    lon <- lon[o]
  }
  lat <- .edge_lat(row + (side - 1) / 2, grid$NUMROWS)[index]

  if (!is.null(tolerance)) {
    ## divide each piece only by its own ends, so that it's the same for the bins
    ## on both sides
    last <- c(diff(index) != 0, TRUE)
    to <- c(lon[-1L], NA)
    to[last] <- lon[last]
    n <- .parallel_segments(lat, to - lon, tolerance)
    s <- rep(seq_along(lon), n)
    x <- (sequence(n) - 1) / n[s]
    lon <- lon[s] * (1 - x) + to[s] * x
    index <- index[s]
    lat <- lat[s]
  }
  list(index = index, lon = lon, lat = lat)
}

## number of great circle segments needed to follow a parallel of the given width
## (degrees) to within tolerance (metres)
.parallel_segments <- function(lat, width, tolerance) {
  lat <- abs(lat) * pi / 180
  ## a great circle between points on a parallel is furthest from it midway, at
  ## latitude atan(tan(lat) / cos(half width))
  furthest <- lat + tolerance / 6371008
  ## anywhere up to the pole is within tolerance
  half <- acos(ifelse(furthest < pi / 2, tan(lat) / tan(furthest), 0))
  pmax(ceiling(width * pi / 360 / half), 1)
}
