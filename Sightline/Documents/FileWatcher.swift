// SPDX-License-Identifier: GPL-3.0-or-later
import SightlineCore
import Foundation

/// Watches a file for external edits (D19). Editors often save atomically by replacing
/// the file, which invalidates the descriptor, so the watcher re-arms on rename/delete.
@MainActor
final class FileWatcher {
    private let url: URL
    private let onChange: @MainActor () -> Void
    private var source: DispatchSourceFileSystemObject?
    private var debounce: DispatchWorkItem?

    init(url: URL, onChange: @escaping @MainActor () -> Void) {
        self.url = url
        self.onChange = onChange
        arm()
    }

    isolated deinit { source?.cancel() }

    private func arm(retries: Int = 10) {
        source?.cancel()
        source = nil
        let fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else {
            // File briefly absent mid atomic save; try again shortly.
            if retries > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                    MainActor.assumeIsolated { self?.arm(retries: retries - 1) }
                }
            } else {
                fire()
            }
            return
        }
        let src = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .extend, .delete, .rename, .attrib], queue: .main)
        src.setEventHandler { [weak self, weak src] in
            MainActor.assumeIsolated {
                guard let self, let src else { return }
                let replaced = !src.data.isDisjoint(with: [.delete, .rename])
                self.fire()
                if replaced { self.arm() }
            }
        }
        src.setCancelHandler { close(fd) }
        src.resume()
        source = src
    }

    private func fire() {
        debounce?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.onChange() } }
        debounce = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
    }
}
