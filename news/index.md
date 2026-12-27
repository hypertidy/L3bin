# Changelog

## L3bin (development version)

- New website articles: get started, bins as a discrete global grid,
  geometry and reprojection, and statistics and maps. The README is now
  a short introduction.

- New
  [`grid_from_bin()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
  creates a regular grid of values from values in bins, in longitude and
  latitude or a map projection.
  [`bin_from_grid()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
  gives the bin for each pixel, to use for many sets of values
  ([\#4](https://github.com/hypertidy/L3bin/issues/4)).

- [`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md)
  now gives `NA` for infinite latitudes, as it does for longitudes.
  Previously these were in the bins at the poles.

- New
  [`bin_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
  summarizes values in bins as counts, sums, and sums of squares, with
  optional weights. New
  [`combine_stats()`](https://hypertidy.github.io/L3bin/reference/bin_stats.md)
  adds these up over time, between files, or to a coarser grid
  ([\#4](https://github.com/hypertidy/L3bin/issues/4)).

## L3bin 0.3.0

- New
  [`xy_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md),
  [`rct_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  and
  [`polygon_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  create geometry vectors of bins with the wk package, for conversion to
  sf and other formats.
  [`polygon_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  can add points along the parallels, so that tools which read edges as
  great circles, such as s2 and bigcurve, keep the shape of the bins
  ([\#2](https://github.com/hypertidy/L3bin/issues/2)).

- `polygon_from_bin(nodes = TRUE)` includes the corners of bins in
  adjacent rows, so that neighbouring bins share exactly the same edges
  and form a mesh in topology tools such as wkpool.

- [`extent_from_bin()`](https://hypertidy.github.io/L3bin/reference/extent_from_bin.md)
  now gives exactly the same coordinates for edges shared by
  neighbouring bins. Previously they could differ by rounding error.

- L3bin now imports the wk package.

## L3bin 0.2.0

- New
  [`neighbours_from_bin()`](https://hypertidy.github.io/L3bin/reference/neighbours_from_bin.md)
  finds the bins adjacent to a bin, wrapping across the seam at
  longitude 180 and around the poles.

- New
  [`parent_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
  and
  [`children_from_bin()`](https://hypertidy.github.io/L3bin/reference/parent_from_bin.md)
  relate bins between grids whose number of rows differs by an integer
  factor. Bins don’t nest exactly, so the relationship is by bin centre.

- [`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md)
  now wraps longitudes outside `[-180, 180]` and clamps latitudes
  outside `[-90, 90]`, as the NASA reference code does. Previously these
  gave bins in the wrong place, or an error.

- [`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md)
  no longer returns `NA` at longitude 180 when `lat` is recycled, as in
  `bin_from_lonlat(c(0, 180), 0, 12)`.

- Grids of more than 41068 rows now work. Their bin numbers are returned
  as doubles, because they exceed the largest integer
  ([\#3](https://github.com/hypertidy/L3bin/issues/3)).

- [`lonlat_from_bin()`](https://hypertidy.github.io/L3bin/reference/lonlat_from_bin.md)
  and
  [`extent_from_bin()`](https://hypertidy.github.io/L3bin/reference/extent_from_bin.md)
  now give an error for bin numbers that aren’t in the grid, and `NA`
  for missing ones. Previously a bin of 0 misaligned the result.

- [`L3bin()`](https://hypertidy.github.io/L3bin/reference/L3bin.md) now
  gives an informative error if `NUMROWS` isn’t a positive whole number.

- [`crop_bins()`](https://hypertidy.github.io/L3bin/reference/crop_bins.md)
  now accepts extents that cross longitude 180, given with `xmin > xmax`
  (previously an error) or with longitudes beyond 180.

- [`crop_bins()`](https://hypertidy.github.io/L3bin/reference/crop_bins.md)
  now pads the eastern end of each row by one bin, as it always has the
  western end.

- [`crop_bins()`](https://hypertidy.github.io/L3bin/reference/crop_bins.md)
  no longer fails for extents too narrow in latitude to contain a row
  centre.

## L3bin 0.1.0

First versioned release, adding a version number, documentation
housekeeping and an archived copy of the scheme’s specification.

### Documentation

- The NASA OBPG page “Integerized Sinusoidal Binning Scheme for Level 3
  Data”
  (<https://oceancolor.gsfc.nasa.gov/resources/docs/format/l3bins/>) is
  no longer reliably available. An archived Markdown copy, with its
  figures and the raw MHTML capture, is now included under
  `inst/l3bins/`, recovered from the Wayback Machine capture of
  2026-01-06
  (<https://web.archive.org/web/20260106075308/https://oceancolor.gsfc.nasa.gov/resources/docs/format/l3bins/>).

- The archived page is also hosted on the package website as the article
  “Integerized Sinusoidal Binning Scheme for Level 3 Data”
  (<https://hypertidy.github.io/L3bin/articles/l3bins.html>).

- The package `URL`, the README and the
  [`L3bin()`](https://hypertidy.github.io/L3bin/reference/L3bin.md)
  reference now point to the archived copy rather than the original NASA
  page.

- The README credits the SeaWiFS L3 bin scheme as the inspiration for
  storing per-cell sums and sums of squares on a discrete global grid,
  as explored in mdsumner/trend.sst.

- The README warns that bin numbers are stored as integers, which
  overflow beyond roughly 41000 rows
  ([\#3](https://github.com/hypertidy/L3bin/issues/3)).

### Other changes

- [`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md)
  now keeps `lon = 180` in the last bin of its row. It previously
  returned the first bin of the next row, because the clamp at the
  antimeridian seam was commented out. This also affects
  [`crop_bins()`](https://hypertidy.github.io/L3bin/reference/crop_bins.md)
  for extents that reach 180.

- Added a testthat suite covering bin/lonlat round trips, grid
  structure, extents and cropping.

- GitHub Actions workflows updated to current versions.

- The default branch is now `main` (previously `master`).

- Fixed typos in the README and `DESCRIPTION`, and regenerated the
  documentation with roxygen2 8.1.0.

### Functions

The package provides
[`L3bin()`](https://hypertidy.github.io/L3bin/reference/L3bin.md),
[`bin_from_lonlat()`](https://hypertidy.github.io/L3bin/reference/bin_from_lonlat.md),
[`lonlat_from_bin()`](https://hypertidy.github.io/L3bin/reference/lonlat_from_bin.md),
[`extent_from_bin()`](https://hypertidy.github.io/L3bin/reference/extent_from_bin.md),
[`crop_bins()`](https://hypertidy.github.io/L3bin/reference/crop_bins.md)
and
[`row_from_lat()`](https://hypertidy.github.io/L3bin/reference/row_from_lat.md).
These were previously part of sosoc/croc.
