# STRATHVISION footage-first review UI handover

The nine proposals were authorized and implemented on the `implementation` branch in November 2026. This historical handover records the original design intent and acceptance plan. See the [current review contract](../UI_REDESIGN_CONTRACT.md) and [observed validation](../VALIDATION.md#footage-first-workspace-november-2026).

## Product direction

Make a small number of review actions exceptionally good: open two clips, align them, watch the movement repeatedly, and mark what matters. The two videos should occupy most of the screen. OnForm's useful comparison and visual explanation ideas are references, not a request to reproduce its broad feature set. See the [sourced OnForm review](../reviews/ONFORM_REVIEW.md) and the [current UI principles](../UI_UX_PRINCIPLES.md).

The user explicitly rejected the previous automatic side-by-side arrangement. **The default dual-video layout is always vertical: reference above, subject below, including on wide screens.** Controls should float translucently over the footage rather than reserve large permanent rows around it.

This handover covers the nine UI/UX ideas below. The separate narrated “explain this” recording idea is **excluded** from this requested handover.

## Nine proposed changes

1. **Stack the videos with an adjustable divider.** Keep the reference on top and the subject below. Let the viewer drag the divider to allocate space. Double-tap a stage for a temporary single-video inspection, then return to the same stacked arrangement and playheads. Fit the full video frame by default; never crop it silently. Portrait or mismatched aspect ratios can letterbox.

2. **Use one translucent floating dock.** Put play/pause, speed, link state, and a clear tools entry over the footage. Move less frequent actions such as swap, mirror, and replace clip into a compact menu. Keep targets large enough to tap, text/icons legible over bright and dark video, and the dock away from the central movement when practical. The dock must not consume a dedicated bottom control strip.

3. **Hide chrome while watching.** During uninterrupted playback, fade the dock, filenames, navigation, and stage selection treatment after a short delay. A tap reveals them immediately. Keep them visible while paused, scrubbing, aligning, drawing, or when the viewer pins controls. Playback remains operable with keyboard and accessibility controls; hiding visuals must not make the core actions undiscoverable.

4. **Use one linked timeline.** Once clips are linked, show one slim floating scrubber for both, with a simple position indicator for each source. Show individual timelines only during alignment or independent seeking. Reveal frame-step controls when paused. Retain the current slow-motion choices, but present speed as a single control rather than a permanent row of buttons.

5. **Make alignment a short guided action.** Tap **Align**, seek the top clip to a recognizable event, seek the bottom clip to the matching event, then tap **Link here**. Save the offset and show linked/unlinked state clearly. Allow independent seeking and fine offset adjustment later. Do not claim automatic or frame-perfect synchronization without evidence.

6. **Loop one movement in both clips.** Let the viewer set start and end handles on the linked timeline and repeatedly play that interval. The loop stays synchronized and is easy to clear. A manually selected interval is useful before any automatic stroke-boundary detection is reliable.

7. **Support comparison zoom and positioning.** Zoom and pan each stage to bring the subjects to a comparable visible size, with an obvious **Reset view** action. Optionally link subsequent zoom changes after the initial alignment. Persist view transforms with the review; keep the original video intact. Do not present two camera views as equivalent physical measurements merely because they look aligned.

8. **Add a small visual marking palette.** Start with a line, arrow, and angle tool on the selected stage. Open the palette only when the pencil is chosen, with undo close at hand. Bind marks to source clip, frame/time, and video coordinates so reopening, resizing, mirroring, or zooming does not move them to the wrong place. OnForm's [collapsible drawing toolbox](https://support.onform.com/article/88-finding-and-using-the-drawing-toolbox) is the interaction reference, not a required tool inventory.

9. **Show analysis and grading only in context.** Keep the videos visible when a reviewer requests an observation. Present one observation tied to a specific moment, with its evidence and uncertainty available on demand. Show red/green grading and attribute choices only in marking mode. Closing the observation returns to the same clips, positions, loop, and view. A small screen must not replace both videos with a full analysis panel as the default review state.

## Original implementation order

First deliver **1–5 together** as a coherent screen redesign: fixed stack, floating dock, watch mode, shared timeline, and alignment. These changes address the user's direct complaints and should be evaluated together on a phone and a desktop window. Then add looping and zoom, followed by visual marks and contextual analysis.

The baseline code chose a horizontal stage arrangement when the remaining viewport is sufficiently wide, while separate header, timeline, transport, and mark rows reduce the space left for video. Relevant starting points are [`workspace_screen.dart`](../../apps/strathvision/lib/screens/workspace_screen.dart) and [`workspace_widgets.dart`](../../apps/strathvision/lib/screens/workspace_widgets.dart). Existing playback, synchronization, marks, and resume behavior should survive the redesign.

## Review and acceptance checks

- On phone portrait, phone landscape, and desktop, two clips open vertically stacked and remain visible while normal playback controls are available. No breakpoint silently switches them side by side.
- Compare the percentage of usable screen area occupied by footage before and after the redesign. Inspect the actual rendered app with real video, including bright/dark and portrait sources, large text, and short windows.
- Align two real clips at a visible event, play at slow speed, frame-step, seek, unlink/relink, close, and reopen. Verify the saved offset and playheads.
- Play both videos through the same selected loop. Verify pause, seek, loop clear, and short or mismatched clip behavior.
- Zoom/pan, draw on either stage, resize the window, mirror, reopen, and undo. Verify the marks remain attached to the intended source and frame.
- Check touch target size, contrast, screen-reader labels, keyboard access, and the ability to pin controls. Auto-hiding must not trap a user away from an action.
- Check that overlays and animations do not degrade playback or scrubbing on target devices. The existing 60 fps target in [UI principles](../UI_UX_PRINCIPLES.md) remains the implementation bar, not an achieved result.

## Scope and contracts

The [execution plan](../EXECUTION_PLAN.md), [decisions](../DECISIONS.md), [interfaces](../INTERFACES.md), [architecture](../ARCHITECTURE.md), and [CARNE ASADA contract](../CARNE_ASADA.md) are binding. The review presentation and project interfaces define persisted drawing geometry, loops, view transforms and interaction rules. The existing iPhone/device acceptance and footage-preservation work recorded in [STATUS](STATUS.md) remain separate and unfinished.
