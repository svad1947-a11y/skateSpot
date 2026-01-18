//
//  NotificationService.swift
//  skateSpots
//

import Foundation
import UserNotifications

// Stub for push notifications - to be implemented later
class NotificationService {
    static let shared = NotificationService()
    
    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                print("Notification authorization error: \(error)")
            }
        }
    }
    
    func registerForRemoteNotifications() {
        // Stub - implement when ready to add push notifications
    }
}

