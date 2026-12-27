# Bins on a regular grid

Find the bin at the centre of each pixel of a regular grid (a raster),
or create the grid of values from values in bins.

## Usage

``` r
bin_from_grid(NUMROWS, dimension = NULL, extent = NULL, crs = NULL)

grid_from_bin(bin, value, NUMROWS, dimension = NULL, extent = NULL, crs = NULL)
```

## Arguments

- NUMROWS:

  number of rows of bins

- dimension:

  number of columns and rows of pixels, `c(ncol, nrow)`. By default the
  pixels are `180 / NUMROWS` degrees, or as near as fits the extent

- extent:

  outer edges of the grid `c(xmin, xmax, ymin, ymax)`, in the units of
  `crs`. In longitude and latitude `xmax` may be more than 180, such as
  `c(0, 360, -90, 90)`

- crs:

  map projection of the grid, anything understood by PROJ, or `NULL` for
  longitude and latitude. `dimension` and `extent` are required with a
  `crs`

- bin:

  bin number of each value, without duplicates

- value:

  vector of values, the same length as `bin`

## Value

`bin_from_grid()` returns a vector of bin numbers, one for each pixel by
row from the top left, `NA` for pixels that aren't on the globe.

`grid_from_bin()` returns a matrix of values, with the northern (top)
row first, and attributes `extent` and `crs`. Pixels in bins that have
no value are `NA`.

## Details

Each pixel gets the bin that contains its centre, there is no
interpolation or averaging. Pixels smaller than the bins repeat values,
and pixels larger than the bins miss some bins out. To make a coarse
grid, first aggregate the bins with
[`combine_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
and
[`parent_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md).

The default grid is global in longitude and latitude, with two columns
for every row of bins, as used for NASA's Standard Mapped Images. At the
equator its pixels are the same as the bins.

`bin_from_grid()` depends only on the grids, so for many sets of values
on the same grid run it once and look up each set with
[`match()`](https://rdrr.io/r/base/match.html), which is what
`grid_from_bin()` does, see the examples.

With a `crs` the PROJ package is used to find the longitude and latitude
of each pixel. Pixels that aren't on the globe are missing, including
those where the projection repeats or folds back on itself.

## See also

[`bin_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
to create values in bins

## Examples

``` r
## each bin's own number
bin <- 1:L3bin(24)$totbins
m <- grid_from_bin(bin, bin %% 7, 24, dimension = c(360, 180))
ex <- attr(m, "extent")
plot(ex[1:2], ex[3:4], type = "n", asp = 1, xlab = "", ylab = "")
rasterImage(as.raster(m / 6), ex[1], ex[3], ex[2], ex[4], interpolate = FALSE)


## the lookup can be used again for other values
idx <- match(bin_from_grid(24, dimension = c(360, 180)), bin)
m2 <- matrix((bin %% 5)[idx], 180, byrow = TRUE)

if (requireNamespace("PROJ", quietly = TRUE)) {
  ex <- c(-1, 1, -1, 1) * 6e6
  m <- grid_from_bin(bin, bin %% 7, 24, dimension = c(200, 200), extent = ex,
                     crs = "+proj=laea +lat_0=-90")
}
```
