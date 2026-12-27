# Parent and child bins between grid resolutions

Relate bins to those of a coarser grid (parent) or finer grid
(children), where the number of rows differs by an integer factor.

## Usage

``` r
parent_from_bin(bin, NUMROWS, factor = 2)

children_from_bin(bin, NUMROWS, factor = 2)
```

## Arguments

- bin:

  bin number

- NUMROWS:

  number of rows in the grid that `bin` belongs to. For
  `parent_from_bin()` this must be a multiple of `factor`

- factor:

  ratio of the number of rows in the finer grid to the coarser

## Value

`parent_from_bin()` returns a vector of bin numbers in the grid with
`NUMROWS / factor` rows.

`children_from_bin()` returns a list the same length as `bin`, each
element a vector of bin numbers in the grid with `NUMROWS * factor`
rows, in increasing order.

Missing bins give `NA`.

## Details

Rows nest exactly but bins do not, because the number of bins in each
row is rounded independently. The relationship is defined by bin centre:
the parent of a bin is the coarser bin that contains its centre. A
centre exactly on the edge between two bins belongs to the eastern one.

Each bin has exactly one parent, so bin sums and counts can be
aggregated without loss or double counting. A bin usually has `factor^2`
children but may have a few more or less, and children may extend beyond
the edge of their parent. Aggregated values are therefore an
approximation to binning the original data on the coarser grid.

## See also

[`neighbours_from_bin()`](https://hypertidy.github.io/L3bin/reference/neighbours_from_bin.md)

## Examples

``` r
parent_from_bin(1:20, 24)
#>  [1] 1 2 3 1 1 1 2 2 2 3 3 3 4 4 5 6 6 7 7 8
children_from_bin(1:2, 12)
#> [[1]]
#> [1] 1 4 5 6
#> 
#> [[2]]
#> [1] 2 7 8 9
#> 

## aggregate bin counts to a coarser grid
n <- rep(1, L3bin(24)$totbins)
tapply(n, parent_from_bin(seq_along(n), 24), sum)
#>   1   2   3   4   5   6   7   8   9  10  11  12  13  14  15  16  17  18  19  20 
#>   4   4   4   4   4   4   4   4   4   4   4   4   4   4   3   5   4   4   4   3 
#>  21  22  23  24  25  26  27  28  29  30  31  32  33  34  35  36  37  38  39  40 
#>   4   4   4   5   3   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4 
#>  41  42  43  44  45  46  47  48  49  50  51  52  53  54  55  56  57  58  59  60 
#>   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   3   5   4   4 
#>  61  62  63  64  65  66  67  68  69  70  71  72  73  74  75  76  77  78  79  80 
#>   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   3 
#>  81  82  83  84  85  86  87  88  89  90  91  92  93  94  95  96  97  98  99 100 
#>   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4 
#> 101 102 103 104 105 106 107 108 109 110 111 112 113 114 115 116 117 118 119 120 
#>   4   4   4   3   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4 
#> 121 122 123 124 125 126 127 128 129 130 131 132 133 134 135 136 137 138 139 140 
#>   4   4   4   4   4   4   3   5   4   4   4   4   4   4   4   4   4   4   4   4 
#> 141 142 143 144 145 146 147 148 149 150 151 152 153 154 155 156 157 158 159 160 
#>   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   4   3 
#> 161 162 163 164 165 166 167 168 169 170 171 172 173 174 175 176 177 178 179 180 
#>   5   4   4   4   3   4   4   4   5   3   4   4   4   4   4   4   4   4   4   4 
#> 181 182 183 184 
#>   4   4   4   4 
```
