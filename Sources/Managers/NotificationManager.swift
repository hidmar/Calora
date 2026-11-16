import UserNotifications
import Foundation

class NotificationManager {
    static let shared = NotificationManager()
    
    private init() {}
    
    func requestAuthorizationAndSchedule() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] granted, error in
            if granted {
                self?.scheduleDailyNotifications()
            } else if let error = error {
                print("Notification authorization error: \(error.localizedDescription)")
            }
        }
    }
    
    private func scheduleDailyNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests() // Clear existing to avoid duplicates
        
        let schedules: [(hour: Int, message: String)] = [
            (9, "Time for breakfast! Log your morning meal."),
            (12, "Lunch time! Don't forget to track your food."),
            (15, "Mid-afternoon snack? Log it to stay on track!"),
            (17, "Dinner is approaching. Keep up the good work!"),
            (21, "Wrap up your day by logging any final meals.")
        ]
        
        for schedule in schedules {
            let content = UNMutableNotificationContent()
            content.title = "Calora"
            content.body = schedule.message
            content.sound = .default
            
            var dateComponents = DateComponents()
            dateComponents.hour = schedule.hour
            dateComponents.minute = 0
            
            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
            
            let request = UNNotificationRequest(
                identifier: "daily_notification_\(schedule.hour)",
                content: content,
                trigger: trigger
            )
            
            center.add(request) { error in
                if let error = error {
                    print("Error scheduling notification for \(schedule.hour):00 - \(error.localizedDescription)")
                }
            }
        }
    }
}
