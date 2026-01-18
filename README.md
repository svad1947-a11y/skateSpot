# SkateSpots - MVP iOS App

An iOS app that shows skateboard spots on a city map and displays how many people are skating at each spot right now.

## Features

- **Map Screen**: Display skate spots as colored pins on Google Maps
  - Green: 1-3 people
  - Yellow: 4-7 people
  - Red: 8+ people
- **Spot Details**: View spot information and check in/out (Russian UI: "Катаюсь тут" / "Уехал")
- **Live Updates**: Real-time skater counts via Firebase Firestore
- **Auto Check-out**: Automatic check-out after 90 minutes

## Technical Stack

- iOS 16.3+
- Swift + SwiftUI
- MVVM Architecture
- Google Maps SDK
- Firebase Firestore
- Firebase Anonymous Auth
- Push Notifications (stub)

## Setup Instructions

### 1. Prerequisites

- Xcode 15.0 or later
- iOS 16.3+ deployment target
- Firebase account
- Google Cloud Platform account (for Maps API)

### 2. Firebase Setup

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project or use an existing one
3. Add an iOS app to your project:
   - Bundle ID: `com.almaty.skateSpots` (or update in project settings)
   - Download `GoogleService-Info.plist`
4. Place `GoogleService-Info.plist` in the `skateSpots` folder in Xcode

### 3. Add Dependencies via Swift Package Manager

1. In Xcode, go to **File > Add Package Dependencies...**
2. Add Firebase SDK:
   - Enter: `https://github.com/firebase/firebase-ios-sdk`
   - Select: FirebaseAuth, FirebaseFirestore, FirebaseCore
   - Click **Add Package**
3. Add Google Maps SDK:
   - Enter: `https://github.com/googlemaps/ios-maps-sdk`
   - Select: GoogleMaps
   - Click **Add Package**

### 4. Add Files to Xcode Project

Add all the following files to your Xcode project (right-click on `skateSpots` folder > Add Files to "skateSpots"...):

**Models:**
- `Models/Spot.swift`
- `Models/CheckIn.swift`

**ViewModels:**
- `ViewModels/MapViewModel.swift`
- `ViewModels/SpotDetailViewModel.swift`

**Views:**
- `Views/MapView.swift`
- `Views/SpotDetailView.swift`

**Repositories:**
- `Repositories/SpotRepository.swift`
- `Repositories/CheckInRepository.swift`

**Services:**
- `Services/AuthService.swift`
- `Services/CheckInCleanupService.swift`
- `Services/NotificationService.swift`

### 5. Enable Google Maps API

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your Firebase project (or create one)
3. Enable **Maps SDK for iOS**:
   - Go to **APIs & Services** > **Library**
   - Search for "Maps SDK for iOS"
   - Click **Enable**
4. Create API Key (if needed):
   - The app uses the API key from `GoogleService-Info.plist`
   - Ensure the API key has Maps SDK for iOS enabled

### 6. Update Project Settings

1. Open project settings (click on project in navigator)
2. Select the **skateSpots** target
3. Go to **General** tab:
   - Set **iOS Deployment Target** to **16.3**
4. Go to **Signing & Capabilities**:
   - Enable **Push Notifications** capability (optional, for future use)
   - Enable **Background Modes** > **Background fetch** (for cleanup service)
5. Add location permissions to `Info.plist`:
   - Add `NSLocationWhenInUseUsageDescription` key with description
   - Add `NSLocationAlwaysAndWhenInUseUsageDescription` key (if needed)

### 7. Firebase Firestore Rules

Set up Firestore security rules in Firebase Console:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Spots collection - read for all, write for authenticated
    match /spots/{spotId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    
    // CheckIns collection - users can only manage their own check-ins
    match /checkIns/{checkInId} {
      allow read: if true;
      allow create: if request.auth != null && 
                       request.resource.data.userId == request.auth.uid;
      allow update, delete: if request.auth != null && 
                               resource.data.userId == request.auth.uid;
    }
  }
}
```

### 8. Create Firestore Collections

In Firebase Console > Firestore Database, create the following collections:

**spots** (collection):
- Document structure:
  - `id` (String)
  - `name` (String)
  - `latitude` (Number)
  - `longitude` (Number)
  - `type` (String) - "street", "park", "plaza", or "diy"
  - `currentCount` (Number)
  - `lastUpdated` (Timestamp)

**checkIns** (collection):
- Document structure:
  - `userId` (String)
  - `spotId` (String)
  - `checkInTime` (Timestamp)
  - `expiresAt` (Timestamp)

### 9. Add Sample Data (Optional)

Add a sample spot to test:

```json
{
  "name": "Embarcadero Plaza",
  "latitude": 37.7955,
  "longitude": -122.3933,
  "type": "plaza",
  "currentCount": 0,
  "lastUpdated": [current timestamp]
}
```

### 10. Build and Run

1. Select a simulator or device (iOS 16.3+)
2. Build and run (⌘R)
3. The app will automatically:
   - Initialize Firebase
   - Initialize Google Maps with API key from `GoogleService-Info.plist`
   - Sign in anonymously
   - Load spots from Firestore
   - Start background cleanup service

## Architecture

### MVVM Structure

- **Models**: `Spot`, `CheckIn` - Data structures
- **ViewModels**: `MapViewModel`, `SpotDetailViewModel` - Business logic
- **Views**: `MapView`, `SpotDetailView` - UI components
- **Repositories**: `SpotRepository`, `CheckInRepository` - Data access layer
- **Services**: `AuthService`, `CheckInCleanupService`, `NotificationService` - App services

### Key Features

- **Real-time Updates**: Uses Firestore listeners for live data
- **Auto Cleanup**: Background service removes expired check-ins every 5 minutes
- **One Check-in Per User**: Automatically removes previous check-in when creating new one
- **90-Minute Auto Check-out**: Check-ins expire after 90 minutes

## Notes

- The app uses anonymous authentication - no user accounts required
- Push notifications are stubbed for future implementation
- Map defaults to San Francisco coordinates - update in `GoogleMapView.makeUIView()` for your city
- All timestamps are stored as Firestore Timestamps and converted to Date objects
- Google Maps API key is automatically read from `GoogleService-Info.plist`
- UI text is in Russian: "Катаюсь тут" (I'm skating here) and "Уехал" (I've left)

## Troubleshooting

- **Build errors**: Ensure all files are added to the target and dependencies are installed
- **Firebase errors**: Verify `GoogleService-Info.plist` is in the project and properly configured
- **Google Maps not showing**: 
  - Verify Maps SDK for iOS is enabled in Google Cloud Console
  - Check that API key in `GoogleService-Info.plist` has Maps SDK enabled
  - Ensure location permissions are granted
- **No spots showing**: Verify Firestore has data and rules allow read access
- **Check-in not working**: Verify Anonymous Authentication is enabled in Firebase Console

