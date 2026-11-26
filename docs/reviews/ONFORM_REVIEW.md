# OnForm feature review and STRATHVISION comparison

Reviewed November 25, 2026. STRATHVISION application baseline: `ae34a54` on `implementation`. This is a product and source-code review, not a head-to-head performance benchmark.

**OnForm's strongest product advantage is the complete coaching loop: capture a useful moment, inspect it, explain it visually, deliver the explanation, and retrieve it during the next session. STRATHVISION implements part of the inspection step, but does not yet reproduce that loop.** Its local processing and inspectable research are meaningful distinctions; they do not compensate for missing everyday review tools or establish better coaching accuracy.

Start with the ranked assessment, then the implementation comparison and proposed acceptance checks. The proposals below do not amend the binding execution plan or authorize feature implementation.

## Scope and evidence

The review covers capture, playback, comparison, annotation, feedback, organization, sharing, offline operation, AI, hardware integrations, platforms, subscriptions, and usability. Sources are OnForm's current public product pages, dated support articles, and April 2026 golf model card. Coach subscription amounts were also observed in the live pricing page with one coach selected. These are vendor descriptions and vendor-reported measurements unless explicitly identified otherwise.

No authenticated OnForm mobile session was exercised. Touch latency, decoder behavior, export quality, battery use, crash frequency, accessibility in practice, and recognition accuracy on the user's footage remain untested. No account was created and no private footage was uploaded. This distinction matters: documentation establishes what OnForm offers, not how reliably every feature works on a particular device.

STRATHVISION findings come from its production review screen, controller, project schema, library, package exchange, voice subsystem, and existing validation records. The two pre-existing integration-test changes in the working tree were excluded. Existing test results are cited as historical evidence; no new application test run is claimed for this documentation review.

## Best features ranked for STRATHVISION's intended users

This ranking is my assessment of value for technique coaching, particularly woodchopping and lifting. It is not a customer popularity ranking.

| Rank | Feature | Why it deserves attention | Product implication |
|---|---|---|---|
| 1 | Narrated visual lessons | A coach can demonstrate exactly what to notice and leave something the athlete can replay. | Make a useful explanation easy to produce and consume. |
| 2 | Precise comparison and visual markup | Timing, body position, and movement differences become inspectable without trusting a model. | Complete the basic review surface before making AI the main attraction. |
| 3 | Buffered capture and camera controls | Useful footage begins at recording time; less trimming and less blur improve the whole session. | Treat input quality and capture effort as product concerns. |
| 4 | Athlete history and feedback delivery | A technically correct review has little value if the athlete cannot receive it or find it later. | Design the return visit and recipient experience. |
| 5 | Synchronized multi-angle capture | Two views of the same attempt can resolve ambiguity that separate attempts cannot. | Keep capture synchronization distinct from aligning two existing clips. |
| 6 | Persistent reference content and offline access | Coaches need examples available at the training site. | Make local availability obvious and dependable. |
| 7 | Sport-specific analysis with published limits | Domain-specific measurement is useful when its scope and errors are understood. | Require evidence for each sport and metric before promoting automated advice. |

### Narrated lessons are more valuable than an isolated voice note

OnForm records screen activity and microphone commentary while the coach reviews footage. Its documented workflow supports pausing the recording, drawing, comparing videos, saving the result, and returning it through chat. This creates a lesson the athlete can watch without reconstructing the coach's gestures. [Voiceover workflow](https://support.onform.com/article/96-voiceover-feature-explained), [comparison and overlay during narration](https://support.onform.com/article/72-how-to-record-a-voiceover).

For a chopping example, a coach could stop at entry, indicate the relevant position, compare a reference attempt, and explain the difference aloud. For a lift, the same mechanism could illustrate a position change between two attempts. These are proposed applications of the review tools, not claims about automated recognition of those sports.

The key product distinction is between **audio attached to footage**, **speech converted into a structured learning label**, and **a recording of a coach manipulating the footage while explaining it**. These are three different capabilities. STRATHVISION currently addresses the second on supported desktops; it lacks the third in its normal review flow.

### Comparison and annotation form a practical visual vocabulary

