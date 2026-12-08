import SwiftUI

/// 功夫学家竖切：把现成 HTML5 包嵌进外框，首页可进可回。进局默认横屏。
struct KungFuXuezheScreen: View {
    @State private var reloadToken = 0

    var body: some View {
        GameFrame(
            id: .kungfuXuezhe,
            title: "功夫学家",
            score: 0,
            scorePrefix: "本局",
            isOver: false,
            banner: nil,
            rule: .higherOnEnd,
            statusText: "体验中",
            onRestart: { reloadToken += 1 }
        ) {
            KungFuXuezheWebView(reloadToken: reloadToken)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityIdentifier("kungfu.webview")
        }
        .onAppear { OrientationLock.set(.landscape) }
        .onDisappear { OrientationLock.set(.portrait) }
    }
}

extension GameID {
    /// 功夫学家的登记标识。
    static let kungfuXuezhe = GameID(rawValue: "kungfuXuezhe")
}
