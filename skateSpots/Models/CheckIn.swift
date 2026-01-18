//
//  CheckIn.swift
//  skateSpots
//

import Foundation
import FirebaseFirestore

struct CheckIn: Identifiable, Codable {
    let id: String
    let userId: String
    let spotId: String
    let checkInTime: Date
    let expiresAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId
        case spotId
        case checkInTime
        case expiresAt
    }
    
    init(id: String = UUID().uuidString, userId: String, spotId: String, checkInTime: Date = Date(), expiresAt: Date) {
        self.id = id
        self.userId = userId
        self.spotId = spotId
        self.checkInTime = checkInTime
        self.expiresAt = expiresAt
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        userId = try container.decode(String.self, forKey: .userId)
        spotId = try container.decode(String.self, forKey: .spotId)
        
        // Handle Firestore Timestamp conversion
        if let timestamp = try? container.decode(Timestamp.self, forKey: .checkInTime) {
            checkInTime = timestamp.dateValue()
        } else {
            checkInTime = try container.decode(Date.self, forKey: .checkInTime)
        }
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .expiresAt) {
            expiresAt = timestamp.dateValue()
        } else {
            expiresAt = try container.decode(Date.self, forKey: .expiresAt)
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encode(spotId, forKey: .spotId)
        try container.encode(Timestamp(date: checkInTime), forKey: .checkInTime)
        try container.encode(Timestamp(date: expiresAt), forKey: .expiresAt)
    }
    
    var isExpired: Bool {
        expiresAt < Date()
    }
}

