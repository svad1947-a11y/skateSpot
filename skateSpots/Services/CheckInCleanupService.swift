//
//  CheckInCleanupService.swift
//  skateSpots
//

import Foundation

// Background service to clean up expired check-ins and update spot counts
class CheckInCleanupService {
    private let checkInRepository: CheckInRepositoryProtocol
    private let spotRepository: SpotRepositoryProtocol
    private var timer: Timer?
    
    init(
        checkInRepository: CheckInRepositoryProtocol = CheckInRepository(),
        spotRepository: SpotRepositoryProtocol = SpotRepository()
    ) {
        self.checkInRepository = checkInRepository
        self.spotRepository = spotRepository
    }
    
    func start() {
        // Run cleanup every 5 minutes
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task {
                await self?.cleanup()
            }
        }
        
        // Run initial cleanup
        Task {
            await cleanup()
        }
    }
    
    func stop() {
        timer?.invalidate()
        timer = nil
    }
    
    private func cleanup() async {
        do {
            // Delete expired check-ins
            try await checkInRepository.deleteExpiredCheckIns()
            
            // Update all spot counts based on active check-ins
            // Note: In production, you might want to batch this or use Firestore triggers
            let spots = try await spotRepository.fetchSpots()
            for spot in spots {
                let activeCheckIns = try await checkInRepository.getActiveCheckInsForSpot(spotId: spot.id)
                if activeCheckIns.count != spot.currentCount {
                    try await spotRepository.updateSpotCount(spotId: spot.id, count: activeCheckIns.count)
                }
            }
        } catch {
            print("Error during cleanup: \(error)")
        }
    }
}

