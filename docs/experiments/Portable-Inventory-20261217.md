# Portable footage verification and curator handoff — December 17, 2026

A fresh read-only inventory of the mounted Portable copy completed at **17:47:01 UTC**, after the earlier [archived-input intake audit](Research-Intake-20261217.md). All extracted video payloads match the November 6 inventory. This closes the uncertainty about the current accessible copy's video byte identity; **research and physical-device acceptance remain blocked**.

The two inventories describe distinct volumes. Matching payload hashes establish identical bytes, not new recordings, independent sessions, unobserved examples or a verified backup. Original manifests, packets and results were preserved. Only aggregate evidence is published here; private source names, individual source IDs, volume identities and paths remain in the owner's packet.

| Check | Observed result |
|---|---:|
| Relative paths / file sizes / states / dispositions matching the archive | 468 / 468 |
| Verified video-file SHA-256 matches | 438 / 438 |
| Unique source SHA-256 matches | 436 / 436 |
| Duplicate video files | 2 |
| Unique video bytes | 53,754,657,634 |
| Unique video duration | 62,500.223842 seconds |
| Scan errors | 0 |
| Archives / downloader intermediates excluded from payload hashing | 9 / 21 |
| Prior exposure preserved | 424 opened, 12 unknown |
| Frozen split preserved | 436 quarantine; 0 train, validation or test |
| Reviewed session/athlete/event identities / real coach labels | 0 / 0 |

The [comparison aggregate](evaluation/portable-inventory-20261217/comparison.json) binds both complete inventory files, the unchanged provenance, previous split and empty feedback by artifact hashes. The new inventory SHA-256 is `d7fa60863b6996352f507475d599d81eb7617f86f2201eea10b3c5dc0b714cfb`. The new split is bound to that exact inventory and includes the old frozen split as a prior. Its group membership and exposure maps are identical to the historical plan. The fresh scanner's unreviewed/unknown template was deliberately not used to overwrite earlier opened exposure.

The scan streamed each candidate file to EOF for SHA-256 and probed media metadata, with the scanner's before/after signatures and final-tree checks. It neither fully decodes every frame nor validates excluded ZIP payloads. It did not view evaluation targets, infer identities, run models or produce coach judgments. No detector comparison or new CARNE ASADA learning run was performed.

## Private packet and exact verification

The owner has a new directory named `curator-portable-20261217` under their private research-data directory. Directories are mode `0700`; files are mode `0600`. Its `README.md` is the first step for a curator. It contains:

- Exact metadata copies, a checksum manifest, the preserved and new frozen plans, and a separately named editable provenance copy.
- A source ledger and private custody record linking the mounted copy by full source SHA-256 while retaining exposure and quarantine.
- The three original packet metadata snapshots and source mappings: 12, 12 and 47 tasks overlap into 47 unique, previously opened sources; every judgment remains absent. Historical event/partition fields are retained as unconfirmed historical fields.
- Exact tool copies, a metadata verifier, an unreviewed intake template and the [reproduced blocked report](evaluation/portable-inventory-20261217/intake-report.json).

Preparing the metadata packet did not copy, upload or view footage for annotation. The preceding inventory did open and read video files read-only for full-file hashing and metadata probes. Playback stays in its existing private directories. Its metadata snapshots cannot be served as video packets. The original packets may be used only after actual provenance review establishes eligibility and historical fit/evaluation assignments agree with the reviewed split.

To verify this delivered package without accessing a media drive:

```sh
SV_PACKET='/absolute/path/to/private/curator-portable-20261217'
python3 "$SV_PACKET/tools/verify_packet.py"
# Expected exit: 3, with metadata_verified=true and status=blocked.
```

The command verified 21 immutable artifact hashes, reconstructs both split bindings, compares file custody metadata and payload hashes, and reproduces every field of the published intake report. Exit `3` records missing evidence; an exception/exit `1` means integrity verification failed. The working provenance copy is intentionally excluded from the immutable manifest. Checksums detect changes relative to the packet; they do not authenticate a human assertion or provide a third-party signature. Copying the public repository alone does not supply these private inputs.

To reproduce the original inventory operation on the owner's already-mounted volume, select a **new** private output directory:

```sh
SV_FOOTAGE='/absolute/path/to/already-mounted/footage'
SV_VOLUME_UUID='the-verified-volume-uuid'
SV_RESCAN='/absolute/path/to/new/private/inventory'
python3 tools/datasets/inventory.py \
  --root "$SV_FOOTAGE" --expected-volume-uuid "$SV_VOLUME_UUID" \
  --output "$SV_RESCAN"
```

The December 17 scan exited `0` with `complete=true`. A new scan must pass independently; timestamps and filesystem metadata make its whole-manifest hash new even when source payloads match. This command never mounts a device. Preserve each completed inventory and compare full source hashes before binding a later copy to this lineage.

## What a real reviewer must supply

The curator must provide actual source/session/derivative records and athlete/event identity confirmation. The independent coach must supply genuine qualified judgments, uncertainty, independence and metric-definition review. The packet README gives the order: review the separate provenance copy, create a new plan with **both** applicable prior plans, verify packet eligibility, collect real labels, and only then prepare a new exact-input intake review. Do not patch old hashes, invent attestations or relabel historical partitions to pass.

The current full-scope audit remains `blocked`: 436 unresolved identities, 436 quarantined sources, no real-evidence attestation and zero usable independent labels. An explicitly chosen intake subset does not alter the frozen split, establish representativeness or authorize a smaller holdout. Test labels cannot pass this intake. Before detector evaluation, the study still needs a frozen session-disjoint protocol and independent contact/implement annotations. Actual identified-build physical-device observations remain required by [issue #2](https://github.com/SquirmyWormy275/STRATHVISION/issues/2); the mounted-media audit supplies none. [Issue #3](https://github.com/SquirmyWormy275/STRATHVISION/issues/3) remains open.

`python3 -m unittest discover -s tools/datasets -v` passed all **50 tests** on this revision. Relative documentation links, `git diff --check`, owner-only packet permissions and aggregate privacy checks also passed. These validate the software and delivered metadata; they do not replace the human gates above.
