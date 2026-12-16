import Foundation
@preconcurrency import UserNotifications

/// 每周二、四、日 21:30 离线开奖与自动验奖提醒
public enum NotificationManager {
    private static let identifiers = ["ssq_tue", "ssq_thu", "ssq_sun"]

    public static func setDrawReminders(enabled: Bool) async -> Bool {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        guard enabled else { return true }

        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        guard granted else { return false }

        // Gregorian weekday: 1=Sun, 3=Tue, 5=Thu
        let scheduleDays: [(id: String, weekday: Int)] = [
            ("ssq_tue", 3),
            ("ssq_thu", 5),
            ("ssq_sun", 1)
        ]

        for item in scheduleDays {
            let content = UNMutableNotificationContent()
            content.title = "双色球今晚已开奖"
            content.body = "点击一键国内直连同步最新开奖，自动核对选号本中奖并更新冷热统计。"
            content.sound = .default

            var comps = DateComponents()
            comps.weekday = item.weekday
            comps.hour = 21
            comps.minute = 30

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let request = UNNotificationRequest(identifier: item.id, content: content, trigger: trigger)
            try? await center.add(request)
        }
        return true
    }

    /// 自动调权 / 熔断回滚 / 开奖偏差摘要即时通知（仅在用户已授权时静默投递）
    public static func postImmediateNotification(id: String, title: String, body: String) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return
        }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1.0, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        try? await center.add(request)
    }
}
