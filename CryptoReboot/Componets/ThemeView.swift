import SwiftUI

struct ThemeView<Content: View>: View {
    let content: () -> Content
    init(@ViewBuilder content: @escaping () -> Content) { self.content = content }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Theme.bgTop, Theme.bgBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            content()
                .tint(Theme.accent)
        }
    }
}

#if DEBUG
struct ThemeView_Previews: PreviewProvider {
    static var previews: some View {
        ThemeView {
            VStack(spacing: 16) {
                Text("Preview").foregroundStyle(Theme.textPrimary)
                Button("Primary") {}.buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .preferredColorScheme(.dark)
    }
}
#endif
