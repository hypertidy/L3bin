# Geometry and reprojection

The [wk](https://paleolimbot.github.io/wk/) package provides simple
geometry vectors that other packages can use and convert.

- [`xy_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  gives the centres of bins.
- [`rct_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  gives rectangles in longitude and latitude.
- [`polygon_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  gives polygons, with options for extra points along the edges.

``` r

library(L3bin)
nr <- 12
xy_from_bin(1:3, nr)
#> <wk_xy[3] with CRS=OGC:CRS84>
#> [1] (-120 -82.5) (   0 -82.5) ( 120 -82.5)
rct_from_bin(1:3, nr)
#> <wk_rct[3] with CRS=OGC:CRS84>
#> [1] [-180 -90 -60 -75] [ -60 -90  60 -75] [  60 -90 180 -75]
```

Packages with wk support, such as sf and s2, can convert these.

``` r

sf::st_as_sfc(rct_from_bin(1:3, nr))
#> Geometry set for 3 features 
#> Geometry type: POLYGON
#> Dimension:     XY
#> Bounding box:  xmin: -180 ymin: -90 xmax: 180 ymax: -75
#> Geodetic CRS:  WGS 84 (CRS84)
#> POLYGON ((-180 -90, -60 -90, -60 -75, -180 -75,...
#> POLYGON ((-60 -90, 60 -90, 60 -75, -60 -75, -60...
#> POLYGON ((60 -90, 180 -90, 180 -75, 60 -75, 60 ...
```

## Reprojection

A bin has straight edges in longitude and latitude, but in a map
projection they can be curves. Extra points are needed for two different
reasons.

- The north and south edges are parallels, but tools that work on the
  sphere read an edge as a great circle. The `tolerance` of
  [`polygon_from_bin()`](https://hypertidy.github.io/L3bin/reference/xy_from_bin.md)
  adds points along the parallels, so that the edges are within that
  many metres.
- Any edge might be curved in the map projection.
  [bigcurve](https://hypertidy.github.io/bigcurve/) adds only the points
  that a projection needs.

[PROJ](https://hypertidy.github.io/PROJ/) then provides the
transformation for
[`wk::wk_transform()`](https://paleolimbot.github.io/wk/reference/wk_transform.html).

``` r

reproject_bins <- function(bin, NUMROWS, crs, tolerance = 1000) {
  pool <- wkpool::establish_topology(polygon_from_bin(bin, NUMROWS, tolerance = tolerance))
  pool <- bigcurve::densify(wkpool::merge_coincident(pool), crs, tolerance = tolerance)
  trans <- PROJ::proj_trans_create("OGC:CRS84", crs)
  wk::wk_set_crs(wk::wk_transform(wkpool::cycles_to_wkb(pool), trans), crs)
}

prj <- "+proj=laea +lat_0=-80"
nr <- 24
bins <- crop_bins(L3bin(nr), extent = c(100, 180, -90, -20))
coast <- do.call(cbind, maps::map(interior = FALSE, plot = FALSE)[1:2])

plot(reproject_bins(bins, nr, prj), border = "grey50")
lines(PROJ::proj_trans(coast, prj, source = "OGC:CRS84"))
```

![](geometry_files/figure-html/reproj-1.png)

This is for drawing or measuring the bins themselves. To make an image
from the values in many bins,
[`grid_from_bin()`](https://hypertidy.github.io/L3bin/reference/bin_from_grid.md)
is much faster, see [Statistics and
maps](https://hypertidy.github.io/L3bin/articles/statistics.md).

## Bins as a mesh

Bins in adjacent rows don’t line up, so the polygons of neighbouring
bins don’t usually have the same corners. Use `nodes = TRUE` to include
the corners from adjacent rows.

``` r

lengths(lapply(c(FALSE, TRUE), function(nodes) {
  wk::wk_coords(polygon_from_bin(100, nr, nodes = nodes))$x
}))
#> [1] 5 7
```

Neighbouring bins then share exactly the same edges, and
[wkpool](https://github.com/hypertidy/wkpool) can treat them as a mesh.
For example, edges inside a region are used by two bins, in opposite
directions, and removing them leaves the outline.

``` r

library(wkpool)
## a bin, its neighbours, and their neighbours
bin <- bin_from_lonlat(147, -42, nr)
for (i in 1:2) bin <- unique(c(bin, unlist(neighbours_from_bin(bin, nr))))

pool <- merge_coincident(establish_topology(polygon_from_bin(bin, nr, nodes = TRUE)))
edge <- pool_segments(pool)
inside <- paste(edge$.vx0, edge$.vx1) %in% paste(edge$.vx1, edge$.vx0)

plot(rct_from_bin(bin, nr), border = "grey70")
plot(arcs_to_wkb(pool[!inside]), add = TRUE, col = "firebrick", lwd = 3)
```

![](geometry_files/figure-html/mesh-1.png)

For the whole globe use `merge_coincident(pool, period_x = 360)` to join
the seam at longitude 180.
