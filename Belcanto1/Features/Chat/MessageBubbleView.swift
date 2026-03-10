import SwiftUI

struct MessageBubbleView: View {
    let role: String
    let content: String

    var body: some View {
        HStack(alignment: .top) {
            if role == "user" {
                Spacer(minLength: 48)
            }
            Text(content)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(role == "user" ? Color.accentColor : Color.primary.opacity(0.08))
                )
                .foregroundStyle(role == "user" ? .white : .primary)
            if role == "assistant" {
                Spacer(minLength: 48)
            }
        }
    }
}
