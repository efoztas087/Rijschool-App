import SwiftUI

struct ErrorBanner: View {
    let text: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(text).multilineTextAlignment(.leading)
        }
        .font(.footnote)
        .foregroundColor(.white)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.red.opacity(0.9))
        .cornerRadius(8)
        .accessibilityLabel(Text("Foutmelding: \(text)"))
    }
}
