# Initialize values for a particular binning

Set up the basic values for the bin scheme for given number of rows.

## Usage

``` r
L3bin(NUMROWS = 2160)
```

## Arguments

- NUMROWS:

  number of rows in the grid

## Value

list with elements

- `NUMROWS` number of rows

- `latbin` centre latitude of each row, from south to north

- `numbin` number of bins in each row

- `basebin` bin number of the first bin in each row

- `totbins` total number of bins

## Details

Bin numbers in this package are integers for grids of up to 41068 rows.
Larger grids have more bins than the largest integer, `2^31 - 1`, and
their bin numbers are doubles.

This function previously lived in sosoc/croc where it is called initbin

## References

NASA OBPG, Integerized Sinusoidal Binning Scheme for Level 3 Data,
archived at <https://hypertidy.github.io/L3bin/articles/l3bins.html>
(original:
<https://oceancolor.gsfc.nasa.gov/resources/docs/format/l3bins/>).

## Examples

``` r
str(L3bin(1024))
#> List of 5
#>  $ NUMROWS: num 1024
#>  $ latbin : num [1:1024] -89.9 -89.7 -89.6 -89.4 -89.2 ...
#>  $ numbin : num [1:1024] 3 9 16 22 28 35 41 47 53 60 ...
#>  $ basebin: num [1:1024] 1 4 13 29 51 79 114 155 202 255 ...
#>  $ totbins: num 1335096
```
