# Statistics and maps

A Level 3 file doesn’t store the mean in each bin. It stores the sum of
the values, the sum of their squares, and the weights, so files can be
added together later and the mean and variance calculated at the end.

## From points to bins

[`bin_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
does the same for values at any longitude and latitude. These are
simulated temperatures for three days.

``` r

library(L3bin)
set.seed(1)
nr <- 24
one_day <- function(n = 5000) {
  lon <- runif(n, -180, 180)
  lat <- asin(runif(n, -1, 1)) * 180 / pi
  value <- 28 * cos(lat * pi / 180) + rnorm(n)
  bin_stats(bin_from_lonlat(lon, lat, nr), value)
}
days <- list(one_day(), one_day(), one_day())
head(days[[1]])
#>   bin  n sumw    sumwx    sumwx2
#> 1   1  4    4 12.21217  43.37082
#> 2   2  8    8 15.27522  37.73936
#> 3   3 10   10 19.41805  46.22967
#> 4   4 11   11 54.69682 289.13565
#> 5   5  6    6 29.98742 165.46808
#> 6   6 12   12 68.01292 405.94669
```

`n` is the number of values, `sumw` the sum of their weights, `sumwx`
the weighted sum and `sumwx2` the weighted sum of squares.

[`combine_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
adds them up. The result is the same as binning all of the points at
once.

``` r

all_days <- do.call(combine_stats, days)
all_days$mean <- all_days$sumwx / all_days$sumw
all_days$var <- all_days$sumwx2 / all_days$sumw - all_days$mean^2
head(all_days)
#>   bin  n sumw     sumwx   sumwx2     mean      var
#> 1   1 16   16  48.88962 170.9121 3.055601 1.345308
#> 2   2 24   24  49.56286 140.6631 2.065119 1.596246
#> 3   3 24   24  53.12576 146.3647 2.213573 1.198624
#> 4   4 21   21 113.18330 651.1067 5.389681 1.956420
#> 5   5 17   17  87.36792 509.4993 5.139289 3.558249
#> 6   6 20   20 109.16523 623.3670 5.458262 1.375730
```

`var` here is the variance of the values in the bin, the version that
divides by the sum of the weights.

## A day of MODIS chlorophyll

This is chlorophyll-a from MODIS Aqua for 25 November 2024, with 4320
rows (bins of about 4.6 km). It’s NASA’s file
`AQUA_MODIS.20241125.L3b.DAY.CHL.NRT.nc`, converted to Parquet. Only
bins with data are stored.

``` r

nr <- 4320
modis <- nanoparquet::read_parquet(
  "../../inst/extdata/AQUA_MODIS.20241125.L3b.DAY.CHL.NRT.parquet"
)
dim(modis)
#> [1] 1956874       7
head(modis[c("bin_num", "nobs", "weights", "chlor_a_sum", "chlor_a_sum_squared")])
#>   bin_num nobs  weights chlor_a_sum chlor_a_sum_squared
#> 1  276025    3 1.732051   0.1000465         0.005855022
#> 2  276026    7 3.449490   0.2427317         0.017250253
#> 3  276027   10 4.000000   0.3045491         0.023477813
#> 4  276028   12 4.828427   0.3720683         0.029158076
#> 5  276029   19 6.109853   0.4059344         0.028170854
#> 6  276030   16 5.611767   0.3800196         0.027019946
```

NASA’s columns are the same statistics with different names.

``` r

chl <- data.frame(bin = modis$bin_num, n = modis$nobs, sumw = modis$weights,
                  sumwx = modis$chlor_a_sum, sumwx2 = modis$chlor_a_sum_squared)
```

## To a coarser grid

Replace each bin with its parent, and combine. With a factor of 12 there
are 360 rows, for bins of about 55 km.

``` r

coarse <- chl
coarse$bin <- parent_from_bin(chl$bin, nr, factor = 12)
coarse <- combine_stats(coarse)
nrow(coarse)
#> [1] 32946

## nothing is lost
c(sum(chl$n), sum(coarse$n))
#> [1] 22039969 22039969
```

The totals are the same, but individual bins only approximate binning
the original data on the coarser grid, see [Bins as a discrete global
grid](https://hypertidy.github.io/L3bin/articles/dggs.md).

## A global map

[`grid_from_bin()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
creates a matrix of pixels from the values in bins. By default it’s
global in longitude and latitude, with a row of pixels for each row of
bins. Chlorophyll is usually shown on a log scale.

``` r

m <- grid_from_bin(coarse$bin, log10(coarse$sumwx / coarse$sumw), 360)
dim(m)
#> [1] 360 720
coast <- do.call(cbind, maps::map(interior = FALSE, plot = FALSE)[1:2])

cols <- hcl.colors(64, "viridis")
zlim <- log10(c(0.03, 10))
squash <- function(x) {
  x[] <- pmin(pmax(x, zlim[1]), zlim[2])
  x
}
ximage::ximage(squash(m), extent = attr(m, "extent"), col = cols, zlim = zlim,
               asp = 1, xlab = "lon", ylab = "lat")
lines(coast)
```

![](statistics_files/figure-html/global-1.png)

## A polar map

With a `crs` the pixels can be in any map projection. Each pixel gets
the value of the bin at its centre, so the original bins can be used
directly.

``` r

crs <- "+proj=laea +lat_0=-90 +lon_0=147"
m <- grid_from_bin(chl$bin, log10(chl$sumwx / chl$sumw), nr,
                   dimension = c(1000, 1000), extent = c(-1, 1, -1, 1) * 6e6, crs = crs)
ximage::ximage(squash(m), extent = attr(m, "extent"), col = cols, zlim = zlim,
               asp = 1, axes = FALSE, xlab = "", ylab = "")
south <- coast
south[which(south[, 2] > -20), ] <- NA
lines(PROJ::proj_trans(south, crs, source = "OGC:CRS84"))
at <- c(0.03, 0.1, 0.3, 1, 3, 10)
legend("bottomleft", title = "mg/m3", legend = at, bg = "white",
       fill = cols[1 + round(63 * (log10(at) - zlim[1]) / diff(zlim))])
```

![](statistics_files/figure-html/polar-1.png)

The gaps are cloud, sea ice, the space between satellite passes, and
land.

For many days on the same map, find the bin for each pixel once with
[`bin_from_grid()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md),
and look up each day with
[`match()`](https://rdrr.io/r/base/match.html).

``` r

pixel <- bin_from_grid(nr, dimension = c(1000, 1000), extent = c(-1, 1, -1, 1) * 6e6, crs = crs)
again <- matrix((chl$sumwx / chl$sumw)[match(pixel, chl$bin)], 1000, byrow = TRUE)
all.equal(log10(again), m, check.attributes = FALSE)
#> [1] TRUE
```
