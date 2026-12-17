# Assemble the first research evidence package

Before another detector comparison, a curator must identify the athlete, event and recording sessions, and an independent qualified coach must supply genuine labels. The [promotion sequence](ROADMAP.md#research-promotion-sequence) remains authoritative. This research-only tool connects the existing [dataset split safeguards](DATASETS.md) and [feedback collection workflow](FEEDBACK_REVIEW.md), so a review package cannot silently mix different inputs or count a copied judgment twice.

**Current result: blocked.** The [December 17 audit](experiments/Research-Intake-20261217.md) found all 436 inventoried sources still quarantined and zero genuine feedback entries. The tool and its tests close the intake-software gap; they do not close issue #3 or establish better contact timing, implement localization or learning.

The [human handoff](RESEARCH_HANDOFF.md) identifies the existing local packets, the exact missing inputs for each gate and the order in which to supply them.

## Collect and bind the inputs

1. Follow [the dataset guide](DATASETS.md#3-review-provenance-before-a-study) to review recording/session/derivative relationships. Preserve historical exposure and all prior frozen plans. A re-encode, excerpt or previously opened reference cannot become an independent unseen test source.
2. Confirm athlete and event identities using actual source records and human review. Use private stable IDs; the tool never recognizes people or guesses identities from filenames. Keep evidence of who reviewed the claims and when.
3. Use the [local feedback review tool](FEEDBACK_REVIEW.md) to obtain real red/green stroke judgments from a qualified coach independent of model development. Record uncertainty separately; uncertain labels remain in the package and are excluded from usable counts. Leave absent judgments absent. Do not open test footage through this workflow: test labels require the separate frozen protocol and opening policy.
4. Freeze the reviewed split with `splits.py plan`, then prepare the supplemental review. All supplied feedback must fall within the declared scope. Optional repeated `--source FULL_SHA256` selects a smaller, explicit intake scope; otherwise the scope is the entire inventory. Pass the same source selection to **both** `prepare` and `audit`. Selection is not a claim of representative sampling.

From the repository root, using exact private input files:

```sh
python3 tools/datasets/evidence.py prepare \
  --inventory research-data/my-inventory/inventory.json \
  --provenance research-data/reviewed-provenance.json \
  --plan research-data/my-study/split.json \
  --feedback research-data/coach-feedback.json \
  --output research-data/intake-01
```

Supply every `--prior-plan` used to create the split. The tool recomputes the split, including input hashes and safeguards, before producing `review-template.json`. It reads metadata only, works with the media drive offline, and never changes the source files. It does not rehash the original footage or establish that it is still available. Output must be a new directory outside the inventory's source tree, including through symlinked parents.

## Complete the private review

Copy `review-template.json` to `review.json` before editing. `research-evidence-review/1` contains:

| Field | Required human evidence |
|---|---|
| `inputs` | Exact inventory/provenance/split/feedback/prior-plan SHA-256 bindings; do not edit these to disguise changed evidence |
| `evidence_kind` | Change `unconfirmed` to `real` only for genuine evidence; synthetic fixtures cannot count as usable labels |
| `sources[sha256]` | `reviewed: true`, nonempty `athlete_ids` and `event_ids`, `reviewer_id`, timezone-aware `reviewed_at`, and `evidence` identifying the confirmation record |
| `reviewers[author_id]` | `independent_of_model_development: true`, `qualification_reviewed: true`, `reviewed_by`, timezone-aware `reviewed_at`, and the supporting `evidence` |
| `labels[feedback_id]` | `reviewed: true`, `uncertainty: clear` or `uncertain`, `reviewer_id`, timezone-aware `reviewed_at`, and supporting `evidence` |

Reviewers attest facts supported by real records; software cannot establish their credentials or truthfulness. Athlete/session names, credentials and explanations remain private. The original `coach-feedback/1` entries keep source/event/author/reviewer/time, a complete source-relative stroke interval, attribute, judgment and partition. No existing export or app schema changes.

The supplemental label review cannot repair a wrong source, event or stroke span. Correct the original judgment with its real reviewer, export again, and prepare a new review bound to those new bytes. Keep the superseded evidence. Source/session changes also require a fresh split validated with all prior plans.

## Audit the package

```sh
python3 tools/datasets/evidence.py audit \
  --inventory research-data/my-inventory/inventory.json \
  --provenance research-data/reviewed-provenance.json \
  --plan research-data/my-study/split.json \
  --feedback research-data/coach-feedback.json \
  --review research-data/intake-01/review.json \
  --output research-data/intake-audit-01
```

Use the same prior-plan and source-selection arguments. Without `--source`, the audit requires every inventory source, even if some have no feedback. Deleting an unlabelled source from `review.json` cannot silently narrow the audited population. Explicit reviewer-chosen subsets must exactly match the review's source keys; unknown or duplicate selections are refused. They do not change the frozen split, authorize a smaller holdout or imply representative sampling. `scope_sha256` hashes the sorted full source IDs joined by newlines, without a trailing newline, so reports distinguish equal-sized subsets without disclosing IDs. This fingerprints an explicit selection, not sampling quality or a pre-registered population.

Exit `0` means **structurally reviewable**, `3` means **blocked** with an aggregate `report.json`, and `2` means **refused** because the inputs, bindings or output location are invalid. Existing output directories are never overwritten. Review input hashes change even for whitespace edits.

The report counts scoped sources, reviewed identities, split assignments, feedback, uncertain labels, usable labels and represented source/session IDs. Blocker counts can overlap. Every scoped source needs a usable independent label for structural completeness; this minimal requirement is **not** a sufficient sample-size criterion. Identical source/event/span/attribute judgments are refused, including conflicting labels; resolve disagreement explicitly rather than counting copies. Test-source labels always block this intake path pending the separate frozen opening protocol. Quarantine, missing identity, mismatched event/partition and unreviewed authorship/uncertainty fail closed.

Public reports omit source paths, athlete names, reviewer names and free-text evidence. Inspect the aggregate before publishing it. Keep the exact private inputs and review alongside it so a trusted reviewer can reproduce the result.

The feedback file is bound byte-for-byte. Its `packet_reference_sha256` is checked for a valid SHA-256 shape, but this metadata-only tool does not load the original packet/reference or prove who created a judgment. A trusted reviewer must retain and check that producer packet/reference, source hashes, event/partition mapping and author records. Neither that field nor an intake report authenticates human identity or establishes a chain of custody by itself.

A `reviewable` report is only ready for human inspection. It never authorizes training, test opening, bounded updates or product promotion. Next, freeze the baseline, numeric metrics/acceptance thresholds and test-opening policy; independently measure contact precision/recall and timing error, implement localization versus the grip proxy, and failures/abstentions. The later no-update comparison and coaching outcomes remain separate gates.

## Verify the software

```sh
python3 -m unittest discover -s tools/datasets -v
python3 scripts/check_links.py
```

The tests use explicitly synthetic identities and labels. They exercise evidence binding, unknown and quarantined sources, missing/uncertain feedback, copied judgments, partition/event mismatch, invalid spans, absent reviewer independence, test-opening refusal, private-report redaction, offline audit, prior-plan preservation, tampering, output overwrite refusal and silent scope reduction. These software checks do not create real research evidence.
