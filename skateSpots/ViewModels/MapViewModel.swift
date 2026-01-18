//
//  MapViewModel.swift
//  skateSpots
//

import Foundation
import Combine
import CoreLocation

@MainActor
class MapViewModel: ObservableObject {
    @Published var spots: [Spot] = []
    @Published var selectedSpot: Spot?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentCheckIn: CheckIn?
    @Published var isStreetSkating = false // User skating but not at a spot
    @Published var checkInElapsedMinutes: Int = 0
    
    private let spotRepository: SpotRepositoryProtocol
    private let checkInRepository: CheckInRepositoryProtocol
    let authService: AuthService
    private var cancellables = Set<AnyCancellable>()
    private var checkInTimer: Timer?
    
    // Maximum distance to auto-detect spot (500 meters)
    private let maxSpotDetectionDistance: Double = 500
    
    init(
        spotRepository: SpotRepositoryProtocol = SpotRepository(),
        checkInRepository: CheckInRepositoryProtocol = CheckInRepository(),
        authService: AuthService
    ) {
        self.spotRepository = spotRepository
        self.checkInRepository = checkInRepository
        self.authService = authService
    }
    
    func loadSpots() {
        isLoading = true
        errorMessage = nil
        
        Task {
            if !authService.isAuthenticated {
                try? await authService.signInAnonymously()
            }
            
            do {
                let fetchedSpots = try await spotRepository.fetchSpots()
                spots = fetchedSpots
                
                // Load current check-in status
                if let userId = authService.userId {
                    currentCheckIn = try await checkInRepository.getActiveCheckIn(userId: userId)
                    if let checkIn = currentCheckIn {
                        updateElapsedTime()
                        startElapsedTimeTimer()
                    }
                }
                
                isLoading = false
            } catch {
                errorMessage = "Failed to load spots: \(error.localizedDescription)"
                isLoading = false
            }
        }
    }
    
    func startListening() {
        spotRepository.listenToSpots()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { [weak self] completion in
                    if case .failure(let error) = completion {
                        self?.errorMessage = "Error listening to spots: \(error.localizedDescription)"
                    }
                },
                receiveValue: { [weak self] spots in
                    self?.spots = spots
                }
            )
            .store(in: &cancellables)
    }
    
    func selectSpot(_ spot: Spot) {
        selectedSpot = spot
    }
    
    func clearSelection() {
        selectedSpot = nil
    }
    
    // Find nearest spot within detection radius
    func findNearestSpot(userLocation: CLLocationCoordinate2D) -> Spot? {
        let userLoc = CLLocation(latitude: userLocation.latitude, longitude: userLocation.longitude)
        var nearestSpot: Spot?
        var minDistance: Double = maxSpotDetectionDistance
        
        for spot in spots {
            let spotLoc = CLLocation(latitude: spot.latitude, longitude: spot.longitude)
            let distance = userLoc.distance(from: spotLoc)
            if distance < minDistance {
                minDistance = distance
                nearestSpot = spot
            }
        }
        
        return nearestSpot
    }
    
    // Check in to nearest spot or set street skating
    func checkIn(userLocation: CLLocationCoordinate2D?) {
        guard let userId = authService.userId else { return }
        
        Task {
            do {
                var spotToCheckIn: Spot?
                
                // Try to find nearest spot if location available
                if let userLocation = userLocation {
                    spotToCheckIn = findNearestSpot(userLocation: userLocation)
                }
                
                if let spot = spotToCheckIn {
                    // Check in to nearest spot
                    let previousCheckIn = currentCheckIn
                    let previousSpotId = previousCheckIn?.spotId
                    
                    currentCheckIn = try await checkInRepository.createCheckIn(
                        userId: userId,
                        spotId: spot.id
                    )
                    isStreetSkating = false
                    
                    // Update spot counts
                    let activeCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: spot.id)
                    try await spotRepository.updateSpotCount(spotId: spot.id, count: activeCheckIns.count)
                    
                    if let previousSpotId = previousSpotId, previousSpotId != spot.id {
                        let previousActiveCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: previousSpotId)
                        try await spotRepository.updateSpotCount(spotId: previousSpotId, count: previousActiveCheckIns.count)
                    }
                    
                    updateElapsedTime()
                    startElapsedTimeTimer()
                } else {
                    // No spot found - street skating
                    isStreetSkating = true
                    if let previousCheckIn = currentCheckIn {
                        // Remove previous check-in if switching to street
                        try await checkInRepository.deleteCheckIn(checkInId: previousCheckIn.id)
                        let previousActiveCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: previousCheckIn.spotId)
                        try await spotRepository.updateSpotCount(spotId: previousCheckIn.spotId, count: previousActiveCheckIns.count)
                    }
                    currentCheckIn = nil
                    stopElapsedTimeTimer()
                }
            } catch {
                errorMessage = "Failed to check in: \(error.localizedDescription)"
            }
        }
    }
    
    // Check out from current spot
    func checkOut() {
        guard let checkIn = currentCheckIn else { return }
        
        Task {
            do {
                try await checkInRepository.deleteCheckIn(checkInId: checkIn.id)
                
                let activeCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: checkIn.spotId)
                try await spotRepository.updateSpotCount(spotId: checkIn.spotId, count: activeCheckIns.count)
                
                currentCheckIn = nil
                isStreetSkating = false
                stopElapsedTimeTimer()
                checkInElapsedMinutes = 0
            } catch {
                errorMessage = "Failed to check out: \(error.localizedDescription)"
            }
        }
    }
    
    // Get current spot if checked in
    func getCurrentSpot() -> Spot? {
        guard let checkIn = currentCheckIn else { return nil }
        return spots.first { $0.id == checkIn.spotId }
    }
    
    private func updateElapsedTime() {
        guard let checkIn = currentCheckIn else { return }
        let elapsed = Date().timeIntervalSince(checkIn.checkInTime)
        checkInElapsedMinutes = Int(elapsed / 60)
    }
    
    private func startElapsedTimeTimer() {
        stopElapsedTimeTimer()
        checkInTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.updateElapsedTime()
        }
    }
    
    private func stopElapsedTimeTimer() {
        checkInTimer?.invalidate()
        checkInTimer = nil
    }
    
    deinit {
        // Clean up timer when view model is deallocated
        stopElapsedTimeTimer()
    }
}

