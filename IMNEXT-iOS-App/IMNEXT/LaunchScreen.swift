import SwiftUI

struct LaunchScreen: View {
    var body: some View {
        ZStack {
            Color("LaunchBackground", bundle: .main)
                .ignoresSafeArea()
            Image("LaunchScreen")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 240)
                .shadow(radius: 8)
        }
    }
}

// To use as launch screen, set the target's Launch Screen setting to this SwiftUI view in Xcode 15+
// or provide a storyboard otherwise.

#Preview {
    LaunchScreen()
}
