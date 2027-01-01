# NuSEDS estimate method crosswalk

Return a static crosswalk of NuSEDS `ESTIMATE_METHOD` values to the
canonical estimate-method families used by the Type 1–6 guidance.

## Usage

``` r
nuseds_estimate_method_crosswalk()
```

## Value

A tibble with columns `nuseds_value`, `method_family`,
`guidance_interpretation`, `ontology_term`, and `notes`.

## Details

The returned table tracks the legacy NuSEDS term, the canonical family
label, and linked ontology identifiers used in the current
implementation.

## Examples

``` r
nuseds_estimate_method_crosswalk()
#> # A tibble: 29 × 5
#>    nuseds_value         method_family guidance_interpretat…¹ ontology_term notes
#>    <chr>                <chr>         <chr>                  <chr>         <chr>
#>  1 Fence Count          FS            Enumeration device/mo… gcdfo:FixedS… ""
#>  2 Fixed Site Census    FS            Enumeration device/mo… gcdfo:FixedS… ""
#>  3 Resistivity Counter  FS            Enumeration device/mo… gcdfo:FixedS… "Enu…
#>  4 Video Counter        FS            Enumeration device/mo… gcdfo:FixedS… "Enu…
#>  5 Mark & Recapture: B… M             Mark-recapture estima… gcdfo:MarkRe… ""
#>  6 Mark & Recapture: J… M             Mark-recapture estima… gcdfo:MarkRe… ""
#>  7 Mark & Recapture: O… M             Mark-recapture estima… gcdfo:MarkRe… ""
#>  8 Mark & Recapture: P… M             Mark-recapture estima… gcdfo:MarkRe… ""
#>  9 Cumulative CPUE      P             CPUE index             gcdfo:Estima… "No …
#> 10 Redd Count           R             Redd-based estimation… gcdfo:ReddEx… ""
#> # ℹ 19 more rows
#> # ℹ abbreviated name: ¹​guidance_interpretation
```
