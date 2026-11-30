# Your first review

Use the bundled test patterns to learn the review controls without building a coach profile. Use the separately licensed athlete clip if you want to try optional analysis.

1. Follow [app setup](../apps/strathvision/README.md#setup) and run `flutter run -d linux` on Linux. See [platform commands](../apps/strathvision/README.md#run-and-build-per-platform) for other targets.
2. Choose **Add clip** and open [clip30.mp4](../apps/strathvision/integration_test/assets/clip30.mp4). Choose **Add comparison clip** and open [clip25.mp4](../apps/strathvision/integration_test/assets/clip25.mp4). The reference stays above the subject. Drag the divider, then double-tap either clip and return to both videos.
3. Choose **Align**. Find a recognizable moment in the reference and choose **Set reference**. Find the corresponding moment in the subject and choose **Link here**. Set the speed to **0.25×**, play and pause, then step through frames. **Review tools → Edit loop** lets you shorten the shared replay range and repeat it.
4. Open **Review tools** to try **Zoom and pan**, **Draw** or **Grade a moment**. Choose an event before grading and select an attribute for a test judgment. Return to the library and reopen the review to see your saved work.
5. To explore local analysis, open [cleave.webm](../apps/strathvision/integration_test/assets/cleave.webm) in an **Underhand** review and choose **Analyze**. Confirm the athlete if prompted. Open **Timing evidence** for the phase frames and confidence, or **Evidence and settings** for measurements and profiles. [Media attribution](../apps/strathvision/integration_test/assets/ATTRIBUTION.md)

The bundled [coach package](../apps/strathvision/integration_test/assets/coach_package.zip) contains synthetic profile data for exploring comparison screens. A real profile needs distinct usable footage of one athlete and event, with resolved person selection and enough evidence to pass the quality gates. Different encodes or excerpts can still share a recording session. [Profiles and gates](wiki/Profiles.md)

Continue with the [workspace guide](wiki/Dual-Video-Workspace.md), then trace the [architecture](ARCHITECTURE.md) and read the [validation limits](VALIDATION.md).
