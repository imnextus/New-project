import SwiftUI

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Color.brandOrange)

            Text(title)
                .font(.title2.bold())
                .foregroundStyle(Color.imnextPrimaryText)

            Text(message)
                .font(.body)
                .foregroundStyle(Color.imnextSecondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
        .background {
            IMNEXTAppBackground()
        }
    }
}

#Preview {
    EmptyStateView(
        systemImage: "sparkles",
        title: "Preview",
        message: "This reusable view keeps empty screens clean and consistent."
    )
}
