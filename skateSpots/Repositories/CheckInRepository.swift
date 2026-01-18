//
//  CheckInRepository.swift
//  skateSpots
//

import Foundation
import FirebaseFirestore
import Combine

protocol CheckInRepositoryProtocol {
    func createCheckIn(userId: String, spotId: String) async throws -> CheckIn
    func deleteCheckIn(checkInId: String) async throws
    func getActiveCheckIn(userId: String) async throws -> CheckIn?
    func getActiveCheckInsForSpot(spotId: String) async throws -> [CheckIn]
    func deleteExpiredCheckIns() async throws
}

class CheckInRepository: CheckInRepositoryProtocol {
    private let db = Firestore.firestore()
    private let checkInsCollection = "checkIns"
    
    // Auto check-out after 90 minutes
    private let checkInDuration: TimeInterval = 90 * 60
    
    func createCheckIn(userId: String, spotId: String) async throws -> CheckIn {
        // Delete any existing check-in for this user first (one active check-in per user)
        if let existingCheckIn = try await getActiveCheckIn(userId: userId) {
            try await deleteCheckIn(checkInId: existingCheckIn.id)
        }
        
        let now = Date()
        let expiresAt = now.addingTimeInterval(checkInDuration)
        
        let checkIn = CheckIn(
            userId: userId,
            spotId: spotId,
            checkInTime: now,
            expiresAt: expiresAt
        )
        
        let checkInData: [String: Any] = [
            "userId": checkIn.userId,
            "spotId": checkIn.spotId,
            "checkInTime": Timestamp(date: checkIn.checkInTime),
            "expiresAt": Timestamp(date: checkIn.expiresAt)
        ]
        
        let docRef = try await db.collection(checkInsCollection).addDocument(data: checkInData)
        
        return CheckIn(
            id: docRef.documentID,
            userId: checkIn.userId,
            spotId: checkIn.spotId,
            checkInTime: checkIn.checkInTime,
            expiresAt: checkIn.expiresAt
        )
    }
    
    func deleteCheckIn(checkInId: String) async throws {
        try await db.collection(checkInsCollection).document(checkInId).delete()
    }
    
    func getActiveCheckIn(userId: String) async throws -> CheckIn? {
        let now = Timestamp(date: Date())
        let snapshot = try await db.collection(checkInsCollection)
            .whereField("userId", isEqualTo: userId)
            .whereField("expiresAt", isGreaterThan: now)
            .limit(to: 1)
            .getDocuments()
        
        guard let doc = snapshot.documents.first else { return nil }
        return try decodeCheckIn(from: doc)
    }
    
    func getActiveCheckInsForSpot(spotId: String) async throws -> [CheckIn] {
        let now = Timestamp(date: Date())
        let snapshot = try await db.collection(checkInsCollection)
            .whereField("spotId", isEqualTo: spotId)
            .whereField("expiresAt", isGreaterThan: now)
            .getDocuments()
        
        return try snapshot.documents.compactMap { doc in
            try decodeCheckIn(from: doc)
        }
    }
    
    func deleteExpiredCheckIns() async throws {
        let now = Timestamp(date: Date())
        let snapshot = try await db.collection(checkInsCollection)
            .whereField("expiresAt", isLessThanOrEqualTo: now)
            .getDocuments()
        
        let batch = db.batch()
        for doc in snapshot.documents {
            batch.deleteDocument(doc.reference)
        }
        try await batch.commit()
    }
    
    private func decodeCheckIn(from doc: QueryDocumentSnapshot) throws -> CheckIn? {
        let data = doc.data()
        guard let userId = data["userId"] as? String,
              let spotId = data["spotId"] as? String,
              let checkInTimeTimestamp = data["checkInTime"] as? Timestamp,
              let expiresAtTimestamp = data["expiresAt"] as? Timestamp else {
            return nil
        }
        
        return CheckIn(
            id: doc.documentID,
            userId: userId,
            spotId: spotId,
            checkInTime: checkInTimeTimestamp.dateValue(),
            expiresAt: expiresAtTimestamp.dateValue()
        )
    }
}

