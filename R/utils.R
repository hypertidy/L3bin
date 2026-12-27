## integer ceiling of a / b
.ceiling_div <- function(a, b) -((-a) %/% b)

## all values of the ranges from[i]:to[i], with the index i of each
.seq_ranges <- function(from, to) {
  n <- to - from + 1
  index <- rep(seq_along(from), n)
  list(index = index, value = from[index] + sequence(n) - 1)
}

## integer if the grid allows it
.as_bin <- function(bin, grid) {
  if (grid$totbins <= .Machine$integer.max) as.integer(bin) else bin
}

.check_bin <- function(bin, grid) {
  bad <- !is.na(bin) & (bin < 1 | bin > grid$totbins | bin != trunc(bin))
  if (any(bad)) {
    stop("invalid bin, must be whole numbers from 1 to ", grid$totbins,
         " for NUMROWS = ", grid$NUMROWS)
  }
}

.check_factor <- function(factor) {
  if (length(factor) != 1L || is.na(factor) || factor < 1 || factor != trunc(factor)) {
    stop("invalid factor, must be a single positive whole number")
  }
}

## list of the values for each of 1:n
.split_index <- function(value, index, n) {
  unname(split(value, factor(index, levels = seq_len(n))))
}

.check_numrows <- function(NUMROWS) {
  if (!is.numeric(NUMROWS) || length(NUMROWS) != 1L || !is.finite(NUMROWS) ||
      NUMROWS < 1 || NUMROWS != trunc(NUMROWS)) {
    stop("invalid NUMROWS, must be a single positive whole number")
  }
}

## longitude in [-180, 180], leaving both 180 and -180 as they are
.wrap_lon <- function(lon) {
  west <- which(lon < -180)
  east <- which(lon > 180)
  lon[west] <- (lon[west] + 180) %% 360 - 180
  lon[east] <- 180 - (180 - lon[east]) %% 360
  lon
}

## Longitude and latitude of the edge i of n across the globe. The products are
## exact and there is a single rounded division, so an edge at the same place has
## identical longitude in every bin and row that it belongs to.
.edge_lon <- function(i, n) 360 * i / n - 180
.edge_lat <- function(i, n) 180 * i / n - 90
