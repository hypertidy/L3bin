# Neighbouring bins from bin number

Find the bins adjacent to each bin, treating the grid as a closed
sphere.

## Usage

``` r
neighbours_from_bin(bin, NUMROWS, corners = FALSE)
```

## Arguments

- bin:

  bin number

- NUMROWS:

  number of rows in the grid

- corners:

  include bins that touch only at a corner?

## Value

list the same length as `bin`, each element a vector of bin numbers in
increasing order (or `NA` where `bin` is missing)

## Details

Rows wrap, so the first and last bins of a row are neighbours across the
seam at longitude 180. The three bins of a polar row all meet at the
pole, and are neighbours of each other.

Rows have different numbers of bins, so the number of neighbours varies.
By default neighbours are bins that share an edge, use `corners = TRUE`
to include those that only touch at a corner.

## See also

[`parent_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md),
[`children_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)

## Examples

``` r
## first bin of a row, a neighbour of the last bin in that row
neighbours_from_bin(bin_from_lonlat(-180, 1, 12), 12)
#> [[1]]
#> [1]  69  94 116 117
#> 
neighbours_from_bin(1, 12, corners = TRUE)
#> [[1]]
#> [1]  2  3  4  5  6  7 12
#> 
```
