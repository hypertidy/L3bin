# Bins as a discrete global grid

A discrete global grid system (DGGS) covers the globe with cells, gives
each cell a number, and relates cells to their neighbours and to cells
at other resolutions. The Level 3 bins weren’t designed as one, but they
can do most of the same things.

## Neighbours

[`neighbours_from_bin()`](https://hypertidy.github.io/L3bin/reference/neighbours_from_bin.md)
finds the bins that share an edge with a bin. Rows wrap at longitude
180, and the three bins in a polar row are neighbours of each other.

``` r

library(L3bin)
nr <- 12
bin <- bin_from_lonlat(c(-179, 20), c(-40, 20), nr)
nb <- neighbours_from_bin(bin, nr)
nb
#> [[1]]
#> [1] 13 29 46 47 48
#> 
#> [[2]]
#> [1] 106 107 128 130 149 150

ex <- extent_from_bin(1:L3bin(nr)$totbins, nr)
fill <- rep(NA, nrow(ex))
fill[unlist(nb)] <- "grey80"
fill[bin] <- "firebrick"
plot(c(-180, 180), c(-90, 90), type = "n", asp = 1, xlab = "lon", ylab = "lat")
rect(ex[, 1], ex[, 3], ex[, 2], ex[, 4], col = fill)
```

![](dggs_files/figure-html/neighbours-1.png)

Rows have different numbers of bins, so the number of neighbours varies.

``` r

table(lengths(neighbours_from_bin(1:L3bin(nr)$totbins, nr)))
#> 
#>  4  5  6  7 
#>  8 92 76  8
```

Use `corners = TRUE` to include bins that touch only at a corner.

## Parents and children

Some grids have a number of rows that is a multiple of another, such as
NASA’s 2160, 4320 and 8640. The *rows* of these grids nest exactly: with
a factor of 2, each row is split into two.

The *bins* don’t nest, because the number of bins in each row is rounded
to a whole number. Here are the edges of bins with 24 rows, over those
with 12.

``` r

fine <- extent_from_bin(1:L3bin(24)$totbins, 24)
plot(c(-180, -90), c(0, 90), type = "n", asp = 1, xlab = "lon", ylab = "lat")
rect(fine[, 1], fine[, 3], fine[, 2], fine[, 4], border = "grey70")
rect(ex[, 1], ex[, 3], ex[, 2], ex[, 4], border = "firebrick", lwd = 2)
```

![](dggs_files/figure-html/nest-1.png)

To relate the bins anyway,
[`parent_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
uses the bin that contains the *centre* of the finer bin.
[`children_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
is the reverse.

``` r

parent_from_bin(1:9, 24)
#> [1] 1 2 3 1 1 1 2 2 2
children_from_bin(1:3, 12)
#> [[1]]
#> [1] 1 4 5 6
#> 
#> [[2]]
#> [1] 2 7 8 9
#> 
#> [[3]]
#> [1]  3 10 11 12
```

Every bin has exactly one parent, so nothing is lost or counted twice
when bins are combined into their parents. Most bins have four children,
but not all of them.

``` r

table(lengths(children_from_bin(1:L3bin(12)$totbins, 12)))
#> 
#>   3   4   5 
#>  10 168   6
```

## What this means for data

- **Totals are exact.** Counts and sums added up by parent have the same
  totals as before.
- **Individual bins are approximate.** A bin that crosses the edge of
  its parent takes all of its data with it, so the result isn’t the same
  as binning the original points on the coarser grid.
- **Going through an intermediate grid can matter.** The parent of a
  parent isn’t always the bin found by going directly. Use `factor` to
  go straight to the resolution that’s needed.

``` r

bin <- 1:L3bin(96)$totbins
direct <- parent_from_bin(bin, 96, factor = 4)
steps <- parent_from_bin(parent_from_bin(bin, 96), 48)
mean(direct == steps)
#> [1] 0.9098654
```

See [Statistics and
maps](https://hypertidy.github.io/L3bin/articles/statistics.md) for how
to aggregate data with
[`combine_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md).
