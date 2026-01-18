//
//  MapViewModel.swift
//  skateSpots
//

import Foundation
import Combine

@MainActor
class MapViewModel: ObservableObject {
    @Published var spots: [Spot] = []
    @Published var selectedSpot: Spot?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let spotRepository: SpotRepositoryProtocol
    let authService: AuthService
    private var cancellables = Set<AnyCancellable>()
    
    init(spotRepository: SpotRepositoryProtocol = SpotRepository(), authService: AuthService) {
        self.spotRepository = spotRepository
        self.authService = authService
    }
    
    func loadSpots() {
        isLoading = true
        errorMessage = nil
        
        // Ensure user is authenticated
        Task {
            if !authService.isAuthenticated {
                try? await authService.signInAnonymously()
            }
            
            do {
                let fetchedSpots = try await spotRepository.fetchSpots()
                spots = fetchedSpots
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
}

