import SwiftUI

/// 参考图 2（登机牌票根）：左右半圆撕票缺口轮廓 Shape
public struct TicketStubShape: Shape {
    public var cornerRadius: CGFloat = 24
    public var notchRadius: CGFloat = 10
    public var notchYFraction: CGFloat = 0.62

    public func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let r = min(cornerRadius, min(w, h) / 2)
        let nr = notchRadius
        let ny = h * notchYFraction

        var p = Path()
        p.move(to: CGPoint(x: r, y: 0))
        p.addLine(to: CGPoint(x: w - r, y: 0))
        p.addArc(center: CGPoint(x: w - r, y: r), radius: r, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)

        // 右侧直边 + 右半圆内凹撕口
        p.addLine(to: CGPoint(x: w, y: ny - nr))
        p.addArc(center: CGPoint(x: w, y: ny), radius: nr, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: true)
        p.addLine(to: CGPoint(x: w, y: h - r))
        p.addArc(center: CGPoint(x: w - r, y: h - r), radius: r, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)

        // 底边
        p.addLine(to: CGPoint(x: r, y: h))
        p.addArc(center: CGPoint(x: r, y: h - r), radius: r, startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)

        // 左侧直边 + 左半圆内凹撕口
        p.addLine(to: CGPoint(x: 0, y: ny + nr))
        p.addArc(center: CGPoint(x: 0, y: ny), radius: nr, startAngle: .degrees(90), endAngle: .degrees(270), clockwise: true)
        p.addLine(to: CGPoint(x: 0, y: r))
        p.addArc(center: CGPoint(x: r, y: r), radius: r, startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)

        p.closeSubpath()
        return p
    }
}

/// 撕票虚线分隔线
public struct DashedTearLine: Shape {
    public func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.width, y: rect.midY))
        return p
    }
}

/// 实体彩票票根容器卡片
public struct PerforatedTicketContainer<TopContent: View, BottomContent: View>: View {
    @Environment(\.colorScheme) private var scheme
    public var notchYFraction: CGFloat = 0.62
    @ViewBuilder public var topContent: () -> TopContent
    @ViewBuilder public var bottomContent: () -> BottomContent

    public init(
        notchYFraction: CGFloat = 0.62,
        @ViewBuilder topContent: @escaping () -> TopContent,
        @ViewBuilder bottomContent: @escaping () -> BottomContent
    ) {
        self.notchYFraction = notchYFraction
        self.topContent = topContent
        self.bottomContent = bottomContent
    }

    public var body: some View {
        VStack(spacing: 0) {
            topContent()
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 14)

            DashedTearLine()
                .stroke(
                    AppTheme.border(scheme),
                    style: StrokeStyle(lineWidth: 1.2, dash: [5, 4])
                )
                .frame(height: 2)
                .padding(.horizontal, 16)

            bottomContent()
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 14)
        }
        .background(
            TicketStubShape(cornerRadius: 24, notchRadius: 9, notchYFraction: notchYFraction)
                .fill(AppTheme.card(scheme))
        )
        .overlay(
            TicketStubShape(cornerRadius: 24, notchRadius: 9, notchYFraction: notchYFraction)
                .stroke(AppTheme.border(scheme), lineWidth: scheme == .dark ? 0.6 : 1.0)
        )
        .shadow(
            color: scheme == .dark ? .clear : Color.black.opacity(0.04),
            radius: 10,
            y: 4
        )
    }
}
