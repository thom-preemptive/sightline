# Lessons

Mistake patterns and the rules that prevent them. Review before similar work.

- **`Character` has no `isLetterOrNumber`.** Use `$0.isLetter || $0.isNumber`. (2026-12-02)
- **Text in a height-constrained ZStack truncates with "…".** Give the scrolling VStack `.fixedSize(horizontal: false, vertical: true)` so it lays out at full height and is offset instead. (2026-12-02)
- **Unit tests launch the host app.** Guard `applicationDidFinishLaunching` on `XCTestConfigurationFilePath` so tests don't restore the user's session or grab hotkeys. (2026-12-02)
- **Restore test-only defaults.** Visual tests that write `defaults` (e.g. capture exclusion off) must `defaults delete tech.preemptive.sightline` afterwards. (2026-12-02)
- **Don't animate SwiftUI layout at frame rate.** A per-frame `.offset` on a large view re-runs AttributeGraph and rebuilds the display list every frame. Host the content once (`NSHostingView`) and move its layer with a transform; publish a coarse value (current word) for everything else. Profile with `sample <proc> 3` before guessing. (2026-12-02)
- **Each push cancels the previous CI run** (`cancel-in-progress`). Batch commits and push once when you need a green run. (2026-12-02)
- **AppKit resets a layer-backed view's layer transform on redisplay.** To move a hosted view per frame, use `setFrameOrigin` (origin-only moves don't relayout), not `layer.setAffineTransform`. Verify the at-rest position, not just the moving one. (2026-12-02)
- **Closures written inside a `@MainActor` class are main-actor isolated, and Swift 6 traps when a system framework calls them on another thread** (AVAudioNode taps, realtime/audio queues). Build such callbacks in a `nonisolated static` factory. Unit tests don't catch it; run the mic path for real. (2026-12-03)
