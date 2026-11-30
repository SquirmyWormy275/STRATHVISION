# Additive review-presentation contract

Authorized November 7, 2026. Existing Project JSON, feedback hashes, package exports, scoring and engine schemas retain their meanings. This record is local view state, not coaching evidence.

## Storage

Settings key `review.presentation.v1:<project_id>` holds an envelope with `lease`, `revision`, and `state`. State format:

```json
{
  "format": "review-presentation/1",
  "event": "pack/event",
  "schema": "metric-schema-version",
  "active_stage": "a",
  "attribute": "pack-defined attribute",
  "profile": "profile-id@version",
  "profile_chosen": true,
  "positions_ms": {"clip-id": 5860},
  "source_signatures": {"clip-id": "presentation-revision"},
  "stage_playheads": {
    "a": {"clip_id": "clip-id", "source_signature": "presentation-revision", "time_ms": 5860}
  },
  "split_fraction": 0.5,
  "controls_pinned": false,
  "source_views": {
    "clip-id": {"source_signature": "presentation-revision", "scale": 1.5, "pan_x": 0.1, "pan_y": 0}
  },
  "viewed_at": "2026-11-07T00:00:00.000Z"
}
```

This is illustrative, not observed athlete data. Event/schema/attribute/profile/date can be null. A chosen null profile explicitly means measurements only. Positions are nonnegative. Missing records default to manual video review; unknown/corrupt records cannot be silently overwritten. No SQL schema migration is needed; older versions ignore these settings keys.

Transactions, monotonic revisions and route leases reject old-session writes. Resume checkpoints never rewrite Project JSON, marks, sync, annotations, edited dates or undo history. Domain writes stay ordered. Failures remain retryable; leaving after a failed save needs an explicit choice.

## Restoration

Saved event plus exact schema governs its review. The library preference applies only to new reviews. Legacy context is not guessed; select an event before new marks/analysis. Changing event does not relabel historical feedback. Restore exact profile ID/version; a missing version cannot silently become newest.

Timestamps work without segmentation or inference. Paused native seek targets must be checked against decoder-reported position before marking/saving. Restore linked playback from one clock and the original offset. A changed/unverifiable source does not inherit an old position.

Presentation signatures use resolved path, size, modification/change metadata: ordinary stale-view detection, not proof against adversarial content restoration. They NEVER replace source SHA-256 for coaching marks, research or exports. Thumbnails are derived private cache files, not originals or package content.

## Unchanged boundaries

No model promotion, invented labels, scoring changes, transcription, named-person recognition, fabricated overlays or cloud/account dependency. Device, signing and independent coaching-evidence gates remain open unless separately observed.

## Footage-first review interactions

The review workspace always stacks the reference above the subject, including in wide windows. The divider allocates stage space, and double-tapping either stage temporarily inspects that clip alone. Returning restores the split and the player's current playheads. Default framing fits the whole video, with letterboxing where needed.

A translucent dock floats on the footage and houses play/pause, the existing speed choices, link state and tools. Swap, mirror and clip replacement are available through a compact menu. During steady playback, the dock, filenames, navigation and stage selection fade after a short delay. Tap the stage to reveal them. Pausing, seeking, aligning, drawing, keyboard focus and pinning keep controls available. Preserve keyboard and labelled accessibility paths to the essential actions. Fit controls to constrained windows and large text, with legible contrast over light and dark footage.

Linked review uses one timeline with position cues for both sources. Align opens independent seeking: set the matching event on the reference and subject, then choose **Link here** to store the observed offset. Allow unlinking, fine adjustment and relinking. Expose frame stepping when paused. A manually set linked loop uses the common playable interval and can be adjusted and cleared. The existing native player and measured drift rules govern synchronization.

Each stage supports explicit zoom and pan over the initially fitted frame, with **Reset view** and optional linking of subsequent zoom changes. Save per-source framing with the review. Presentation framing leaves the source file and metrics intact and conveys no claim of physical equivalence across viewpoints.

The pencil opens line, arrow and angle tools for the selected stage, with undo. Annotations use the source clip and verified frame/time plus normalized video coordinates. A single contextual observation may appear over the workspace on request, anchored to a review moment and with existing evidence and uncertainty available on demand. Dismiss it without losing either clip, playheads, loop or framing. Show grading and attributes only in marking mode, with existing grade provenance.

## Footage-first persistence and clocks

Additive presentation state stores the divider fraction, control pinning, per-source view transforms and an optional linked loop. Older records default to identity transforms, an even split and unpinned controls. `stage_playheads` preserves separate positions when both stages refer to one source. The original `positions_ms` and `source_signatures` remain the fallback for old records. View transforms contain finite bounded scale and normalized pan, keyed to clip identity with its saved source signature. The optional `linked_loop` contains `start_ms` and `end_ms` in the reference clock, `clip_a_id` and `clip_b_id`, `signature_a` and `signature_b`, and `offset_ms`. It applies to the ordered source pair and its saved offset. Its legal interval is the intersection of the reference duration with the subject duration shifted by the offset. Seek both playheads when wrapping. Revalidate on source, order, duration or link changes. Inspection, open menus, evidence detail and in-progress gestures are transient. Continue to honor lease/revision ordering and failed save recovery.

Project `visual_annotations[]` stores local geometry separately from text notes. Each record has `annotation_id`, `clip_id`, `source_signature`, verified `time_us`, optional decoder `frame_duration_us`, `kind` (`line`, `arrow` or `angle`), and `points` as two or three `[x, y]` pairs in the unit interval. An angle uses its middle point as the vertex. Coordinates refer to the decoder-oriented source image before user mirroring, zooming and panning, with origin at its top left. Apply the same transform and clipping to video and geometry. Render geometry only on the applicable source and frame, using decoder cadence where available. Preserve legacy text annotations and omit stale geometry when the source revision cannot be verified. Drawing remains separate from red/green grades and learning. The pencil palette can undo the latest drawing for the selected source, including after reopening.

## Footage-first acceptance

Validate phone portrait, phone landscape and desktop with real clips, including bright/dark, portrait or mismatched sources, short windows and large text. Compare rendered video area against the previous workspace using the same clips and viewport. Exercise guided alignment, slow playback, frame stepping, seeking, unlink/relink and saved playheads. Verify synchronized loop wrapping, pause, seek, clear and invalid overlap handling. Draw and undo on either stage after zoom/pan, resize, mirror and reopening. Verify touch targets, contrast, keyboard and accessibility labels, pinning, and observation dismissal. Check playback and scrubbing against the existing 60 fps target on representative hardware. Record physical-device, assistive technology and performance evidence separately from emulator, widget or desktop tests.
