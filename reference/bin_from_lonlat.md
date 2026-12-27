# Generate bin number from longitude latitude.

Bin number from longitude and latitude for a given grid with NUMROWS
unique latitudes.

## Usage

``` r
bin_from_lonlat(lon, lat, NUMROWS)
```

## Arguments

- lon:

  longitude

- lat:

  latitude

- NUMROWS:

  number of rows in the grid

## Value

vector of bin numbers, integer unless the grid has too many bins (see
[`L3bin()`](https://hypertidy.github.io/L3bin/reference/L3bin.md)), and
`NA` where `lon` or `lat` is missing or infinite

## Details

Longitudes outside `[-180, 180]` are wrapped, and latitudes outside
`[-90, 90]` are clamped, as in the NASA reference code. Longitude 180
belongs to the last bin of its row, and -180 to the first. `lon` and
`lat` are recycled to the same length.

This function previously lived in sosoc/croc where it is called
lonlat2bin

## Examples

``` r
bin_from_lonlat(147, -42, 1024)
#> [1] 222154
bin_from_lonlat(c(0, 0, 0), c(-90, 0, 90), 1024)
#> [1]       2  668573 1335095
```
