# Dual-video workspace

Compare a reference and subject by aligning a visible event, playing it at reduced speed, and recording observations at the relevant frame. The [first-review walkthrough](../GETTING_STARTED.md) uses the bundled test clips.

## Watch and align

The reference stays above the subject at every width. The divider allocates space and the default framing fits each source. Double-tap a stage for a closer inspection, then return to the split. The floating dock fades during steady playback. Tap the footage or press Tab to bring the controls back, or choose **Pin controls**.

Use **Align** to pick a reference frame and subject frame, then choose **Link here**. Linked playback uses the saved offset and one timeline with a cue for each playhead. Unlink for independent seeking, or fine-tune the offset after linking. Frame-step controls appear when paused. The two decoders and the source frame cadence govern how closely the pictures track. [Playback implementation](../../apps/strathvision/lib/workspace/stage_player.dart) · [Review controller](../../apps/strathvision/lib/workspace/workspace_controller.dart)

## Replay and mark

Set a shared loop in **Review tools → Edit loop** to replay one movement. The loop uses the interval both sources can reach at their current offset. Zoom or pan either stage, or reset its fitted view. The pencil opens line, arrow and angle tools. Drawings follow their original source and frame through resizing, mirroring, and framing changes. **Grade a moment** opens human judgments and the selected event's attributes.

Closing a review saves its presentation state alongside the project. When a source changes or becomes unverifiable, old positions and drawings require a matching source revision before showing. [Presentation and annotation contract](../UI_REDESIGN_CONTRACT.md)

## Inspect optional analysis

**Analyze** opens a timed observation on the selected clip and keeps the videos visible. Use **Timing evidence** to inspect the measured phase and confidence, and **Evidence and settings** to see the detailed measurements, warnings and available reference profiles. Playback stays available during inference. [Style matching and evidence](Style-Matching.md) · [Acceptance checklist](../UI_REDESIGN_ACCEPTANCE.md)
