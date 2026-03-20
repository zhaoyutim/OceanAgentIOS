import SwiftUI

struct ScreenBackground: View {
    var body: some View {
        ZStack {
            AppTheme.screenGradient
            AppTheme.haloGradient
        }
        .ignoresSafeArea()
    }
}
