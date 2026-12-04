// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import SwiftUI

/// Full-screen prompter. Tap anywhere to play or pause; controls show while paused.
/// Bluetooth page-turner remotes and keyboards send arrows, Page Up/Down or Space.
struct PrompterScreen: View {
    @Environment(MobileModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var body: some View {
        let a = model.settings.s.appearance
        let engine = model.engine
        GeometryReader { geo in
            ZStack {
                Color.black
                switch engine.mode {
                case .rsvp: RSVPView(engine: engine, fontSize: a.fontSize)
                case .prism: PrismView(engine: engine, fontSize: a.fontSize)
                case .scroll: ScrollPrompterIOS(engine: engine, appearance: a, size: geo.size)
                }
            }
            .scaleEffect(x: a.mirror ? -1 : 1, y: 1)
            .overlay(alignment: .bottom) { ProgressHairline(progress: engine.progress) }
        }
        .background(Color.black.ignoresSafeArea())
        .contentShape(Rectangle())
        .onTapGesture { model.togglePlay() }
        .overlay { if !engine.isPlaying { PrompterControls(onDone: { dismiss() }) } }
        .overlay(alignment: .topTrailing) { if engine.isPlaying { StatusDot().padding(12) } }
        .animation(.easeOut(duration: 0.2), value: engine.isPlaying)
        .focusable()
        .focusEffectDisabled()
        .focused($focused)
        .onKeyPress(keys: [.space, .return]) { _ in model.togglePlay(); return .handled }
        .onKeyPress(keys: [.downArrow, .rightArrow, .pageDown]) { _ in model.step(1); return .handled }
        .onKeyPress(keys: [.upArrow, .leftArrow, .pageUp]) { _ in model.step(-1); return .handled }
        .onKeyPress(.escape) { dismiss(); return .handled }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
        .onAppear { focused = true; model.prompterVisible(true) }
        .onDisappear { model.prompterVisible(false) }
    }
}

private struct ScrollPrompterIOS: View {
    let engine: PlaybackEngine
    let appearance: Appearance
    let size: CGSize

    var body: some View {
        let readY = size.height * appearance.readingLine
        ZStack(alignment: .top) {
            ScrollStripIOS(
                engine: engine,
                column: ScriptColumn(
                    script: engine.script,
                    fontSize: appearance.fontSize,
                    readUpTo: appearance.dimReadText ? engine.currentWord : -1,
                    width: max(100, size.width * appearance.lineWidth),
                    onFrames: { _ in }
                ),
                readY: readY,
                fontSize: appearance.fontSize
            )
            if appearance.showReadingLine { ReadingLineMarker().offset(y: readY - 1) }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }
}

private struct StatusDot: View {
    @Environment(MobileModel.self) private var model
    var body: some View {
        Circle().fill(model.pacingIndicator.color).frame(width: 8, height: 8).opacity(0.6)
            .allowsHitTesting(false)
    }
}

/// Paused-state chrome: Done, mode and voice menus, mirror, speed and size sliders.
private struct PrompterControls: View {
    @Environment(MobileModel.self) private var model
    var onDone: () -> Void
    @State private var showSettings = false

    var body: some View {
        @Bindable var settings = model.settings
        let indicator = model.pacingIndicator
        VStack {
            HStack(spacing: 10) {
                Button("Done", action: onDone).fontWeight(.semibold)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .glassEffect(.regular.interactive(), in: .capsule)
                Spacer()
                Button("Settings", systemImage: "gearshape") { showSettings = true }
                    .labelStyle(.iconOnly)
                    .padding(9)
                    .glassEffect(.regular.interactive(), in: .circle)
                HStack(spacing: 6) {
                    Circle().fill(indicator.color).frame(width: 8, height: 8)
                    Text(indicator.label).font(.footnote.weight(.medium))
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .glassEffect(.regular, in: .capsule)
            }
            Spacer()
            Image(systemName: "play.fill").font(.system(size: 34)).foregroundStyle(.white.opacity(0.85))
                .allowsHitTesting(false)
            Text("Tap to start").font(.footnote).foregroundStyle(.white.opacity(0.6)).allowsHitTesting(false)
            Spacer()
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Menu {
                        Picker("Mode", selection: Binding(get: { model.engine.mode }, set: { model.setMode($0) })) {
                            ForEach(DisplayMode.allCases) { Text($0.label).tag($0) }
                        }
                    } label: { chip(model.engine.mode.label, "text.alignleft") }
                    Menu {
                        Picker("Pacing", selection: Binding(get: { settings.s.voiceMode }, set: { model.setVoiceMode($0) })) {
                            ForEach(VoiceMode.allCases) { Text($0.label).tag($0) }
                        }
                    } label: { chip(settings.s.voiceMode.label, "waveform") }
                    Toggle(isOn: $settings.s.appearance.mirror) {
                        Image(systemName: "arrow.left.and.right.righttriangle.left.righttriangle.right")
                    }
                    .toggleStyle(.button)
                    .accessibilityLabel("Mirror")
                }
                slider("Speed", value: $settings.s.wpm, in: AppSettings.wpmRange, step: 5, shown: "\(Int(settings.s.wpm)) wpm")
                slider("Size", value: $settings.s.appearance.fontSize, in: Appearance.fontRange, step: 2, shown: "\(Int(settings.s.appearance.fontSize)) pt")
            }
            .padding(16)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
            .frame(maxWidth: 520)
        }
        .padding()
        .sheet(isPresented: $showSettings) { SettingsSheet().environment(model).preferredColorScheme(nil) }
        .tint(.white)
        .foregroundStyle(.white)
    }

    private func chip(_ text: String, _ symbol: String) -> some View {
        Label(text, systemImage: symbol).font(.subheadline.weight(.medium))
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(.white.opacity(0.12), in: .capsule)
    }

    private func slider(_ title: String, value: Binding<Double>, in range: ClosedRange<Double>, step: Double, shown: String) -> some View {
        HStack {
            Text(title).frame(width: 48, alignment: .leading)
            Slider(value: value, in: range, step: step)
            Text(shown).monospacedDigit().frame(width: 72, alignment: .trailing)
        }
        .font(.subheadline)
    }
}
