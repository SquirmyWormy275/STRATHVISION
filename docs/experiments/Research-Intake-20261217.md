# Research intake audit — December 17, 2026

**Task 7 remains blocked on real evidence.** This handover supplies a tested intake tool and a reproducible blocked-gate package. It does not satisfy the requested independent-label acceptance, improve a detector, or close [issue #3](https://github.com/SquirmyWormy275/STRATHVISION/issues/3).

The new [intake walkthrough](../RESEARCH_EVIDENCE.md) joins existing inventory/session safeguards to genuine feedback without changing the app or existing artifact formats. The aggregate [report](evaluation/research-intake-20261217/report.json) binds the exact private input files and the tool SHA-256. Its first-gate findings are:

| Evidence | Observed result |
|---|---:|
| Scope from the completed November 6 inventory | 436 sources |
| Sources with reviewed athlete/event identity in the new intake | 0 |
| Sources in quarantine under the original frozen split | 436 |
| Existing real feedback-export entries | 0 |
| Usable independent coach labels | 0 |
| Labelled, reviewed sessions | 0 |
| Intake status / process exit | `blocked` / `3` |

The new review template intentionally contains no claimed identity, qualifications or labels. Its absent identity attestations do not prove that no person could know an identity; they record what evidence this package currently has. The unchanged original provenance already lacks reviewed recording/session identities. The tool recomputed and validated its frozen split before the audit. It did not mount Seagate, read media, retrain, run CARNE ASADA or reinterpret old contact annotations as fresh holdout labels.

A read-only [packet audit](evaluation/research-intake-20261217/packets.json) also found zero judgments in the real 12-task pilot packet, its 12-task ready copy, and the 47-task population packet. Those are overlapping task inventories, not 71 independent examples. Two local UI-fixture packets contain synthetic judgments; they were excluded from the real audit. The media drive was offline during this audit. Archived inventory bindings establish which evidence was checked, not current source availability or verified backups.

The resumed review rechecked those exact packet hashes and confirmed that all 12, 12 and 47 local playback files are present. This was a metadata check, not decoding or integrity verification, and no review server was started. Issues #2 and #3 still contain no new observations. Existing repository annotations explicitly disclose single-agent engineering review, so they cannot supply the missing independent labels. The [human handoff](../RESEARCH_HANDOFF.md) names the available packets and required external artifacts for each gate.

An intake regression was found and repaired during review: deleting an unlabelled source from a prepared review could previously turn a partial package into `reviewable`. Audit now checks the full inventory by default; any subset must be explicitly supplied with `--source`, must match the review exactly, and gets an aggregate `scope_sha256`. The failing-before/fixed-after test preserves that case. Explicit subsets cannot release quarantined sources, change frozen partitions or make test labels usable. The [initial report](evaluation/research-intake-20261217/report-initial.json) is retained; rerunning the same private inputs with the fix reproduces every original count, blocker and input/review hash. The current report adds the scope fingerprint and records the revised tool hash.

## Later mounted-volume check

After the archived-input audit above, the owner identified the corpus on a distinct mounted Portable volume. A fresh full-file scan completed successfully on December 17. The [separate comparison and private curator handoff](Portable-Inventory-20261217.md) bind that inventory to the unchanged historical provenance and old frozen plan. This later check establishes current accessible video byte identity; it does not retroactively change the earlier offline observations or supply missing human evidence. All historical reports above are retained.

## Reproduce on the workstation

Run from the repository root. The original manifests and feedback stay private at their existing paths. These commands reserve a fresh private temporary directory, so repetitions preserve previous outputs:

```sh
SV_ARCHIVE="$HOME/Documents/ChatGPT/STRATHVISION/research-data"
SV_FEEDBACK="$HOME/Projects/CARNE ASADA/analysis/accuracy-round2-20261105/coach-feedback.json"
SV_EVIDENCE_RUN="$(mktemp -d "${TMPDIR:-/tmp}/strathvision-intake.XXXXXX")"
python3 tools/datasets/evidence.py prepare \
  --inventory "$SV_ARCHIVE/inventory-20261106/inventory.json" \
  --provenance "$SV_ARCHIVE/inventory-20261106-study/provenance.json" \
  --plan "$SV_ARCHIVE/inventory-20261106-study/split.json" \
  --feedback "$SV_FEEDBACK" \
  --output "$SV_EVIDENCE_RUN/prepared"
python3 tools/datasets/evidence.py audit \
  --inventory "$SV_ARCHIVE/inventory-20261106/inventory.json" \
  --provenance "$SV_ARCHIVE/inventory-20261106-study/provenance.json" \
  --plan "$SV_ARCHIVE/inventory-20261106-study/split.json" \
  --feedback "$SV_FEEDBACK" \
  --review "$SV_EVIDENCE_RUN/prepared/review-template.json" \
  --output "$SV_EVIDENCE_RUN/audited"
# Expected audit exit: 3. Inspect "$SV_EVIDENCE_RUN/audited/report.json".
```

The unchanged archived inputs reproduce the published report exactly on this tool revision. Copying this public repository alone does not provide the private inputs. A new genuine review or export must produce a new bound package; do not edit hashes to force old reviews to match.

## Verification and remaining gates

`python3 -m unittest discover -s tools/datasets -v` passed **50 tests**, including **19 evidence-intake regressions**. The existing CI research job already runs this directory. `python3 scripts/check_links.py` and `git diff --check` pass. The synthetic tests verify software behavior only.

For the initial PR head `5f10c28`, all eight active jobs in [builds run 50096799925](https://github.com/SquirmyWormy275/STRATHVISION/actions/runs/50096799925) passed, including the research suite, app/engine tests, synthetic training compatibility and five platform builds. TestFlight correctly skipped. [UI review evidence](https://github.com/SquirmyWormy275/STRATHVISION/actions/runs/50096799554) passed; optional UI diagnostics skipped. These results cover that earlier head, not the subsequent scope fix or physical devices; the PR displays checks for each later revision.

To advance the first two research gates, a curator must review source-session/derivative provenance and athlete/event identities, and a qualified independent coach must provide actual judgments with uncertainty and supporting records. The tool can then produce a structurally reviewable package. Sufficient sampling and human approval remain separate from structural validation.

Before measuring or promoting a candidate, freeze session-disjoint data, baseline, numeric acceptance criteria and a test-opening policy. Then measure contact precision/recall and timing error, implement localization against the grip proxy, and failures/abstentions; only later compare bounded updates with no-update controls. Existing 2/15 contact diagnostics, failed axe detectors, physical-device acceptance and unestablished learning benefit are unchanged.
