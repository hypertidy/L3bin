# Get started with L3bin

NASA’s Ocean Biology Processing Group stores Level 3 ocean colour data
in bins of nearly equal area. The bins are in rows of equal height in
latitude, and each row has a whole number of bins, with fewer towards
the poles. The scheme is described in full in [NASA’s
documentation](https://hypertidy.github.io/L3bin/articles/l3bins.md).

## The grid

A grid is defined by one number, its number of rows.
[`L3bin()`](https://hypertidy.github.io/L3bin/reference/L3bin.md) gives
the few values needed to work with it.

``` r

library(L3bin)
nr <- 12
bins <- L3bin(nr)
str(bins)
#> List of 5
#>  $ NUMROWS: num 12
#>  $ latbin : num [1:12] -82.5 -67.5 -52.5 -37.5 -22.5 -7.5 7.5 22.5 37.5 52.5 ...
#>  $ numbin : num [1:12] 3 9 15 19 22 24 24 22 19 15 ...
#>  $ basebin: num [1:12] 1 4 13 28 47 69 93 117 139 158 ...
#>  $ totbins: num 184
```

Rows start at the south pole. `numbin` is the number of bins in each
row, `basebin` is the first bin number in each row, and `latbin` is the
latitude at the centre of the row. Bins are numbered from 1, going east
from longitude -180.

``` r

bin <- 1:bins$totbins
ex <- extent_from_bin(bin, nr)

plot(c(-180, 180), c(-90, 90), type = "n", asp = 1, xlab = "lon", ylab = "lat")
rect(ex[, 1], ex[, 3], ex[, 2], ex[, 4], border = "grey60")
text(lonlat_from_bin(bin, nr), labels = bin, cex = 0.5)
```

![](L3bin_files/figure-html/plot-grid-1.png)

The bins get wider in longitude towards the poles, which keeps their
area nearly the same. The row at each pole always has three bins.

``` r

area <- (ex[, 2] - ex[, 1]) * pi / 180 *
  (sin(ex[, 4] * pi / 180) - sin(ex[, 3] * pi / 180)) * 6371^2
## area in each row, relative to the row nearest the equator
round(area[bins$basebin] / area[bins$basebin[nr / 2]], 3)
#>  [1] 1.053 1.029 0.982 1.011 1.017 1.000 1.000 1.017 1.011 0.982 1.029 1.053
```

The differences get smaller as the number of rows increases, except
close to the poles.

## Finding bins

[`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md)
finds the bin that contains each point.

``` r

hobart <- bin_from_lonlat(147.3, -42.9, nr)
hobart
#> [1] 45
lonlat_from_bin(hobart, nr)
#>           lon   lat
#> [1,] 151.5789 -37.5
extent_from_bin(hobart, nr)
#>          xmin     xmax ymin ymax
#> [1,] 142.1053 161.0526  -45  -30
```

Longitudes wrap, so 190 is the same as -170.

``` r

bin_from_lonlat(c(190, -170), 0, nr)
#> [1] 93 93
```

The same functions work for any number of rows. These are the numbers of
rows used for bins of about 9 km, 4 km and 2 km.

``` r

rows <- c(2160, 4320, 8640)
data.frame(rows = rows,
           km = round(pi * 6371 / rows, 2),
           totbins = sapply(rows, function(n) L3bin(n)$totbins),
           hobart = sapply(rows, function(n) bin_from_lonlat(147.3, -42.9, n)))
#>   rows   km  totbins   hobart
#> 1 2160 9.27  5940422   950573
#> 2 4320 4.63 23761676  3796523
#> 3 8640 2.32 95046858 15174628
```

## Cropping

[`crop_bins()`](https://hypertidy.github.io/L3bin/reference/crop_bins.md)
finds the bins for an extent `c(xmin, xmax, ymin, ymax)`. The result
always covers the extent, so it can include bins just outside.

``` r

nr <- 24
bins <- L3bin(nr)
extent <- c(-20, 50, -60, -10)
crop <- crop_bins(bins, extent)
ex <- extent_from_bin(crop, nr)

plot(range(ex[, 1:2]), range(ex[, 3:4]), type = "n", asp = 1, xlab = "lon", ylab = "lat")
rect(ex[, 1], ex[, 3], ex[, 2], ex[, 4], border = "grey60")
rect(extent[1], extent[3], extent[2], extent[4], border = "firebrick", lwd = 2)
```

![](L3bin_files/figure-html/crop-1.png)

An extent can cross longitude 180, either with `xmin` greater than
`xmax`, or with `xmax` greater than 180.

``` r

a <- crop_bins(bins, c(160, -160, -50, -30))
b <- crop_bins(bins, c(160, 200, -50, -30))
setequal(a, b)
#> [1] TRUE
range(lonlat_from_bin(a, nr)[, "lon"])
#> [1] -175.814  175.814
```

## Large grids

The number of bins increases quickly. It’s best not to create all the
bins, their edges or their centres, because the functions calculate them
when needed.

``` r

totbins <- L3bin(2160)$totbins
totbins
#> [1] 5940422

## megabytes for the edges of every bin
totbins * 4 * 8 / 1e6
#> [1] 190.0935
```

Bin numbers are integers for grids of up to 41068 rows, with bins of
about 500 m. Larger grids have more bins than the largest integer, so
their bin numbers are doubles. For example 43200 rows, the resolution of
GEBCO 2021, has more than 2 billion bins.

``` r

L3bin(43200)$totbins
#> [1] 2376170532
bin_from_lonlat(147.3, -42.9, 43200)
#> [1] 379388400
```

## Next

- [Bins as a discrete global
  grid](https://hypertidy.github.io/L3bin/articles/dggs.md): neighbours,
  parents and children.
- [Geometry and
  reprojection](https://hypertidy.github.io/L3bin/articles/geometry.md):
  polygons of bins for sf and map projections.
- [Statistics and
  maps](https://hypertidy.github.io/L3bin/articles/statistics.md): from
  values at points, or a NASA file, to a map.
