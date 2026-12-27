# Bin statistics that can be combined

Summarize values in bins as sums, which can be combined later over time,
between files, or to a coarser grid, without going back to the original
data.

## Usage

``` r
bin_stats(bin, value, weight = 1)

combine_stats(...)
```

## Arguments

- bin:

  bin number of each value, from
  [`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md)

- value:

  numeric vector of values, the same length as `bin`

- weight:

  weight for each value, zero or more, a single number or the same
  length as `bin`

- ...:

  data frames from `bin_stats()` or `combine_stats()`, or lists of them

## Value

data frame with a row for each bin that has values, in increasing order
of bin, and columns

- `bin` bin number

- `n` number of values

- `sumw` sum of weights

- `sumwx` sum of weight \* value

- `sumwx2` sum of weight \* value^2

Values are ignored where `bin` is missing, or `value` or `weight` isn't
finite. Any other columns given to `combine_stats()` are dropped.

## Details

`bin_stats()` stores the number of values in each bin, and the sums of
the weights, the values, and the squares of the values.
`combine_stats()` adds these up for each bin. Combining the statistics
for parts of a data set gives the same result as `bin_stats()` on all of
it, up to rounding error, in any order or grouping.

Statistics for each bin are then arithmetic on the columns:

- mean `sumwx / sumw`

- variance `sumwx2 / sumw - (sumwx / sumw)^2`, which can be very
  slightly negative from rounding error when the values are nearly equal

- without weights, the sample variance as given by
  [`stats::var()`](https://rdrr.io/r/stats/cor.html) is that variance
  multiplied by `n / (n - 1)`

Means and variances themselves can't be combined correctly, so keep the
sums.

Combine only statistics from the same grid. To aggregate to a coarser
grid replace the bin numbers using
[`parent_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
and then use `combine_stats()`, see the examples.

NASA Level 3 bin files store the same kind of sums. Their bin number,
nobs, weights, sum, and sum squared are the columns `bin`, `n`, `sumw`,
`sumwx`, and `sumwx2`.

## Examples

``` r
lon <- runif(1000, 140, 150)
lat <- runif(1000, -50, -40)
bin <- bin_from_lonlat(lon, lat, 48)
day1 <- bin_stats(bin, rnorm(1000, 10))
day2 <- bin_stats(bin, rnorm(1000, 12))

both <- combine_stats(day1, day2)
both$mean <- both$sumwx / both$sumw
head(both)
#>   bin   n sumw     sumwx   sumwx2     mean
#> 1 359  86   86  948.8621 10663.75 11.03328
#> 2 360 124  124 1366.6738 15283.65 11.02156
#> 3 424 154  154 1712.3555 19324.90 11.11919
#> 4 425 424  424 4679.6175 52529.14 11.03683
#> 5 426 216  216 2369.4088 26418.19 10.96949
#> 6 494 314  314 3459.7593 38746.18 11.01834

## aggregate to 24 rows
both$bin <- parent_from_bin(both$bin, 48)
combine_stats(both)
#>   bin   n sumw     sumwx     sumwx2
#> 1 104 664  664 7340.8351  82517.791
#> 2 105 340  340 3736.0827  41701.837
#> 3 139  26   26  289.3144   3263.930
#> 4 140 890  890 9798.7993 109698.351
#> 5 141  80   80  857.1607   9351.029
```
