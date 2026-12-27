#' Crop L3 init object with an extent
#'
#' Crop L3 list, returns bins that fall within the extent.
#'
#' The result covers the extent and is padded by up to one row to the north and
#' south, and by one bin at each end of every row, without padding across the
#' seam at longitude 180.
#'
#' If `xmin` is greater than `xmax` the extent crosses the seam, so
#' `c(170, -170, -50, -40)` is the 20 degree wide region centred on longitude
#' 180. Longitudes outside `[-180, 180]` are wrapped, so `c(170, 190, -50, -40)`
#' is the same region.
#'
#' This function previously lived in sosoc/croc where it is called crop_init
#' @param x L3bin object
#' @param extent vector of 'c(xmin, xmax, ymin, ymax)'
#' @return vector of bin numbers, in increasing order
#' @examples
#' init <- L3bin(24)
#' crop_bins(init, c(100, 110, -50, -45))
#' ## crossing the seam
#' crop_bins(init, c(170, -170, -50, -45))
#' @export
crop_bins <- function(x, extent) {
  if (length(extent) != 4L || anyNA(extent) ||
      extent[1L] == extent[2L] || extent[3L] >= extent[4L]) {
    stop("invalid extent, must be c(xmin, xmax, ymin, ymax)")
  }
  ## rows with centres in the extent, and one more either side
  south <- max(sum(x$latbin < extent[3L]), 1)
  north <- min(sum(x$latbin <= extent[4L]) + 1, x$NUMROWS)
  row <- seq(south, north)
  numbin <- x$numbin[row]

  lon <- extent[1:2]
  lon <- if (lon[2L] - lon[1L] >= 360) c(-180, 180) else .wrap_lon(lon)
  ## 0-based columns, lon = 180 is in the last bin of its row
  first <- pmax(pmin(floor((lon[1L] + 180) * numbin / 360), numbin - 1) - 1, 0)
  last <- pmin(floor((lon[2L] + 180) * numbin / 360) + 1, numbin - 1)

  if (lon[1L] < lon[2L]) {
    col <- .seq_ranges(first, last)
  } else {
    ## crosses the seam: the start of the row to xmax, and xmin to the end,
    ## or the whole row if those meet
    meet <- first <= last + 1
    col <- .seq_ranges(c(rep(0, length(row)), first[!meet]),
                       c(ifelse(meet, numbin - 1, last), numbin[!meet] - 1))
    row <- c(row, row[!meet])
  }
  sort(.as_bin(x$basebin[row[col$index]] + col$value, x))
}


#' Latitude to row
#'
#' Row is 1-based, and starts at the southern-most row. Latitudes outside
#' `[-90, 90]` are clamped to that range.
#'
#' This function previously lived in sosoc/croc where it is called .lat2row.
#'
#' @param lat latitude
#' @param NUMROWS number of rows in the grid
#'
#' @return vector of row numbers
#' @export
#' @examples
#' row_from_lat(-42, 1024)
#' row_from_lat(c(-90, 0, 90), 1024)
row_from_lat <- function(lat, NUMROWS) {
  .check_numrows(NUMROWS)
  lat <- pmin(pmax(lat, -90), 90)
  row <- trunc((90 + lat) * NUMROWS / 180)
  pmin(row, NUMROWS - 1) + 1
}


#' Generate bin number from longitude latitude.
#'
#' Bin number from longitude and latitude for a given grid with NUMROWS unique latitudes.
#'
#' Longitudes outside `[-180, 180]` are wrapped, and latitudes outside `[-90, 90]`
#' are clamped, as in the NASA reference code. Longitude 180 belongs to the last
#' bin of its row, and -180 to the first. `lon` and `lat` are recycled to the
#' same length.
#'
#' This function previously lived in sosoc/croc where it is called lonlat2bin
#' @param lon longitude
#' @param lat latitude
#' @param NUMROWS number of rows in the grid
#'
#' @return vector of bin numbers, integer unless the grid has too many bins (see
#'   [L3bin()]), and `NA` where `lon` or `lat` is missing or infinite
#' @export
#' @examples
#' bin_from_lonlat(147, -42, 1024)
#' bin_from_lonlat(c(0, 0, 0), c(-90, 0, 90), 1024)
bin_from_lonlat <- function(lon, lat, NUMROWS) {
  grid <- L3bin(NUMROWS)
  n <- if (length(lon) && length(lat)) max(length(lon), length(lat)) else 0
  .find_bin(rep_len(lon, n), rep_len(lat, n), grid)
}

