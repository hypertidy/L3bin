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

Every bin has exactly one parent, so stored sums and counts can be
aggregated to a coarser grid without going back to the original data.
The totals are preserved, but individual bins only approximate binning
the original data at the coarser resolution.

``` r

set.seed(1)
lon <- runif(1e4, -180, 180)
lat <- asin(runif(1e4, -1, 1)) * 180 / pi
value <- cos(lat * pi / 180)

## sum and count in each bin at 24 rows
bin24 <- bin_from_lonlat(lon, lat, 24)
fine <- aggregate(cbind(sum = value, n = 1) ~ bin, data.frame(bin = bin24), sum)

## then aggregate those to 12 rows
fine$parent <- parent_from_bin(fine$bin, 24)
coarse <- aggregate(cbind(sum, n) ~ parent, fine, sum)
coarse$mean <- coarse$sum / coarse$n
head(coarse)
#>   parent       sum  n      mean
#> 1      1 11.930982 66 0.1807725
#> 2      2  8.625599 49 0.1760326
#> 3      3 10.212369 57 0.1791644
#> 4      4 22.029472 58 0.3798185
#> 5      5 19.625772 48 0.4088703
#> 6      6 20.251212 52 0.3894464
c(sum(fine$n), sum(coarse$n))
#> [1] 10000 10000
```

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

## Code of Conduct

Please note that the L3bin project is released with a [Contributor Code
of
Conduct](https://contributor-covenant.org/version/2/1/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.
