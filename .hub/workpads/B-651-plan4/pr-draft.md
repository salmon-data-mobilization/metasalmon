## What changed, and why

If a CSV file in a package was damaged, we'd often read it anyway and get something wrong, like gluing an extra cell onto the last value, or dropping the last row. Some files crashed R outright. Now every CSV in a package goes through one reader (`R/csv-read.R`) that either gets the file right or stops and tells you the file and the row.

- **What you'll see:** empty extra cells (say, a trailing comma on each row) are ignored. An extra cell with a value in it, a quote that never closes, or a NUL byte stops the read.
- **What stays:** a row that's too short still reads, and its warning now says which file and row.

<details>
<summary>Claude Opus 5.6</summary>

DETAILS

</details>

## Coherent batch

Lead ID/branch/workpad: B-651, `agent/B-651/a-7be84524845615c8`, `.hub/workpads/B-651.md`

Member IDs/handoff refs/workpads: B-663 and B-672, in the same branch and workpad

Acceptance matrix, final integrated checks/review, and strictest class: in the workpad.

## Did this pull request choose an ontology term?

- [x] No ontology term was chosen or changed here.

## Guards

- [x] No guard was relaxed. Tests of the inside of five deleted helper functions went with those functions, and the workpad lists each one and where its result is tested now.

## Mirror

- [x] It lands in metasalmonpy in the same stream: B-650 is merged there. B-673 is merged too. B-664 is owed and has what is left there.
