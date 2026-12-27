
<!-- README.md is generated from README.Rmd. Please edit that file -->

# L3bin

<!-- badges: start -->

[![R-CMD-check](https://github.com/hypertidy/L3bin/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/hypertidy/L3bin/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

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

Find the bin for each point, summarize the values in each bin, and draw
a map.

``` r
library(L3bin)

## 48 rows, bins about 400 km across
nr <- 48

## simulated temperatures at random places
set.seed(1)
lon <- runif(1e5, -180, 180)
lat <- asin(runif(1e5, -1, 1)) * 180 / pi
temperature <- 28 * cos(lat * pi / 180) + rnorm(1e5)

bin <- bin_from_lonlat(lon, lat, nr)
stats <- bin_stats(bin, temperature)
head(stats)
#>   bin  n sumw     sumwx    sumwx2
#> 1   1 24   24  27.22048  60.18004
#> 2   2 34   34  34.79980  66.40198
#> 3   3 34   34  45.54508 104.46723
#> 4   4 39   39 102.73242 315.90436
#> 5   5 37   37 104.77476 343.32526
#> 6   6 31   31  81.10386 267.18996

## a south polar map
crs <- "+proj=laea +lat_0=-90 +lon_0=147"
m <- grid_from_bin(stats$bin, stats$sumwx / stats$sumw, nr,
                   dimension = c(600, 600), extent = c(-1, 1, -1, 1) * 9e6, crs = crs)
ximage::ximage(m, extent = attr(m, "extent"), col = hcl.colors(64), asp = 1,
               axes = FALSE, xlab = "", ylab = "")
coast <- do.call(cbind, maps::map(interior = FALSE, plot = FALSE)[1:2])
coast[which(coast[, 2] > 10), ] <- NA
lines(PROJ::proj_trans(coast, crs, source = "OGC:CRS84"))
```

<img src="man/figures/README-example-1.png" alt="" width="100%" />

The grid itself is only a few numbers for each row. Bin numbers, edges
and centres are calculated when needed, so grids with billions of bins
are no problem.

``` r
L3bin(43200)$totbins
#> [1] 2376170532
bin_from_lonlat(147.3, -42.9, 43200)
#> [1] 379388400
```

## Learn more

- [Get started](https://hypertidy.github.io/L3bin/articles/L3bin.html):
  the bin scheme, finding bins, cropping, and large grids.
- [Bins as a discrete global
  grid](https://hypertidy.github.io/L3bin/articles/dggs.html):
  neighbours, and parents and children between resolutions.
- [Geometry and
  reprojection](https://hypertidy.github.io/L3bin/articles/geometry.html):
  bins as polygons with wk, sf, bigcurve, PROJ and wkpool.
- [Statistics and
  maps](https://hypertidy.github.io/L3bin/articles/statistics.html):
  combine data over time or to a coarser grid, and map a day of MODIS
  chlorophyll.
- [NASA
  documentation](https://hypertidy.github.io/L3bin/articles/l3bins.html):
  an archived copy of the description of the bin scheme.
- [Function
  reference](https://hypertidy.github.io/L3bin/reference/index.html)

## Code of Conduct

Please note that the L3bin project is released with a [Contributor Code
of
Conduct](https://contributor-covenant.org/version/2/1/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.
