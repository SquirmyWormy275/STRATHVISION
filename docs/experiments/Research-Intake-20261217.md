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

`python3 -m unittest discover -s tools/datasets -v` passed **45 tests**, including **14 new evidence-intake regressions**. The existing CI research job already runs this directory. `python3 scripts/check_links.py` and `git diff --check` pass. The synthetic tests verify software behavior only.

To advance the first two research gates, a curator must review source-session/derivative provenance and athlete/event identities, and a qualified independent coach must provide actual judgments with uncertainty and supporting records. The tool can then produce a structurally reviewable package. Sufficient sampling and human approval remain separate from structural validation.

Before measuring or promoting a candidate, freeze session-disjoint data, baseline, numeric acceptance criteria and a test-opening policy. Then measure contact precision/recall and timing error, implement localization against the grip proxy, and failures/abstentions; only later compare bounded updates with no-update controls. Existing 2/15 contact diagnostics, failed axe detectors, physical-device acceptance and unestablished learning benefit are unchanged.
