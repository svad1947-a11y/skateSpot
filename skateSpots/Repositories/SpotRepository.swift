//
//  SpotRepository.swift
//  skateSpots
//

import Foundation
import FirebaseFirestore
import Combine

protocol SpotRepositoryProtocol {
    func fetchSpots() async throws -> [Spot]
    func fetchSpot(id: String) async throws -> Spot?
    func updateSpotCount(spotId: String, count: Int) async throws
    func listenToSpots() -> AnyPublisher<[Spot], Error>
    func listenToSpot(id: String) -> AnyPublisher<Spot?, Error>
}

class SpotRepository: SpotRepositoryProtocol {
    private let db = Firestore.firestore()
    private let spotsCollection = "spots"
    
    func fetchSpots() async throws -> [Spot] {
        let snapshot = try await db.collection(spotsCollection).getDocuments()
        return try snapshot.documents.compactMap { doc in
            try decodeSpot(from: doc)
        }
    }
    
    func fetchSpot(id: String) async throws -> Spot? {
        let doc = try await db.collection(spotsCollection).document(id).getDocument()
        guard doc.exists else { return nil }
        return try decodeSpot(from: doc)
    }
    
    func updateSpotCount(spotId: String, count: Int) async throws {
        let spotRef = db.collection(spotsCollection).document(spotId)
        try await spotRef.updateData([
            "currentCount": count,
            "lastUpdated": Timestamp(date: Date())
        ])
    }
    
    func listenToSpots() -> AnyPublisher<[Spot], Error> {
        Future { [weak self] promise in
            guard let self = self else {
                promise(.failure(NSError(domain: "SpotRepository", code: -1)))
                return
            }
            
            self.db.collection(self.spotsCollection)
                .addSnapshotListener { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    guard let snapshot = snapshot else {
                        promise(.failure(NSError(domain: "SpotRepository", code: -1)))
                        return
                    }
                    
                    do {
                        let spots = try snapshot.documents.compactMap { doc in
                            try self.decodeSpot(from: doc)
                        }
                        promise(.success(spots))
                    } catch {
                        promise(.failure(error))
                    }
                }
        }
        .eraseToAnyPublisher()
    }
    
    func listenToSpot(id: String) -> AnyPublisher<Spot?, Error> {
        Future { [weak self] promise in
            guard let self = self else {
                promise(.failure(NSError(domain: "SpotRepository", code: -1)))
                return
            }
            
            self.db.collection(self.spotsCollection).document(id)
                .addSnapshotListener { snapshot, error in
                    if let error = error {
                        promise(.failure(error))
                        return
                    }
                    
                    guard let snapshot = snapshot, snapshot.exists else {
                        promise(.success(nil))
                        return
                    }
                    
                    do {
                        let spot = try self.decodeSpot(from: snapshot)
                        promise(.success(spot))
                    } catch {
                        promise(.failure(error))
                    }
                }
        }
        .eraseToAnyPublisher()
    }
    
    private func decodeSpot(from doc: QueryDocumentSnapshot) throws -> Spot? {
        let data = doc.data()
        guard let name = data["name"] as? String,
              let latitude = data["latitude"] as? Double,
              let longitude = data["longitude"] as? Double,
              let type = data["type"] as? String,
              let currentCount = data["currentCount"] as? Int else {
            return nil
        }
        
        let lastUpdated: Date
        if let timestamp = data["lastUpdated"] as? Timestamp {
            lastUpdated = timestamp.dateValue()
        } else {
            lastUpdated = Date()
        }
        
        return Spot(
            id: doc.documentID,
            name: name,
            latitude: latitude,
            longitude: longitude,
            type: type,
            currentCount: currentCount,
            lastUpdated: lastUpdated
        )
    }
    
    private func decodeSpot(from doc: DocumentSnapshot) throws -> Spot? {
        guard let data = doc.data(),
              let name = data["name"] as? String,
              let latitude = data["latitude"] as? Double,
              let longitude = data["longitude"] as? Double,
              let type = data["type"] as? String,
              let currentCount = data["currentCount"] as? Int else {
            return nil
        }
        
        let lastUpdated: Date
        if let timestamp = data["lastUpdated"] as? Timestamp {
            lastUpdated = timestamp.dateValue()
        } else {
            lastUpdated = Date()
        }
        
        return Spot(
            id: doc.documentID,
            name: name,
            latitude: latitude,
            longitude: longitude,
            type: type,
            currentCount: currentCount,
            lastUpdated: lastUpdated
        )
    }
}

