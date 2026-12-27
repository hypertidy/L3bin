# Crop L3 init object with an extent

Crop L3 list, returns bins that fall within the extent.

## Usage

``` r
crop_bins(x, extent)
```

## Arguments

- x:

  L3bin object

- extent:

  vector of 'c(xmin, xmax, ymin, ymax)'

## Value

vector of bin numbers, in increasing order

## Details

The result covers the extent and is padded by up to one row to the north
and south, and by one bin at each end of every row, without padding
across the seam at longitude 180.

If `xmin` is greater than `xmax` the extent crosses the seam, so
`c(170, -170, -50, -40)` is the 20 degree wide region centred on
longitude 180. Longitudes outside `[-180, 180]` are wrapped, so
`c(170, 190, -50, -40)` is the same region.

This function previously lived in sosoc/croc where it is called
crop_init

## Examples

``` r
init <- L3bin(24)
crop_bins(init, c(100, 110, -50, -45))
#>  [1]  69  70  71  99 100 101 102 135 136 137 138
## crossing the seam
crop_bins(init, c(170, -170, -50, -45))
#>  [1]  49  50  74  75  76  77 106 107 108 109 110 142 143
```
