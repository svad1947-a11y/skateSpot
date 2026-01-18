//
//  SpotDetailViewModel.swift
//  skateSpots
//

import Foundation
import Combine

@MainActor
class SpotDetailViewModel: ObservableObject {
    @Published var spot: Spot?
    @Published var isCheckedIn = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let spotId: String
    private let spotRepository: SpotRepositoryProtocol
    private let checkInRepository: CheckInRepositoryProtocol
    private let authService: AuthService
    private var cancellables = Set<AnyCancellable>()
    private var currentCheckIn: CheckIn?
    
    init(
        spotId: String,
        spotRepository: SpotRepositoryProtocol = SpotRepository(),
        checkInRepository: CheckInRepositoryProtocol = CheckInRepository(),
        authService: AuthService
    ) {
        self.spotId = spotId
        self.spotRepository = spotRepository
        self.checkInRepository = checkInRepository
        self.authService = authService
    }
    
    func loadSpot() {
        isLoading = true
        errorMessage = nil
        
        Task {
            // Ensure user is authenticated
            if !authService.isAuthenticated {
                try? await authService.signInAnonymously()
            }
            
            do {
                // Load spot
                if let loadedSpot = try await spotRepository.fetchSpot(id: spotId) {
                    spot = loadedSpot
                }
                
                // Check if user has active check-in
                if let userId = authService.userId {
                    currentCheckIn = try await checkInRepository.getActiveCheckIn(userId: userId)
                    isCheckedIn = currentCheckIn?.spotId == spotId
                }
                
                isLoading = false
            } catch {
                errorMessage = "Failed to load spot: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }
    
    func startListening() {
        spotRepository.listenToSpot(id: spotId)
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = "Error listening to spot: \(error.localizedDescription)"
                    }
                },
                receiveValue: { [weak self] spot in
                    self?.spot = spot
                }
            )
            .store(in: &cancellables)
    }
    
    func checkIn() {
        guard let userId = authService.userId else {
            errorMessage = "Not authenticated"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                // Get previous check-in to update old spot count if needed
                let previousCheckIn = currentCheckIn
                let previousSpotId = previousCheckIn?.spotId
                
                // Create check-in (this will delete any existing check-in for this user)
                currentCheckIn = try await checkInRepository.createCheckIn(
                    userId: userId,
                    spotId: spotId
                )
                
                // Update current spot count
                let activeCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: spotId)
                try await spotRepository.updateSpotCount(spotId: spotId, count: activeCheckIns.count)
                
                // Update previous spot count if user switched spots
                if let previousSpotId = previousSpotId, previousSpotId != spotId {
                    let previousActiveCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: previousSpotId)
                    try await spotRepository.updateSpotCount(spotId: previousSpotId, count: previousActiveCheckIns.count)
                }
                
                isCheckedIn = true
                isLoading = false
            } catch {
                errorMessage = "Failed to check in: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }
    
    func checkOut() {
        guard let checkIn = currentCheckIn else {
            errorMessage = "No active check-in"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                // Delete check-in
                try await checkInRepository.deleteCheckIn(checkInId: checkIn.id)
                
                // Update spot count
                let activeCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: spotId)
                try await spotRepository.updateSpotCount(spotId: spotId, count: activeCheckIns.count)
                
                currentCheckIn = nil
                isCheckedIn = false
                isLoading = false
            } catch {
                errorMessage = "Failed to check out: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }
}

