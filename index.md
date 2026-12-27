# L3bin

The goal of L3bin is to provide the [Integerized Sinusoidal Binning
Scheme](https://hypertidy.github.io/L3bin/articles/l3bins.html) used by
NASA’s Ocean Biology Processing Group for Level 3 data.

The scheme is described on NASA OBPG’s page *Integerized Sinusoidal
Binning Scheme for Level 3 Data*. The original page
(<https://oceancolor.gsfc.nasa.gov/resources/docs/format/l3bins/>) is
not always reliably available, so an archived copy is embedded in this
package under
[`inst/l3bins/`](https://github.com/hypertidy/L3bin/tree/main/inst/l3bins)
for posterity, recovered from the [Wayback Machine capture of 6 Jan
2026](https://web.archive.org/web/20260106075308/https://oceancolor.gsfc.nasa.gov/resources/docs/format/l3bins/).

The SeaWiFS L3 bin scheme also inspired the idea of storing per-cell
sums and sums of squares on a discrete global grid system (DGGS) so that
means and variances can be accumulated and combined later, as explored
in [mdsumner/trend.sst](https://github.com/mdsumner/trend.sst).

## Installation

You can install the development version of L3bin from
[GitHub](https://github.com/) with:

``` r

# install.packages("devtools")
devtools::install_github("hypertidy/L3bin")
```

## Example

This is a basic example which shows how to create a very low resolution
L3 bin scheme, plot it and perform some queries.

``` r

library(L3bin)
## basic example code
nr <- 6
bins <- L3bin(nr)
ex <- extent_from_bin(1:bins$totbins, nr)

plot(range(ex[,1:2]), range(ex[,3:4]), type = "n", asp = 1)
rect(ex[,1], ex[,3], ex[,2], ex[, 4])
points(lonlat_from_bin(1:bins$totbins, NUMROWS = nr))
```

![](reference/figures/README-example-1.png)

Now we increase the resolution and use the available functions to crop,
obtain bin boundaries, and provide the centre point of the bin from its
index.

``` r

nr <- 12
bins <- L3bin(nr)
lbins <- crop_bins(bins, extent = c(-20, 30, -60, -10))
ex <- extent_from_bin(lbins, nr)

plot(range(ex[,1:2]), range(ex[,3:4]), type = "n", asp = 1)
rect(ex[,1], ex[,3], ex[,2], ex[, 4])
points(lonlat_from_bin(lbins,  NUMROWS = nr))
```

![](reference/figures/README-twelve-1.png)

``` r


ex <- extent_from_bin(1:bins$totbins, nr)

plot(range(ex[,1:2]), range(ex[,3:4]), type = "n", asp = 1)
rect(ex[,1], ex[,3], ex[,2], ex[, 4])
points(lonlat_from_bin(1:bins$totbins,  NUMROWS = nr))
```

![](reference/figures/README-twelve-2.png)

It should be clear that while we can easily up the detail and obtain
very large numbers of bins, it’s much smarter to keep things lazy and
not materialize the actual bin numbers, boundary extents, or centre
points. It very quickly can become unwieldy. For example, the base
resolution of SeaWiFS L3 bins in 1998 was a NUMROWS of 2160, which means
a lot of unnecessary storage. Much better to avoid that when the
functions provide the capability we need without generating the grid
explicitly.

``` r

(nbins_2160 <- L3bin(2160)$totbins)
#> [1] 5940422

## this would be nearly 25Mb just to list the bin index
nbins_2160 * 4 / 1e6
#> [1] 23.76169

## 190Mb to store the bin boundaries
nbins_2160 * 4 * 8/ 1e6
#> [1] 190.0935

## another 95Mb just for the centre coordinates
nbins_2160 * 2 * 8 / 1e6
#> [1] 95.04675
```

A grid with 2160 rows has bins approximately 9.28km across (about 86km^2
in area), and we may have much higher resolution than that for modern
tasks. L3bin provides a simple core for this binning scheme.

### Large grids

Bin numbers are integers up to 41068 rows, close to a 500m bin size.
Beyond that there are more bins than the largest integer, so bin numbers
are returned as doubles. For example 43200 rows, the resolution of GEBCO
2021, has more than 2 billion bins.

Get lonlat from bin and vice versa.

``` r


plot(range(ex[,1:2]), range(ex[,3:4]))
rect(ex[,1], ex[,3], ex[,2], ex[, 4])

text(lonlat_from_bin(1:bins$totbins, nr), lab = 1:bins$totbins)
abline(v = 147, h = -42, col = "firebrick")
```

![](reference/figures/README-bin-1.png)

``` r


bin_from_lonlat(147, -42, nr)
#> [1] 45
```

## Geometry

[`xy_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md),
[`rct_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
and
[`polygon_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
create [wk](https://paleolimbot.github.io/wk/) geometry vectors, which
sf and other packages can convert.

``` r

rct_from_bin(1:3, 12)
#> <wk_rct[3] with CRS=OGC:CRS84>
#> [1] [-180 -90 -60 -75] [ -60 -90  60 -75] [  60 -90 180 -75]

sf::st_as_sfc(rct_from_bin(1:3, 12))
#> Geometry set for 3 features 
#> Geometry type: POLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -180 ymin: -90 xmax: 180 ymax: -75
#> Geodetic CRS:  WGS 84 (CRS84)
#> POLYGON ((-180 -90, -60 -90, -60 -75, -180 -75,...
#> POLYGON ((-60 -90, 60 -90, 60 -75, -60 -75, -60...
#> POLYGON ((60 -90, 180 -90, 180 -75, 60 -75, 60 ...
```

To reproject bins, their edges need extra points in two different ways:

- The north and south edges are parallels, but tools that work on the
  sphere read an edge as a great circle.
  [`polygon_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  has a `tolerance` in metres to add points along the parallels.
- Any edge might be curved in the map projection.
  [bigcurve](https://hypertidy.github.io/bigcurve/) adds only the points
  that a projection needs.

[PROJ](https://hypertidy.github.io/PROJ/) then provides the
transformation for
[`wk::wk_transform()`](https://paleolimbot.github.io/wk/reference/wk_transform.html).

``` r

reproject_bins <- function(bin, NUMROWS, crs, tolerance = 1000) {
  pool <- wkpool::establish_topology(polygon_from_bin(bin, NUMROWS, tolerance = tolerance))
  pool <- bigcurve::densify(wkpool::merge_coincident(pool), crs, tolerance = tolerance)
  trans <- PROJ::proj_trans_create("OGC:CRS84", crs)
  wk::wk_set_crs(wk::wk_transform(wkpool::cycles_to_wkb(pool), trans), crs)
}

prj <- "+proj=laea +lat_0=-80"
nr <- 24
bins <- crop_bins(L3bin(nr), extent = c(100, 180, -90, -20))
plot(reproject_bins(bins, nr, prj))
lines(PROJ::proj_trans(do.call(cbind, maps::map(plot = FALSE)[1:2]), prj, source = "OGC:CRS84"))
```

![](reference/figures/README-reproj-1.png)

## Neighbours, parents and children

[`neighbours_from_bin()`](https://hypertidy.github.io/L3bin/reference/neighbours_from_bin.md)
finds the bins adjacent to a bin. Rows wrap across the seam at longitude
180, and the three bins in a polar row are neighbours of each other.

``` r

nr <- 12
ex <- extent_from_bin(1:L3bin(nr)$totbins, nr)
bin <- bin_from_lonlat(c(-179, 20), c(-40, 20), nr)
(nb <- neighbours_from_bin(bin, nr))
#> [[1]]
#> [1] 13 29 46 47 48
#> 
#> [[2]]
#> [1] 106 107 128 130 149 150

plot(range(ex[,1:2]), range(ex[,3:4]), type = "n", asp = 1, xlab = "lon", ylab = "lat")
fill <- rep(NA, nrow(ex))
fill[unlist(nb)] <- "grey80"
fill[bin] <- "firebrick"
rect(ex[,1], ex[,3], ex[,2], ex[,4], col = fill)
```

![](reference/figures/README-neighbours-1.png)

Use `corners = TRUE` to include the bins that touch only at a corner.

[`parent_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
and
[`children_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
relate grids where the number of rows differs by an integer factor. Rows
nest exactly but bins don’t, so a bin belongs to the parent that
contains its centre.

``` r

children_from_bin(bin, nr)
#> [[1]]
#> [1] 108 109 144 145
#> 
#> [[2]]
#> [1] 487 488 530 531
parent_from_bin(bin, nr)
#> [1]  4 30
```

Every bin has exactly one parent, so sums and counts for bins can be
aggregated to a coarser grid.

### Bins as a mesh

Bins in adjacent rows don’t line up, so the polygons of neighbouring
bins don’t usually have the same corners. Use `nodes = TRUE` to include
the corners from adjacent rows. Neighbouring bins then share exactly the
same edges, and [wkpool](https://github.com/hypertidy/wkpool) can treat
them as a mesh.

``` r

library(wkpool)
nr <- 24
## a bin, its neighbours, and their neighbours
bin <- bin_from_lonlat(147, -42, nr)
for (i in 1:2) bin <- unique(c(bin, unlist(neighbours_from_bin(bin, nr))))

pool <- merge_coincident(establish_topology(polygon_from_bin(bin, nr, nodes = TRUE)))

## edges inside the region are used by two bins, in opposite directions
edge <- pool_segments(pool)
inside <- paste(edge$.vx0, edge$.vx1) %in% paste(edge$.vx1, edge$.vx0)

plot(rct_from_bin(bin, nr), border = "grey70")
plot(arcs_to_wkb(pool[!inside]), add = TRUE, col = "firebrick", lwd = 3)
```

![](reference/figures/README-mesh-1.png)

For the whole globe use `merge_coincident(pool, period_x = 360)` to join
the seam at longitude 180.

## Statistics

[`bin_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
stores the count, sum of weights, sum, and sum of squares of the values
in each bin. These can be added up later with
[`combine_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md),
so means and variances over any period don’t need the original data.

``` r

set.seed(1)
nr <- 24
lon <- runif(1e4, -180, 180)
lat <- asin(runif(1e4, -1, 1)) * 180 / pi
bin <- bin_from_lonlat(lon, lat, nr)

day1 <- bin_stats(bin, 28 * cos(lat * pi / 180) + rnorm(1e4))
day2 <- bin_stats(bin, 28 * cos(lat * pi / 180) + rnorm(1e4))

both <- combine_stats(day1, day2)
both$mean <- both$sumwx / both$sumw
both$var <- both$sumwx2 / both$sumw - both$mean^2
head(both)
#>   bin  n sumw     sumwx    sumwx2     mean      var
#> 1   1 24   24  40.44988  103.7223 1.685412 1.481149
#> 2   2 28   28  66.93963  199.9773 2.390701 1.426596
#> 3   3 24   24  54.18765  167.9024 2.257819 1.898188
#> 4   4 24   24 132.94712  805.5542 5.539463 2.879105
#> 5   5 32   32 197.53565 1294.7027 6.172989 2.353664
#> 6   6 52   52 296.02928 1792.8610 5.692871 2.069319
```

To aggregate to a coarser grid, replace each bin with its parent and
combine. The totals are preserved, but individual bins only approximate
binning the original data at the coarser resolution.

``` r

coarse <- both
coarse$bin <- parent_from_bin(both$bin, nr)
coarse <- combine_stats(coarse)
head(coarse)
#>   bin   n sumw     sumwx    sumwx2
#> 1   1 132  132  666.9619  3996.840
#> 2   2  98   98  464.6931  2569.764
#> 3   3 114  114  556.9554  3192.870
#> 4   4 116  116 1244.2233 13908.417
#> 5   5  96   96 1085.2730 12610.108
#> 6   6 104  104 1138.3381 12918.490
c(sum(both$n), sum(coarse$n))
#> [1] 20000 20000
```

## Regular grids

[`grid_from_bin()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
creates a matrix of pixel values from values in bins, using the bin at
the centre of each pixel. The grid can be any size and extent in
longitude and latitude, or in a map projection.

``` r

op <- par(mfrow = c(1, 2), mar = c(3, 3, 1, 1))
m <- grid_from_bin(both$bin, both$mean, nr)
ximage::ximage(m, extent = attr(m, "extent"), asp = 1, col = hcl.colors(64))

m <- grid_from_bin(both$bin, both$mean, nr, dimension = c(400, 400),
                   extent = c(-1, 1, -1, 1) * 9e6, crs = "+proj=laea +lat_0=-90")
ximage::ximage(m, extent = attr(m, "extent"), asp = 1, col = hcl.colors(64))
```

![](reference/figures/README-grid-1.png)

``` r

par(op)
```

For many sets of values on the same grid, use
[`bin_from_grid()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
once and look up each set of values with
[`match()`](https://rdrr.io/r/base/match.html).

## Code of Conduct

Please note that the L3bin project is released with a [Contributor Code
of
Conduct](https://contributor-covenant.org/version/2/1/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.
