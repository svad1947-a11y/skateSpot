//
//  AuthService.swift
//  skateSpots
//

import Foundation
import FirebaseAuth

@MainActor
class AuthService: ObservableObject {
    @Published var userId: String?
    @Published var isAuthenticated = false
    
    private let auth = Auth.auth()
    
    init() {
        // Check if user is already signed in
        if let user = auth.currentUser {
            userId = user.uid
            isAuthenticated = true
        }
    }
    
    func signInAnonymously() async throws {
        let result = try await auth.signInAnonymously()
        userId = result.user.uid
        isAuthenticated = true
    }
    
    func signOut() throws {
        try auth.signOut()
        userId = nil
        isAuthenticated = false
    }
}

