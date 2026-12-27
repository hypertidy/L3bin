# Package index

## Grid

The bin scheme for a number of rows.

- [`L3bin()`](https://hypertidy.github.io/L3bin/reference/L3bin.md) :
  Bin scheme for a number of rows
- [`crop_bins()`](https://hypertidy.github.io/L3bin/reference/crop_bins.md)
  : Bins within an extent

## Lookup

Convert between longitude and latitude and bins.

- [`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md)
  : Bin number from longitude and latitude
- [`lonlat_from_bin()`](https://hypertidy.github.io/L3bin/reference/lonlat_from_bin.md)
  : Longitude and latitude from bin number
- [`extent_from_bin()`](https://hypertidy.github.io/L3bin/reference/extent_from_bin.md)
  : Bin boundaries from bin number
- [`row_from_lat()`](https://hypertidy.github.io/L3bin/reference/row_from_lat.md)
  : Latitude to row

## Neighbours and resolutions

Relate bins to each other, and to finer and coarser grids.

- [`neighbours_from_bin()`](https://hypertidy.github.io/L3bin/reference/neighbours_from_bin.md)
  : Neighbouring bins from bin number
- [`parent_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
  [`children_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
  : Parent and child bins between grid resolutions

## Geometry

Bins as geometry vectors, for sf and other packages.

- [`xy_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  [`rct_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  [`polygon_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  : Bins as geometry vectors

## Statistics

Summaries of values in bins that can be added up later.

- [`bin_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
  [`combine_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
  : Bin statistics that can be combined

## Rasters

Regular grids of pixels from bins.

- [`bin_from_grid()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
  [`grid_from_bin()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
  : Bins on a regular grid