OnForm documents side-by-side viewing, video superposition, body skeleton tracking, joint-angle inspection, drawing, segment timing, and distance measurement calibrated against a known reference. [Analysis tools](https://support.onform.com/article/116-analysis-tools).

These tools serve different jobs. Side-by-side preserves each attempt's context. Superposition makes displacement easier to see. A drawn line or circle directs attention without requiring an algorithm to understand the scene. A timer quantifies an interval. A calibrated ruler gives scale within the chosen image plane; it should not be interpreted as unrestricted 3D measurement.

The iOS player also documents coarse and fine scrubbing, individual frame steps, looping, speeds from 1/8× to 2×, flipping, and rotation. Coach Cam can include the coach's own demonstration during a voiceover. [iOS player guide](https://support.onform.com/article/153-user-guide-onform-video-analysis-app).

OnForm's toolbox exposes a compact set of tools with selectable functions and colors, keeping frequently used choices nearby. That is a useful way to provide depth without displaying every control simultaneously. [Drawing toolbox](https://support.onform.com/article/88-finding-and-using-the-drawing-toolbox).

For STRATHVISION, the immediate missing benefit is the ability to point at the actual image. A timestamped text note does not perform that job. A future raw-video overlay should also be named distinctly from a model-generated counterfactual ghost: one is a viewing aid; the other makes an inference.

### Capture design removes repeated work

One-Tap uses configurable footage from before and after a tap. Auto-Detect captures supported swings or pitches into individual clips; manual, Bluetooth, voice, and Apple Watch controls cover other recording situations. The automatic modes are sport-specific, not a universal movement detector. [Recording modes](https://support.onform.com/article/101-recording-modes).

Buffered recording is especially worth considering for STRATHVISION because it can reduce the need to anticipate an action without first solving sport recognition. A full chopping heat and a single repetition need different capture windows, so presets would need field evaluation rather than blindly copying golf defaults.

OnForm exposes shutter speed and ISO. Faster exposure can reduce motion blur, with brightness/noise tradeoffs; raising frame rate alone does not ensure a sharp implement. [Camera controls and motion blur](https://onform.com/blog/eliminate-motion-blur/).

This has direct relevance to STRATHVISION's recorded failures. [Gurr pipeline findings](../experiments/Gurr-Pipeline-Findings.md) identify difficult footage and contact errors. Better capture guidance may improve inputs, but that benefit still needs measurement. Neither app can recover reliable physical evidence simply by presenting an unreadable frame more attractively.

### Multi-camera capture is separate from ordinary comparison

OnForm's mobile multicamera setup pairs iOS devices on a local network and transfers auxiliary views to the primary device with time alignment. Its older setup article requires matching accounts and app versions. That local transfer does not require internet access. [Multicamera setup](https://support.onform.com/article/109-how-to-use-the-multi-cam-feature-to-record-multiple-camera-angles-simultaneously).

The newer four-pane player can show four captured angles alongside its existing analysis controls. [Four-way player](https://support.onform.com/article/161-new-4-way-video-player).

For technique review, two simultaneous views answer a different question from two recordings taken at different times. They can help distinguish viewpoint effects from actual changes in motion. More panes also make each athlete smaller on a phone; two large, well-controlled views can be preferable to four small ones. That is a design tradeoff to test, not a reason to add four stages automatically.

The older setup article still contains a two-pane playback statement, an expired free-trial statement, and a 15-second recording limit. The newer player article establishes four-pane playback; the current duration limit for each capture mode requires in-app confirmation. Do not interpret the Pro plan's 60-minute recording allowance as proof that every multicamera mode supports an hour.

### Organization supports the next coaching session

OnForm separates individual relationships, team spaces, and collections of relationships. An individual space can include parents or other coaches; collections support grouped communication with private replies. Team capture can identify successive athletes without repeatedly leaving the camera. [Organization model](https://support.onform.com/article/100-when-to-use-individuals-teams-or-collections-to-stay-organized).

Titles and tags help retrieve a particular technique or attempt later. OnForm's published softball workflow illustrates finding clips by pitch type instead of scrolling through a large library. [Tagging and retrieval example](https://onform.com/blog/highlights-from-the-triple-crown-sports-p5-fastpitch-tournament/).

STRATHVISION should borrow the purpose—rapidly returning to the right athlete, session, attempt, and explanation—without necessarily borrowing the full organizational hierarchy. The user's preference is a calm footage-first interface. An academy administration system is a separate product commitment.

### Sharing completes the lesson

OnForm supports in-app delivery and external links or exported media. A recipient can view a shared link without installing the app, but the external experience does not reproduce all of the app's interactive comparison controls. It also supports supporting files such as PDFs. [Sharing routes and recipient limitations](https://onform.com/blog/3-ways-to-share-videos-with-onform/).

A rendered lesson and an editable review project are different deliverables. A self-contained video preserves what the coach showed; an editable project allows further investigation but needs compatible software and media. STRATHVISION's model package transfer currently delivers neither a general narrated-video lesson nor the complete source footage needed to reconstruct one.

## Advanced analysis and its evidence

OnForm's golf 3D feature reconstructs and displays movement, with twelve body metrics covering torso/pelvis motion, relative rotation, and tempo. It can work with appropriately recorded imported footage, although camera placement is consequential. The documentation identifies full swings at 120 or 240 fps, suitable framing, and face-on capture as the principal measurement workflow. [3D usage and metric definitions](https://support.onform.com/article/168-using-3d-data-and-visualization).

Computation works offline after the models are installed. Putting and chipping are not supported by the cited FAQ. That scope matters more than a general claim that an app has “3D AI.” [3D FAQ](https://support.onform.com/article/177-3d-faqs).

The April 13, 2026 model card reports:

| Evaluation | Vendor-reported evidence | Interpretation |
|---|---|---|
| Internal comparison | 190 swings, 3 athletes; pelvis-turn MAE 3.4° at the top and 3.1° at impact | Repeated swings do not create a large independent athlete sample. |
| External-system comparison | 36 swings, 4 athletes; torso-turn MAE 4.1° at the top and 6.4° at impact | This is vendor-reported comparison with external equipment, not an independently reproduced trial. |
| Kinematic ordering | 94.6% agreement on evaluated swings; evaluation dataset described as 123 swings from 3 professionals | Near-simultaneous reference peaks were excluded; the percentage must retain that qualification. |

The card also identifies the club velocity estimate as a 2D approximation. Its professional reference ranges are contextual rather than mandatory technique targets. [Model card, sections 6–8](https://onform.com/wp-content/uploads/2026/04/Onform-3D-Golf-Swing-Pose-Estimation-Model_Apr-13-2026-v2.pdf).

My assessment: publishing definitions, errors, cohort sizes, and exclusions is a substantive strength. These measurements do not demonstrate golf coaching outcomes, generalization to arbitrary sports, or accuracy on crowded chopping footage. STRATHVISION should match that transparency and evaluate its own intended population. Its current grip-derived implement position is not equivalent to an observed axe head or barbell path.

I found no documented OnForm equivalent of STRATHVISION's exact bounded, versioned CARNE ASADA learning mechanism in the reviewed sources. This is a documentation finding, not proof about OnForm's proprietary internals. STRATHVISION's learning advantage remains a hypothesis until a controlled evaluation demonstrates it.

## Hardware and business features

OnForm lists launch-monitor and radar integrations, UVC cameras, staff administration, scheduled messaging, and Control iPad among its broader product capabilities. The iOS guide additionally describes Calendly/Acuity booking connections and reassignment of athletes when staff change. [Pricing feature matrix](https://onform.com/pricing/), [administration and calendar guide](https://support.onform.com/article/153-user-guide-onform-video-analysis-app).

Multi-Cam MAX is a distinct studio offering: compatible fixed cameras connect through a Windows PC and deliver footage to an iPad. The product page lists OptiTrack, FLIR, and IDS, up to four cameras per bay, and capture up to 500 fps with supported hardware. Advertised starting prices are $499 for an upgrade and $999 for a single-camera installation; subscriptions and the exact configuration matter. [Multi-Cam MAX](https://onform.com/multi-cam-max/).

These are meaningful for established facilities. They are low priorities for STRATHVISION's first useful coaching experience. A Windows camera connector also should not be mistaken for a complete Windows editing client.

## Platforms and subscriptions

### Platform differences are substantial

| Surface | Documented scope | Consequence |
|---|---|---|
| iPhone/iPad | Broadest capture, analysis, integrations, and feedback capabilities | Primary platform for assessing the complete product. |
| Android | Recording, comparison, voiceover, chat, and workspaces; fewer drawing tools | Useful participation, but not iOS feature parity. |
| Android advanced features | The comparison table excludes skeleton/3D tracking, multicamera capture, auto-detect, Coach Cam, and several integrations | A coach using Android cannot assume an iOS demonstration applies. |
| Web companion | Import/export/viewing, chat, and limited voiceover | Desktop access is not equivalent to the mobile analysis surface. |

Source: [Android guide and platform matrix, updated September 23, 2026](https://support.onform.com/article/183-android-key-concepts-and-user-guide-for-coaches). Its prose and matrix disagree on some secondary capabilities, including search. Minimum supported OS versions and Apple-silicon Mac parity should be checked against the actual install listing and build; recommendations in help articles are not necessarily installation minimums.

### Published US subscription prices

USD before tax; one coach, undiscounted public pricing. Coach monthly and annual amounts were observed in the live selector. Athlete amounts come from the same page's published price table, not a completed checkout.

| Plan | Monthly | Annual |
|---|---:|---:|
| Coach Basic | $19.99 | $199.99 |
| Coach Standard | $39.99 | $399.99 |
| Coach Pro | $59.99 | $599.99 |
| Individual Standard | $9.99 | $99.99 |
| Individual Premium | $14.99 | $149.99 |

Basic lists 2,000 videos and 20 monthly voiceovers. Standard removes those limits and includes two-angle capture; Pro adds four-angle capture and advanced golf tools. Individual Standard lists 1,000 personal videos/five monthly voiceovers; Premium lists 5,000/twenty. A 14-day trial is advertised. [Current pricing](https://onform.com/pricing/).

Connected athletes retain free core participation under a paid coach. The April 2026 tier transition also ended blanket free Android use; existing paid subscribers have specific renewal protections. Older Pro prices and introductory offers should not replace the live amounts above. [Tier-transition rules](https://support.onform.com/article/180-new-coaching-tiers-and-pricing-plans).

For woodchopping or lifting, paying for golf-specific metrics is not inherently useful. My value judgment would depend first on required review, narration, roster, and capture features. There is no basis here for saying STRATHVISION is a cheaper equivalent: its missing workflows carry their own cost in user effort.

## Offline access, privacy, and leaving the service

OnForm supports offline work and later synchronization. Starred videos and reference content are kept locally; cache settings control when other recordings leave local storage. A cloud-only thumbnail does not guarantee playback at an offline training site. [Offline guide](https://support.onform.com/article/149-working-offline-with-onform).

That is an important correction to any simplistic local-versus-cloud comparison: OnForm can perform useful work offline, including its documented 3D computation. STRATHVISION's distinction is that core review and inference require no account or cloud copy, as specified in its [architecture](../ARCHITECTURE.md). That design still needs durable media handling and recoverable local storage.

OnForm's privacy policy covers uploaded videos, account information, analytics, service providers, and possible deletion after nonpayment. It does not establish an end-to-end-encrypted service or an explicit blanket “never used for AI training” guarantee. Neither should be inferred from the phrase “private cloud.” [Privacy policy](https://onform.com/privacy/).

The cancellation article says videos remain accessible/exportable for twelve months after subscription lapse, while new recording is unavailable. It is not a permanent archival promise. [Cancellation and retention](https://support.onform.com/article/71-how-long-will-you-keep-my-videos-if-i-cancel).

For interoperability, verify both the playable export and any editable metadata required for migration. Exportable video does not itself establish portable annotations, chat history, or model data. No general structured analysis export/API was verified in this review.

## Usability assessment

The strongest design pattern is keeping explanation close to the footage. Capture shortcuts reduce preparation; markup makes attention explicit; a saved lesson carries context to the athlete; organized history supports the next session. Those benefits fit STRATHVISION's stated goal of letting people coach rather than manage software.

The likely friction comes from the breadth of the product: relationships, libraries, collections, permissions, account state, plan entitlements, and device differences. This is an inference from the documented workflow, not an observed usability score. It is especially relevant because [STRATHVISION's user requirements](../UI_UX_PRINCIPLES.md) explicitly describe users who already find OnForm difficult.

OnForm publishes an accessibility statement describing use of platform accessibility APIs and a linked self-assessment. That is useful disclosure, but it does not establish that a coach can complete a full review with a screen reader or that every drawing control works well with large text. [Accessibility statement](https://onform.com/voluntary-product-accessibility-vpat-statement/).

STRATHVISION should test novice completion of concrete tasks, with visible targets and recovery, rather than count screens or call a sparse design inherently easier. Its current [UI acceptance criteria](../UI_REDESIGN_ACCEPTANCE.md) already require large-text checks and measured performance; those gates remain valuable.

## What STRATHVISION actually has

“Present” below means a production implementation was found. It does not mean physical-device acceptance is complete. “Not found” refers to the inspected application, not to an assertion that no experimental branch could contain it.

| Capability | STRATHVISION finding | Evidence |
|---|---|---|
| Two-clip comparison | Present: separate stages, manual alignment, linked/independent playback, mirror B, swap, saved sync | [Controller](../../apps/strathvision/lib/workspace/workspace_controller.dart), [controller tests](../../apps/strathvision/test/workspace_controller_test.dart) |
| Playback | Frame stepping and 0.1×/0.25×/0.5×/1× controls; no loop or faster-than-normal control found in the transport | [Transport and timelines](../../apps/strathvision/lib/screens/workspace_widgets.dart), [native player](../../apps/strathvision/lib/workspace/stage_player.dart) |
| Visual annotation | Note action stores timestamped text; no line, circle, angle, ruler, or freehand review suite found | [Note dialog](../../apps/strathvision/lib/screens/workspace_widgets.dart), [annotation schema](../../apps/strathvision/lib/workspace/project.dart) |
| Video overlay and spatial alignment | No raw-video superposition, opacity control, or review zoom/pan alignment found | [StagePanel rendering](../../apps/strathvision/lib/screens/workspace_widgets.dart) |
| Rendered pose or ghost in review | Analysis exists, but StagePanel does not render the promised pose/implement/counterfactual review layers | [StagePanel](../../apps/strathvision/lib/screens/workspace_widgets.dart), [analysis panel](../../apps/strathvision/lib/screens/analysis_panel.dart) |
| Narrated lesson recording/export | Not found in the normal workspace | [Workspace screen](../../apps/strathvision/lib/screens/workspace_screen.dart), [app dependencies](../../apps/strathvision/pubspec.yaml) |
| Speech-to-feedback | Optional desktop transcription with explicit reviewed source/stroke/attribute binding; not mobile lesson recording | [Voice scope and evidence](../VOICE_NOTES.md), [review UI](../../apps/strathvision/lib/screens/voice_note_review.dart) |
| Capture and multicamera | File import exists; integrated camera modes and synchronized acquisition not found | [Clip picker](../../apps/strathvision/lib/screens/workspace_screen.dart), [iOS retention](../../apps/strathvision/lib/media/picked_video.dart) |
| Library and resume | Footage filmstrip, thumbnails, saved review context; no comparable roster/chat/tag-search workflow found | [Library](../../apps/strathvision/lib/screens/footage_library_screen.dart), [resume state](../../apps/strathvision/lib/workspace/review_presentation.dart) |
| Feedback transfer | Versioned packages and source/event-bound marks; no in-app athlete conversation or narrated-media delivery flow found | [Package exchange](../../apps/strathvision/lib/profiles/package_exchange.dart), [export](../../apps/strathvision/lib/profiles/profile_export.dart) |
| Local analysis | Person selection, pose, metrics, profile comparisons; implement remains inferred from hands/forearms | [Architecture](../ARCHITECTURE.md), [vision stages](../../packages/analysis_engine/lib/src/vision_stages.dart) |
| Learning and progress | Bounded research updates and style-match history exist; independent coaching improvement remains unestablished | [CARNE ASADA](../CARNE_ASADA.md), [research status](../RESEARCH_STATUS.md) |
| Device readiness | Recorded desktop/emulator checks; final repaired iPhone build and physical-device acceptance still open in the inspected record | [Validation](../VALIDATION.md), [handoff](../handoff/STATUS.md) |

This is a substantial functional gap. Saying “dual video, sync, slow motion, mirror” captured OnForm's best features was inadequate. It omitted the visual explanation tools, capture ergonomics, lesson delivery, and session continuity that give those playback controls much of their value.

It would also be inaccurate to describe STRATHVISION as already exceeding OnForm because it has a learning engine. The learning benefit is unproven, and the human review loop is incomplete.

## Proposed priorities and acceptance checks

These are recommendations for a subsequent contract update. The current ordered execution plan, open device gates, and raw-media privacy rules remain binding. In particular, drawing geometry, narrated exports, camera capture, and additional view transforms require explicit schemas and lifecycle decisions before implementation.

| Order | Proposed work | Concrete evidence of completion |
|---|---|---|
| 0 | Finish existing device and playback acceptance | On the target phone and desktop, import two real clips, align within the existing 15-second goal, play at 0.25×, step, mirror, close/reopen, and recover missing media. Record device/build and observed failures. |
| 1 | Add a small visual markup vocabulary | Draw a line, arrow, circle, and angle on either stage; undo; reopen; resize; mirror; and export/reload without changing which source/frame/coordinates the mark refers to. No drawing becomes a coaching label automatically. |
| 2 | Add narrated review and playable export | Make a short lesson with pauses, scrubbing, drawings, and a comparison. Play it on another device with correct audio timing and visible marks. Cancellation leaves originals intact. Export occurs only by explicit user action. |
| 3 | Complete comparison ergonomics | Evaluate loop/selection playback, fine scrubbing, zoom/pan, and optional video superposition on matched-view clips. Persist transforms, display them clearly, and avoid presenting camera differences as physical technique differences. |
| 4 | Complete the recipient and return-session flow | A coach creates feedback; an athlete receives it, finds the relevant attempt, and revisits it later. Distinguish playable media from editable project data and from profile packages. |
| 5 | Reduce capture friction | Test import and filming guidance first; consider buffered capture next. Compare sharpness and coach effort on representative chopping/lifting recordings before claiming an improvement. |
| 6 | Validate domain analysis | Freeze source-session splits and ground truth; report tool localization, contact timing, missing-person cases, abstention, and uncertainty before measuring coaching benefit. |
| Later | Multi-camera acquisition and facility tools | Require demonstrated coaching demand. Specify clock alignment, dropped views, connection recovery, storage, and hardware costs before expanding the product. |

The strongest near-term opportunity is a dependable local review and explanation workflow for these sports. Preserve account-free operation, inspectable evidence, portable profiles, and separation of research from everyday use. Defer mandatory cloud infrastructure, academy administration, and golf-specific hardware unless the product requirements change.

## Hands-on comparison still required

To turn this documented review into a direct usability benchmark, use the same consented clips, devices, and tasks in both applications. Record the installed OnForm version, plan, OS, and hardware first.

1. Import one rotated/HDR recording and one ordinary clip. Check orientation, picture, audio, and reopening.
2. Align the same visible event in two clips, play slowly, step both directions, and repeat after restarting. Measure task time and drift.
3. Mark one observation and undo it. Test precision on a phone, landscape layout, large text, and color-independent interpretation.
4. Record a narrated comparison, interrupt it, recover or cancel, export, and play the result on a separate device.
5. Retrieve a chosen attempt from a representative large library without knowing its filename.
6. Prepare an offline session, disconnect, reopen chosen clips, and later reconnect. Check what was actually retained.
7. If multicamera is relevant, test setup time, synchronization, missing-view recovery, and the actual duration limit.
8. Evaluate model outputs separately against reviewed ground truth; never substitute a smooth animation or successful software test for accuracy.

Results should include failures and denominators. No score for speed, reliability, coaching outcomes, or overall superiority should be assigned before those observations exist.

## Source conflicts and maintenance

- **Plans:** the live pricing page supersedes expired introductory offers and older statements that advanced tools are available to every coach.
- **Multicamera:** the dated setup article contains legacy two-pane language; the July 2026 player article describes four panes. Capture duration remains an explicit verification item.
- **3D access:** sections of the iOS/3D guides retain beta or coach-only wording, while the newer tier rules describe selectively enabled athlete access. Entitlement must be checked with the actual plan/build.
- **Hardware:** the general iOS guide mixes chip/device and OS recommendations that do not cleanly agree with the focused 3D guide. This review does not turn them into a minimum-hardware specification.
- **Platform parity:** broad website language about availability across devices does not override the detailed Android capability matrix.
- **Evidence:** all numerical OnForm model results above are vendor-reported. No independent reproduction or woodchopping/lifting validation was established.

The inline links identify the exact source for each feature group. Recheck pricing, plan entitlements, platform tables, and model versions before procurement or a future implementation decision. Keep this review separate from completed-product claims and the binding implementation contracts.
