# STRATHVISION app

Local-first athletic video review for Android, iOS, Windows, macOS and Linux. The primary surface is a footage filmstrip and a single/dual-video review canvas. Analysis is optional; it is not a prerequisite for playback, comparison, frame stepping or notes.

The UI redesign is specified in [the visual system](../../docs/VISUAL_SYSTEM.md), [local view-state contract](../../docs/UI_REDESIGN_CONTRACT.md) and [acceptance checklist](../../docs/UI_REDESIGN_ACCEPTANCE.md). [Handoff](../../docs/handoff/UI_REDESIGN.md) records implementation evidence separately from unresolved acceptance.

## Requirements

- Flutter 3.47.9 / its bundled Dart SDK.
- Python 3 to provision exact pinned UI font/license assets during setup.
- Android: Android SDK platform 36, build-tools 36.0.0, JDK 17.
- Windows: Visual Studio with Desktop development with C++.
- macOS/iOS: Mac, Xcode and CocoaPods.
- Linux: clang, CMake, Ninja, pkg-config, GTK 3 headers and libmpv.

## Setup

From the repository root:

```sh
python scripts/fetch_ui_fonts.py
cd apps/strathvision
flutter pub get
dart run build_runner build -d
flutter run -d linux
```

The font provisioner verifies pinned upstream Git blob identities and retains both SIL Open Font License notices. It refuses unexpected local files rather than replacing them. Fonts and notices are bundled into the app; there is no runtime font download. The network is needed for initial dependencies/fonts, not for the core review loop.

## Your first review

1. Choose **Add clip** to open the native picker. Use **Add comparison clip** to put the subject below the reference. Drag the divider to change their relative heights, or double-tap a video to inspect it alone. Use **Return to both clips** to restore the split.
2. Choose **Align**. Find the event in the reference and choose **Set reference**. Find the matching event in the subject and choose **Link here**. The shared timeline shows both playheads. Use the link control to seek the sources independently or relink them. **Review tools → Fine-tune offset** adjusts an existing offset in 10 ms increments.
3. Pick a playback speed from the dock. Frame-step buttons appear when paused. During playback, tap the footage to reveal fading controls, or use **Review tools → Pin controls** to keep them visible.
4. Open **Review tools → Edit loop** while linked. Drag the start and end handles to repeat that interval in both clips. Use **Clear** to remove the loop. **Zoom and pan** adjusts framing on the selected video and **Reset view** restores its fitted frame.
5. Open **Review tools → Draw** for line, arrow and angle marks on the current source frame. **Grade a moment** opens the event's attributes and the human **Good** and **Needs work** judgments. **Note at this moment** saves a text note. Undo is available in Review tools.
6. Choose **Analyze** for a timed observation on the selected clip. **Timing evidence** shows the phase frames and confidence. **Evidence and settings** opens measurements, comparisons and the profile selector. Close analysis to return to your review.

A new review without a configured event opens in **Just video**. Choose an event through **Review tools** when you need pack-specific grades or analysis. The library's event preference applies to new reviews. Saved reviews keep their event and schema.

Desktop keys include Space for playback, Left/Right for stepping, S to link at the displayed frames, L to toggle the link, M to mirror the subject, G/R to grade, Ctrl/Cmd+Z for undo, and A for Analyze. Tab reveals hidden controls and moves keyboard focus. Use Up/Down on the focused divider to resize the split.

## Reopening and recovery

Local presentation records retain the active stage and attribute, playheads, event and schema, exact profile version, divider, control pin, and source framing. A saved loop resumes for the same verified linked sources and offset. They live separately from Project JSON, so a playback-position checkpoint cannot overwrite newer marks or annotations. The library orders recent visits rather than moving tiles on every playback tick.

Missing or changed sources keep their saved review and feedback. A changed source is not resumed at an unverifiable old timestamp. Replace an unavailable stage explicitly. Presentation signatures are lightweight file-revision checks, not research provenance or a substitute for feedback SHA-256.

Unrecognized/corrupt future context is not silently erased. A missing exact profile version is not silently replaced with the latest one: choose another version explicitly or select **Measurements only**. A failed save remains retryable; leaving without the latest saved changes requires an explicit decision.

## Profiles, packages and desktop work

**Profiles & tools** is secondary navigation from the library. It retains profile import/export, health, trend, the shared inbox, desktop profile building, the specialist workbench and CARNE ASADA. Phones review and use imported packages; fitting and weight editing remain desktop-only.

Export preserves the existing explicit choice of profile only, profile plus marks, or full overlay. Import keeps existing replace/keep/merge behavior and source/event-bound feedback safeguards. This redesign does not change package schemas, historical scores or feedback provenance.

The top stage holds the visual comparison reference and the bottom stage holds the subject. The optional analysis profile supplies a versioned measurement reference independent of either stage.

## Analysis and limits

