//
//  Spot.swift
//  skateSpots
//

import Foundation
import UIKit
import FirebaseFirestore

struct Spot: Identifiable, Codable {
    let id: String
    let name: String
    let latitude: Double
    let longitude: Double
    let type: String
    var currentCount: Int
    var lastUpdated: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case latitude
        case longitude
        case type
        case currentCount
        case lastUpdated
    }
    
    init(id: String, name: String, latitude: Double, longitude: Double, type: String, currentCount: Int = 0, lastUpdated: Date = Date()) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
        self.type = type
        self.currentCount = currentCount
        self.lastUpdated = lastUpdated
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        latitude = try container.decode(Double.self, forKey: .latitude)
        longitude = try container.decode(Double.self, forKey: .longitude)
        type = try container.decode(String.self, forKey: .type)
        currentCount = try container.decode(Int.self, forKey: .currentCount)
        
        // Handle Firestore Timestamp conversion
        if let timestamp = try? container.decode(Timestamp.self, forKey: .lastUpdated) {
            lastUpdated = timestamp.dateValue()
        } else if let date = try? container.decode(Date.self, forKey: .lastUpdated) {
            lastUpdated = date
        } else {
            lastUpdated = Date()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(latitude, forKey: .latitude)
        try container.encode(longitude, forKey: .longitude)
        try container.encode(type, forKey: .type)
        try container.encode(currentCount, forKey: .currentCount)
        try container.encode(Timestamp(date: lastUpdated), forKey: .lastUpdated)
    }
    
    // Pin color based on skater count
    var pinColor: PinColor {
        switch currentCount {
        case 0:
            return .gray
        case 1...3:
            return .green
        case 4...7:
            return .yellow
        default:
            return .red
        }
    }
}

enum PinColor {
    case gray, green, yellow, red
    
    var uiColor: UIColor {
        switch self {
        case .gray: return .systemGray
        case .green: return .systemGreen
        case .yellow: return .systemYellow
        case .red: return .systemRed
        }
    }
}

enum SpotType: String, CaseIterable {
    case street = "street"
    case park = "park"
    case plaza = "plaza"
    case diy = "diy"
    
    var displayName: String {
        rawValue.capitalized
    }
}

