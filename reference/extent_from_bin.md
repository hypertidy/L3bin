# Bin boundaries from bin number

Calculate the longitude and latitude edges of bins from bin number.

## Usage

``` r
extent_from_bin(bin, NUMROWS)
```

## Arguments

- bin:

  bin number

- NUMROWS:

  number of rows in the grid

## Value

matrix with columns xmin, xmax, ymin, ymax (`NA` where `bin` is missing)

## Details

Compare to
[`lonlat_from_bin()`](https://hypertidy.github.io/L3bin/reference/lonlat_from_bin.md),
which returns only the centre of each bin.

This function previously lived in sosoc/croc where it is called
bin2bounds

## Examples

``` r
bins <- L3bin(NUMROWS = 12)
ex <- extent_from_bin(1:bins$totbins, 12)
plot(range(ex[,1:2]), range(ex[,3:4]), type = "n", asp = 1)
points(lonlat_from_bin(1:bins$totbins, 12), pch = "+", cex = .8)
rect(ex[,1], ex[,3], ex[,2], ex[,4])
```