The default app uses local person detection and BlazePose, followed by pack-driven phases and metrics. Implement position is inferred from hands/forearms; it is not a directly detected tool. A style-match score measures similarity to the selected reference, not universally good technique. Every result keeps its measured deltas, coverage and warnings.

Long inference does not hold the transport's short-operation lock. Analysis failure leaves review usable. The redesign does not promote research detectors, invent coaching instructions, add transcription or claim named-athlete recognition. See [architecture](../../docs/ARCHITECTURE.md), [research status](../../docs/RESEARCH_STATUS.md) and [validation](../../docs/VALIDATION.md).

## Tests

After font provisioning:

```sh
flutter analyze
flutter test --coverage

# Focused visual, persistence and recovery checks.
flutter test test/ui_redesign_test.dart test/review_presentation_test.dart \
  test/thumbnail_service_test.dart test/ui_restore_test.dart \
  test/workspace_screen_test.dart test/footage_review_tools_test.dart --reporter expanded

# Generate screenshot candidates for inspection, not approved golden baselines.
flutter test test/ui_redesign_test.dart --update-goldens --dart-define=CAPTURE_UI=true
```

Widget screenshots use deterministic test players. Black test video surfaces are not a native-decoder failure or a claim to show real athlete footage. Material icons and the selected fonts are explicitly loaded. CI publishes the screenshot source/scope manifest. Physical-device and native-video checks are separate.

Pure-Dart engine checks, from the repository root:

```sh
(cd packages/analysis_engine && dart pub get && dart analyze && dart test)
```

Native Linux checks, from this app directory with a display and libmpv:

```sh
flutter test integration_test/real_player_test.dart -d linux \
  --dart-define=CLIP_DIR="$PWD/integration_test/assets"
flutter test integration_test/real_pose_test.dart -d linux \
  --dart-define=CLIP_DIR="$PWD/integration_test/assets" \
  --dart-define=REF="$PWD/../../packages/analysis_engine/test/fixtures/cleave_pose.json"
flutter test integration_test/app_e2e_test.dart -d linux \
  --dart-define=CLIP_DIR="$PWD/integration_test/assets" \
  --dart-define=SHOTS="$PWD/build/ui-native-shots"
```

The native workflow uses real licensed/generated media and an explicitly synthetic profile for comparison/package plumbing. Those fixtures do not validate coaching accuracy. Native texture capture can differ from visible device presentation. See [media attribution](integration_test/assets/ATTRIBUTION.md).

The [iOS Simulator CI harness](../../scripts/test_ios_runtime.sh) provisions licensed and generated fixtures for the native runtime test. To repeat the model-linkage, analysis and video-format checks on Linux, use a separate checkout. In that checkout append these test-only entries to `flutter.assets` in `apps/strathvision/pubspec.yaml`.

```yaml
    - integration_test/assets/cleave.webm
    - integration_test/assets/coach_package.zip
    - integration_test/assets/hdr_hlg.mov
    - integration_test/assets/cleave_sideways.webm
    - integration_test/assets/clip25.mp4
```

Run `flutter test integration_test/native_runtime_test.dart -d linux --reporter expanded` from the app directory. This fixture uses a phone-sized viewport on Linux. Keep the asset declarations in the test checkout so they stay out of production bundles.

For Android decoder/package checks, the existing `scripts/run_android_player_test.sh` remains available. Physical Windows/macOS/iPhone/Android acceptance, production signing and measured profile-mode frame times must be recorded from actual devices; a passing build does not close them.

## Run and build per platform

| Target | Run | Build |
|---|---|---|
| Linux | `flutter run -d linux` | `flutter build linux --release` |
| Android | `flutter run -d <device>` | `flutter build apk --release` |
| Windows | `flutter run -d windows` | `flutter build windows --release` |
| iOS simulator | `flutter run -d ios` | `flutter build ios --simulator` |
| macOS | `flutter run -d macos` | `flutter build macos --release` |

Build Windows on Windows and Apple targets on a Mac. Use a clean build directory when switching Linux between debug, profile and release modes, since Flutter shares generated GTK engine files. [Distribution](../../docs/DISTRIBUTION.md) distinguishes test packages, signing and actual device acceptance. No release or main-branch merge is implied by the redesign draft PR.

## Data location

The existing SQLite/Drift database remains in platform app support. No SQL schema bump is needed for the additive presentation records in Settings. On Linux the existing location is `~/.local/share/com.strathvision.strathvision/strathvision.sqlite`; Windows uses the application's roaming app-data directory, and Apple/mobile targets use their app-support sandbox.

Original videos remain where selected. Generated thumbnails live in the private `review-previews-v1` app-support cache, bounded by an LRU disk budget. Generation is lazy and single-worker; failures produce finished, tappable fallback tiles. Neither thumbnails nor local view-state records become exported coaching evidence.
