# How a query was made: the targets of metasalmonpy for shared cases

Hub item B-623. `tests/testthat/test-query-basis.R` makes the semantic targets of the cases in `cases.json` with `suggest_semantics()` and compares them with `metasalmonpy.csv`, which holds the targets that metasalmonpy makes for the same cases: one row for each column and field, with the search role, the query, `target_query_basis` and `target_query_context`.

`metasalmonpy.csv` was written by metasalmonpy at commit `c6f6063`. It is a dated measurement of the other package, and not a copy that stays current by itself: write it again when metasalmonpy changes how it makes a query or names its basis, and when a case is added.

## Files

- `cases.json`: the cases. Each case has one or more tables. A table has `measurements` (column name to the dictionary fields that the case sets, or `null`), and can have `other` (columns that are no measurement, with their fields) and `units` (unit columns of the data, with their values).
- `metasalmonpy.csv`: the answer of metasalmonpy, in the order in which it makes the targets. An empty cell is a missing value.

## Write `metasalmonpy.csv` again

Save the script below as `basis.py`, and run it with a Python that has metasalmonpy installed, from the root of this repository:

```sh
python basis.py tests/testthat/fixtures/query-basis/cases.json tests/testthat/fixtures/query-basis/metasalmonpy.csv
```

Then name the commit of metasalmonpy in this file and in the test.

```python
"""Targets of suggest_semantics() for shared cases: one CSV row per (column, field)."""
import csv, json, sys, warnings
warnings.filterwarnings("ignore")
import pandas as pd
from metasalmonpy import infer_dictionary, suggest_semantics
cases = json.load(open(sys.argv[1], encoding="utf-8"))
def search(query, role=None, sources=None, **k): return pd.DataFrame()
out = []
for case, spec in cases.items():
    res, dic = {}, []
    for tid, t in spec.items():
        cols = {n: [1.5, 2.5, 3.5, 4.5, 5.5] for n in t["measurements"]}
        cols |= {n: ["a", "b", "a", "b", "a"] for n in t.get("other", {})}
        res[tid] = pd.DataFrame(cols | t.get("units", {}))
        d = infer_dictionary(res[tid], dataset_id="d1", table_id=tid)
        d["column_role"] = "attribute"
        d = d.set_index("column_name")
        for n, m in t["measurements"].items():
            d.loc[n, "column_role"] = "measurement"
            for f, v in (m or {}).items(): d.loc[n, f] = v
        for n, m in t.get("other", {}).items():
            for f, v in (m or {}).items(): d.loc[n, f] = v
        dic.append(d.reset_index())
    d = pd.concat(dic, ignore_index=True)
    s = suggest_semantics(res, d, search_fn=search)
    t = s.attrs["semantic_targets"]
    t = t[t["target_scope"] == "column"]
    for _, r in t.iterrows():
        out.append([case, r.table_id, r.column_name, r.target_sdp_field, r.search_role, r.search_query, r.target_query_basis, r.target_query_context])
w = csv.writer(open(sys.argv[2], "w", encoding="utf-8", newline=""), lineterminator="\n")
w.writerow("case,table_id,column_name,field,search_role,query,basis,context".split(","))
for r in out: w.writerow(["" if pd.isna(x) else x for x in r])
print(len(out))
```

The test builds each table as the script does: five numbers for a measurement column, five letters for another column, the given values for a unit column, then `infer_dictionary()`, the column role `attribute` for each column and `measurement` for the measurement columns, and the fields of the case.
