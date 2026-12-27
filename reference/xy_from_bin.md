# Bins as geometry vectors

Create wk geometry vectors from bin number: centre points, rectangles,
or polygons.

## Usage

``` r
xy_from_bin(bin, NUMROWS)

rct_from_bin(bin, NUMROWS)

polygon_from_bin(bin, NUMROWS, tolerance = NULL, nodes = FALSE)
```

## Arguments

- bin:

  bin number

- NUMROWS:

  number of rows in the grid

- tolerance:

  largest distance in metres allowed between a parallel and the great
  circles that follow it, or `NULL` to not add points

- nodes:

  include the corners of bins in the adjacent rows?

## Value

vector the same length as `bin`, missing where `bin` is missing

- `xy_from_bin()` a
  [`wk::xy()`](https://paleolimbot.github.io/wk/reference/xy.html)
  vector of bin centres

- `rct_from_bin()` a
  [`wk::rct()`](https://paleolimbot.github.io/wk/reference/rct.html)
  vector of bin boundaries

- `polygon_from_bin()` a
  [`wk::wkb()`](https://paleolimbot.github.io/wk/reference/wkb.html)
  vector of polygons

## Details

The wk package provides lightweight geometry vectors that other packages
understand, so the result can be converted with for example
[`sf::st_as_sfc()`](https://r-spatial.github.io/sf/reference/st_as_sfc.html).
All have the longitude latitude coordinate reference system
[`wk::wk_crs_longlat()`](https://paleolimbot.github.io/wk/reference/wk_crs_inherit.html).

`rct_from_bin()` is the most compact way to store bin boundaries.

The north and south edges of a bin are parallels of latitude, but tools
that work on the sphere, such as s2 and bigcurve, read the edge between
two points as a great circle. For the wide bins near the poles these are
very different. Set `tolerance` in `polygon_from_bin()` to add points
along the parallels, only as many as needed for great circles between
them to stay that close to the parallel. The east and west edges are
meridians, which are great circles already.

Bins in adjacent rows don't line up, so a bin edge along a parallel
usually has corners of other bins part way along it. With `nodes = TRUE`
those are included in the polygon. Bins then share whole edges with
their neighbours, with exactly the same coordinates (also when
`tolerance` is used), as needed for topology tools such as wkpool. The
seam at longitude 180 is still two separate edges, at -180 and 180.

To reproject bins, use `tolerance` and then
[`bigcurve::densify()`](https://hypertidy.github.io/bigcurve/reference/densify.html),
which adds the points needed for a particular map projection. The
transformation can be done with
[`wk::wk_transform()`](https://paleolimbot.github.io/wk/reference/wk_transform.html)
and
[`PROJ::proj_trans_create()`](https://hypertidy.github.io/PROJ/reference/proj_trans_create.html).

## See also

[`lonlat_from_bin()`](https://hypertidy.github.io/L3bin/reference/lonlat_from_bin.md)
and
[`extent_from_bin()`](https://hypertidy.github.io/L3bin/reference/extent_from_bin.md)
for the same values in a matrix

## Examples

``` r
xy_from_bin(1:3, 12)
#> <wk_xy[3] with CRS=OGC:CRS84>
#> [1] (-120 -82.5) (   0 -82.5) ( 120 -82.5)
rct_from_bin(1:3, 12)
#> <wk_rct[3] with CRS=OGC:CRS84>
#> [1] [-180 -90 -60 -75] [ -60 -90  60 -75] [  60 -90 180 -75]

bins <- crop_bins(L3bin(24), c(100, 180, -90, -20))
plot(rct_from_bin(bins, 24))
plot(xy_from_bin(bins, 24), add = TRUE, pch = "+")


polygon_from_bin(4, 12)
#> <wk_wkb[1] with CRS=OGC:CRS84>
#> [1] <POLYGON ((-180 -75, -140 -75, -140 -60, -180 -60, -180 -75))>
polygon_from_bin(4, 12, tolerance = 50000)
#> <wk_wkb[1] with CRS=OGC:CRS84>
#> [1] <POLYGON ((-180 -75, -160 -75, -140 -75, -140 -60, -160 -60, -180 -60...>
polygon_from_bin(4, 12, nodes = TRUE)
#> <wk_wkb[1] with CRS=OGC:CRS84>
#> [1] <POLYGON ((-180 -75, -140 -75, -140 -60, -156 -60, -180 -60, -180 -75...>
```
