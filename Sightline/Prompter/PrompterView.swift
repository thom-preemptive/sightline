// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// Placeholder prompter content: light-on-dark text with a reading line ~1/3 down (D12).
/// Replaced by the scroll and RSVP renderers in later milestones.
struct PrompterView: View {
    var text = "Look them in the eye. Read every word."
    var fontSize: CGFloat = 34

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                Color.black
                Text(text)
                    .font(.system(size: fontSize, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.top, geo.size.height / 3 - fontSize / 2)
                Rectangle()
                    .fill(.red.opacity(0.5))
                    .frame(height: 1)
                    .offset(y: geo.size.height / 3)
            }
        }
    }
}