.find_bin <- function(lon, lat, grid) {
  lat[is.infinite(lat)] <- NA
  lon <- .wrap_lon(lon)
  row <- row_from_lat(lat, grid$NUMROWS)
  numbin <- grid$numbin[row]
  ## lon = 180 is the seam; keep it in the last bin of its row
  col <- pmin(floor((lon + 180) * numbin / 360), numbin - 1)
  .as_bin(grid$basebin[row] + col, grid)
}

#' Longitude and latitude from bin number.
#'
#' Generate longitude and latitude coordinates from bin number.
#'
#' This function previously lived in  sosoc/croc where it is called bin2lonlat
#' @param bins bin number
#' @param NUMROWS number of rows in the grid
#' @return matrix of the centre of each bin, with columns lon, lat (`NA` where
#'   `bins` is missing)
#' @export
#' @examples
#' lonlat_from_bin(c(1, 184), 12)
lonlat_from_bin <- function(bins, NUMROWS) {
  grid <- L3bin(NUMROWS)
  .check_bin(bins, grid)
  row <- findInterval(bins, grid$basebin)
  lat <- grid$latbin[row]
  lon <- 360 * (bins - grid$basebin[row] + 0.5) / grid$numbin[row] - 180
  cbind(lon, lat)
}

#' Initialize values for a particular binning
#'
#' Set up the basic values for the bin scheme for given number of rows.
#'
#' Bin numbers in this package are integers for grids of up to 41068 rows. Larger
#' grids have more bins than the largest integer, `2^31 - 1`, and their bin
#' numbers are doubles.
#'
#' This function previously lived in sosoc/croc where it is called initbin
#' @param NUMROWS number of rows in the grid
#' @return list with elements
#'   - `NUMROWS` number of rows
#'   - `latbin` centre latitude of each row, from south to north
#'   - `numbin` number of bins in each row
#'   - `basebin` bin number of the first bin in each row
#'   - `totbins` total number of bins
#' @export
#' @references NASA OBPG, Integerized Sinusoidal Binning Scheme for Level 3 Data,
#'   archived at <https://hypertidy.github.io/L3bin/articles/l3bins.html> (original:
#'   <https://oceancolor.gsfc.nasa.gov/resources/docs/format/l3bins/>).
#' @examples
#' str(L3bin(1024))
L3bin <- function(NUMROWS = 2160) {
  .check_numrows(NUMROWS)
  latbin <- (seq_len(NUMROWS) - 0.5) * 180 / NUMROWS - 90
  numbin <- trunc(2 * NUMROWS * cos(latbin * pi / 180) + 0.5)
  basebin <- cumsum(c(1, numbin[-NUMROWS]))
  totbins <- basebin[NUMROWS] + numbin[NUMROWS] - 1
  list(NUMROWS = NUMROWS, latbin = latbin,
       numbin = numbin, basebin = basebin, totbins = totbins)
}


#' Bin boundaries from bin number
#'
#' Calculate the longitude and latitude edges of bins from bin number.
#'
#' Compare to [lonlat_from_bin()], which returns only the centre of each bin.
#'
#' This function previously lived in sosoc/croc where it is called bin2bounds
#' @param bin bin number
#' @param NUMROWS number of rows in the grid
#' @return matrix with columns xmin, xmax, ymin, ymax (`NA` where `bin` is missing)
#' @export
#' @examples
#' bins <- L3bin(NUMROWS = 12)
#' ex <- extent_from_bin(1:bins$totbins, 12)
#' plot(range(ex[,1:2]), range(ex[,3:4]), type = "n", asp = 1)
#' points(lonlat_from_bin(1:bins$totbins, 12), pch = "+", cex = .8)
#' rect(ex[,1], ex[,3], ex[,2], ex[,4])
extent_from_bin <- function(bin, NUMROWS) {
  grid <- L3bin(NUMROWS)
  .check_bin(bin, grid)
  row <- findInterval(bin, grid$basebin)
  col <- bin - grid$basebin[row]
  numbin <- grid$numbin[row]
  cbind(xmin = .edge_lon(col, numbin), xmax = .edge_lon(col + 1, numbin),
        ymin = .edge_lat(row - 1, NUMROWS), ymax = .edge_lat(row, NUMROWS))
}
