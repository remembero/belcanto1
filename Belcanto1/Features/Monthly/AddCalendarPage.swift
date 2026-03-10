import SwiftUI

struct AddCalendarPage: View {
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            Button(action: onAdd) {
                Image(systemName: "plus")
                    .font(.system(size: 32, weight: .light))
                    .foregroundStyle(.secondary)
                    .frame(width: 72, height: 72)
                    .background(
                        Circle()
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 1.5)
                    )
            }
            Text("새로운 월력 추가")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
