# Lessons

Mistake patterns and the rules that prevent them. Review before similar work.

- **`Character` has no `isLetterOrNumber`.** Use `$0.isLetter || $0.isNumber`. (2026-12-02)
- **Text in a height-constrained ZStack truncates with "…".** Give the scrolling VStack `.fixedSize(horizontal: false, vertical: true)` so it lays out at full height and is offset instead. (2026-12-02)
- **Unit tests launch the host app.** Guard `applicationDidFinishLaunching` on `XCTestConfigurationFilePath` so tests don't restore the user's session or grab hotkeys. (2026-12-02)
- **Restore test-only defaults.** Visual tests that write `defaults` (e.g. capture exclusion off) must `defaults delete tech.preemptive.sightline` afterwards. (2026-12-02)
