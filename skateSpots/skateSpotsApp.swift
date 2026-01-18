//
//  skateSpotsApp.swift
//  skateSpots
//
//  Created by 1234 on 17.01.2026.
//

import SwiftUI
import FirebaseCore
import GoogleMaps


final class CheckInCleanupService {
    func start() {}
}

final class NotificationService {
    static let shared = NotificationService()
    func requestAuthorization() {}
}

@main
struct skateSpotsApp: App {
    @StateObject private var authService = AuthService()
    private let cleanupService = CheckInCleanupService()
    
    init() {
        // Initialize Firebase
        FirebaseApp.configure()
        
        // Initialize Google Maps with API key from GoogleService-Info.plist
        if let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
           let plist = NSDictionary(contentsOfFile: path),
           let apiKey = plist["API_KEY"] as? String {
            GMSServices.provideAPIKey(apiKey)
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authService)
                .onAppear {
                    // Start cleanup service
                    cleanupService.start()
                    
                    // Request notification permissions
                    NotificationService.shared.requestAuthorization()
                }
        }
    }
}
