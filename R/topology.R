## Column and row indexes here are exact: products of integers held as doubles,
## not longitudes, so there is no rounding at bin edges.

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


#' Neighbouring bins from bin number
#'
#' Find the bins adjacent to each bin, treating the grid as a closed sphere.
#'
#' Rows wrap, so the first and last bins of a row are neighbours across the seam
#' at longitude 180. The three bins of a polar row all meet at the pole, and are
#' neighbours of each other.
#'
#' Rows have different numbers of bins, so the number of neighbours varies. By
#' default neighbours are bins that share an edge, use `corners = TRUE` to
#' include those that only touch at a corner.
#' @param bin bin number
#' @param NUMROWS number of rows in the grid
#' @param corners include bins that touch only at a corner?
#' @return list the same length as `bin`, each element a vector of bin numbers in
#'   increasing order (or `NA` where `bin` is missing)
#' @seealso [parent_from_bin()], [children_from_bin()]
#' @export
#' @examples
#' ## first bin of a row, a neighbour of the last bin in that row
#' neighbours_from_bin(bin_from_lonlat(-180, 1, 12), 12)
#' neighbours_from_bin(1, 12, corners = TRUE)
neighbours_from_bin <- function(bin, NUMROWS, corners = FALSE) {
  grid <- L3bin(NUMROWS)
  .check_bin(bin, grid)
  out <- rep(list(.as_bin(NA_real_, grid)), length(bin))
  ok <- which(!is.na(bin))
  if (length(ok) < 1) return(out)

  b <- bin[ok]
  row <- findInterval(b, grid$basebin)
  P <- grid$numbin[row]
  i <- b - grid$basebin[row]

  index <- rep(seq_along(b), 2)
  value <- grid$basebin[row] + c((i - 1) %% P, (i + 1) %% P)

  for (step in c(-1, 1)) {
    k <- which(row + step >= 1 & row + step <= NUMROWS)
    if (length(k) < 1) next
    adj <- row[k] + step
    C <- grid$numbin[adj]
    if (corners) {
      from <- .ceiling_div(i[k] * C, P[k]) - 1
      to <- ((i[k] + 1) * C) %/% P[k]
    } else {
      from <- (i[k] * C) %/% P[k]
      to <- .ceiling_div((i[k] + 1) * C, P[k]) - 1
    }
    s <- .seq_ranges(from, to)
    index <- c(index, k[s$index])
    value <- c(value, grid$basebin[adj][s$index] + s$value %% C[s$index])
  }

  o <- order(index, value)
  index <- index[o]
  value <- value[o]
  ## a short row can be reached from both directions
  dup <- c(FALSE, diff(index) == 0 & diff(value) == 0)
  out[ok] <- .split_index(.as_bin(value[!dup], grid), index[!dup], length(b))
  out
}


#' Parent and child bins between grid resolutions
#'
#' Relate bins to those of a coarser grid (parent) or finer grid (children),
#' where the number of rows differs by an integer factor.
#'
#' Rows nest exactly but bins do not, because the number of bins in each row is
#' rounded independently. The relationship is defined by bin centre: the parent
#' of a bin is the coarser bin that contains its centre. A centre exactly on the
#' edge between two bins belongs to the eastern one.
#'
#' Each bin has exactly one parent, so bin sums and counts can be aggregated
#' without loss or double counting. A bin usually has `factor^2` children but may
#' have a few more or less, and children may extend beyond the edge of their
#' parent. Aggregated values are therefore an approximation to binning the
#' original data on the coarser grid.
#' @param bin bin number
#' @param NUMROWS number of rows in the grid that `bin` belongs to. For
#'   `parent_from_bin()` this must be a multiple of `factor`
#' @param factor ratio of the number of rows in the finer grid to the coarser
#' @return `parent_from_bin()` returns a vector of bin numbers in the grid with
#'   `NUMROWS / factor` rows.
#'
#'   `children_from_bin()` returns a list the same length as `bin`, each element a
#'   vector of bin numbers in the grid with `NUMROWS * factor` rows, in increasing
#'   order.
#'
#'   Missing bins give `NA`.
#' @seealso [neighbours_from_bin()]
#' @export
#' @examples
#' parent_from_bin(1:20, 24)
#' children_from_bin(1:2, 12)
#'
#' ## aggregate bin counts to a coarser grid
#' n <- rep(1, L3bin(24)$totbins)
#' tapply(n, parent_from_bin(seq_along(n), 24), sum)
parent_from_bin <- function(bin, NUMROWS, factor = 2) {
  .check_factor(factor)
  if (NUMROWS %% factor != 0) stop("NUMROWS must be a multiple of factor")
  grid <- L3bin(NUMROWS)
  .check_bin(bin, grid)
  parent <- L3bin(NUMROWS / factor)

  row <- findInterval(bin, grid$basebin)
  prow <- (row - 1) %/% factor + 1
  j <- bin - grid$basebin[row]
  i <- ((2 * j + 1) * parent$numbin[prow]) %/% (2 * grid$numbin[row])
  .as_bin(parent$basebin[prow] + i, parent)
}

#' @rdname parent_from_bin
#' @export
children_from_bin <- function(bin, NUMROWS, factor = 2) {
  .check_factor(factor)
  grid <- L3bin(NUMROWS)
  .check_bin(bin, grid)
  child <- L3bin(NUMROWS * factor)
  out <- rep(list(.as_bin(NA_real_, child)), length(bin))
  ok <- which(!is.na(bin))
  if (length(ok) < 1) return(out)

  b <- bin[ok]
  row <- findInterval(b, grid$basebin)
  ## every child row of every bin
  index <- rep(seq_along(b), each = factor)
  crow <- (row[index] - 1) * factor + rep(seq_len(factor), length(b))
  i <- (b - grid$basebin[row])[index]
  P <- grid$numbin[row][index]
  C <- child$numbin[crow]
  s <- .seq_ranges(.ceiling_div(2 * C * i - P, 2 * P),
                   .ceiling_div(2 * C * (i + 1) - P, 2 * P) - 1)
  value <- child$basebin[crow][s$index] + s$value
  out[ok] <- .split_index(.as_bin(value, child), index[s$index], length(b))
  out
}
