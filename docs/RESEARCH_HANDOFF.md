# Human inputs needed for the next research gate

The software is ready to receive evidence. **Real identity/session review and independent coach labels are still missing.** The December 17 recheck found no new judgments in the three existing real packets or feedback export; issues [#2](https://github.com/SquirmyWormy275/STRATHVISION/issues/2) and [#3](https://github.com/SquirmyWormy275/STRATHVISION/issues/3) contain no new acceptance observations. Existing contact/axe references describe themselves as single-agent engineering annotations, not independent coach evidence. Keep them as opened diagnostics.

## December 17 mounted-volume verification

A later [completed inventory and curator handoff](experiments/Portable-Inventory-20261217.md) verified the accessible Portable copy against the archived corpus: all 438 video hashes and 436 unique sources match. The new private packet preserves all prior exposure and quarantine groups. It adds current source-availability and byte-identity evidence; no real labels, reviewed identities or physical-device observations were added. Start with that packet’s `README.md` and metadata verifier before editing its separately named provenance working copy.

## What is available locally

The owner already has these private packets under `$HOME/Projects/CARNE ASADA/analysis/`. They overlap; do not sum their task counts as independent recordings.

| Packet directory | Tasks / genuine judgments | Local playback files present |
|---|---:|---:|
| `accuracy-round2-20261105/coach-review` | 12 / 0 | 12 |
| `accuracy-round2-20261105/coach-review-ready` | 12 / 0 | 12 |
| `native-population-20261105/review-all47` | 47 / 0 | 47 |

These are metadata/file-presence checks, not a fresh decode, original-media integrity check or acceptance of identity. Both `ui-fixture` and `review-ui-fixture` contain synthetic judgments and must stay excluded. No server or media viewer was started for this recheck.

The archived inventory, original unreviewed provenance and frozen quarantined split are under `$HOME/Documents/ChatGPT/STRATHVISION/research-data/`. The [audit commands](experiments/Research-Intake-20261217.md#reproduce-on-the-workstation) name the exact files. Preserve them; create separately named revisions. The inventory contains 436 sources, all quarantined, including 424 already opened and 12 with unknown exposure. The 12-source pilot is not the same set as those 12 unknown-exposure sources.

## Return these inputs, in order

| Gate / person | Exact artifact or observation required | Current stop condition |
|---|---|---|
| 1: source curator | A new private `footage-provenance/1` file with full source hashes, reviewed original recording/session IDs, derivative parent relationships, reviewer and supporting source records. Preserve actual prior exposure. Supply all previous split plans when validating the new split. | No sources have reviewed session provenance. Do not infer independence from filenames or different hashes. |
| 1: identity reviewer | The intake's `sources` rows with private athlete/event IDs, reviewer ID, timezone-aware review time and the real confirmation record. | No identity attestations are supplied. The tool does not recognize athletes or confirm events. |
| 2: qualified coach independent of model development | A genuine `coach-feedback/1` export, plus qualification/independence evidence and the intake's per-label uncertainty review. Complete source-relative stroke spans and actual author/reviewer identities are required. | All real packets/export are unlabelled. An agent cannot sign a coach's attestation or supply judgments for them. |
| 2: coach protocol review | A dated private review of event definitions, metric meanings, pack weights/gates and Springboard pocket/top-block separation. Record disagreements and unresolved definitions. | A red/green export alone does not document this review. |
| 3: study owner and independent evaluator | A frozen session-disjoint manifest, source/code/baseline hashes, sampling rationale, numeric acceptance criteria and a test-opening record/policy agreed before the holdout is observed. | An explicit intake subset is not a frozen study population. Opened references cannot become fresh holdout evidence. |
| 4: independent annotator/evaluator | Source-bound contact times/intervals, visible implement boxes, person/orientation observations and uncertainty under the frozen protocol; then denominators, precision/recall, timing error, localization versus grip proxy and failures/abstentions. See [observation fields](AXE_OBSERVATIONS.md). | Technique judgments are not contact timestamps or implement boxes. No detector comparison is authorized by intake completion. |
| 5: study owner and coach | A later controlled no-update versus bounded-update comparison on unseen sessions, with coach agreement, adverse changes and hull compliance. | No new zero-edit CARNE ASADA run can substitute for the missing preceding evidence. |
| Physical-device issue #2: device owner | Actual Android, Windows, macOS and signed physical iPhone observations, identified build/artifact hashes and redacted evidence for every step in the [device record](VALIDATION.md#physical-device-acceptance-record). | CI builds and simulator/native Linux tests do not supply those physical observations. The signed iPhone analysis retest remains open. |

## Start a real coach session after provenance review

First compare every packet source and `fit`/`evaluation` assignment with the reviewed split. Use an existing packet only if its sources are eligible and its assignments agree (`train` → `fit`, `validation` → `evaluation`). Do not relabel a packet's historical partition merely to pass intake. If its old grouping conflicts with reviewed session relationships, stop and prepare a separate correctly scoped packet, retaining the old packet and labels. Do not open test footage through this workflow; it requires the separate frozen opening protocol.

For an eligible existing packet, use the pinned environment in the [feedback guide](FEEDBACK_REVIEW.md). The server binds only to loopback and records judgments only after the coach confirms them:

```sh
SV_PY='/path/to/private-analysis/venv/bin/python'
SV_PACKET="$HOME/Projects/CARNE ASADA/analysis/accuracy-round2-20261105/coach-review-ready"
"$SV_PY" tools/carne_asada/feedback_review.py serve --directory "$SV_PACKET"
```

Before serving, save a dated private copy of `packet.json`; keep its playback files in place. Open the printed localhost URL, review the actual movement, leave unknown judgments absent and export to a new filename. Stop the server with Ctrl-C when finished. No upload, device mount or new learning run is required for the available local playback copies.

Finally, run [intake prepare and audit](RESEARCH_EVIDENCE.md) with the revised provenance/split, all prior plans, genuine export and completed private review. Supply the same explicit `--source` selection to both commands if using a subset. Preserve rejected and uncertain cases. A `reviewable` result permits human inspection only; all later research and physical-device gates retain their own required evidence.
