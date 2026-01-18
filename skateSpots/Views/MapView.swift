//
//  MapView.swift
//  skateSpots
//

import SwiftUI
import GoogleMaps
import CoreLocation

struct MapView: View {
    @StateObject private var viewModel: MapViewModel
    @StateObject private var locationManager = LocationManager()
    @State private var mapView: GMSMapView?
    
    init(authService: AuthService) {
        _viewModel = StateObject(wrappedValue: MapViewModel(authService: authService))
    }
    
    var body: some View {
        ZStack {
            GoogleMapView(
                spots: viewModel.spots,
                activeSpot: viewModel.getCurrentSpot(),
                onMarkerTapped: { spot in
                    viewModel.selectSpot(spot)
                },
                mapView: $mapView
            )
            .ignoresSafeArea()
            
            VStack {
                // Lightweight spot overlay (top)
                if let spot = viewModel.selectedSpot {
                    SpotOverlay(spot: spot)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                
                Spacer()
                
                // Persistent footer
                MapFooter(
                    isCheckedIn: viewModel.currentCheckIn != nil || viewModel.isStreetSkating,
                    isStreetSkating: viewModel.isStreetSkating,
                    currentSpot: viewModel.getCurrentSpot(),
                    elapsedMinutes: viewModel.checkInElapsedMinutes,
                    onCheckIn: {
                        viewModel.checkIn(userLocation: locationManager.location?.coordinate)
                    },
                    onCheckOut: {
                        viewModel.checkOut()
                    }
                )
            }
            
            if viewModel.isLoading {
                ProgressView()
                    .scaleEffect(1.5)
                    .padding()
                    .background(Color.black.opacity(0.7))
                    .cornerRadius(10)
            }
            
            if let error = viewModel.errorMessage {
                VStack {
                    Text(error)
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.red.opacity(0.8))
                        .cornerRadius(10)
                        .padding()
                    Spacer()
                }
            }
        }
        .onAppear {
            viewModel.loadSpots()
            viewModel.startListening()
            locationManager.requestLocation()
        }
        .onChange(of: viewModel.currentCheckIn?.spotId) { spotId in
            // Zoom to active spot when checked in
            if let spotId = spotId,
               let spot = viewModel.spots.first(where: { $0.id == spotId }),
               let map = mapView {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    let camera = GMSCameraPosition.camera(
                        withLatitude: spot.latitude,
                        longitude: spot.longitude,
                        zoom: 15
                    )
                    map.animate(to: camera)
                }
            }
        }
    }
}

// Lightweight spot overlay
struct SpotOverlay: View {
    let spot: Spot
    
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(spot.name)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
                
                Text(spot.currentCount == 1 ? "1 катается" : "\(spot.currentCount) катаются")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.8))
        .cornerRadius(12)
        .padding(.horizontal, 16)
        .animation(.easeInOut, value: spot.id)
    }
}

// Persistent footer with check-in/check-out
struct MapFooter: View {
    let isCheckedIn: Bool
    let isStreetSkating: Bool
    let currentSpot: Spot?
    let elapsedMinutes: Int
    let onCheckIn: () -> Void
    let onCheckOut: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            Divider()
                .background(Color.gray.opacity(0.3))
            
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    if isCheckedIn {
                        if isStreetSkating {
                            Text("Катание на улице")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                        } else if let spot = currentSpot {
                            Text("\(spot.name) • \(spot.currentCount) чел")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                        }
                        
                        if elapsedMinutes > 0 {
                            Text("\(elapsedMinutes) мин")
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                    } else {
                        Text("Не отмечен")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    }
                }
                
                Spacer()
                
                Button(action: isCheckedIn ? onCheckOut : onCheckIn) {
                    Text(isCheckedIn ? "Уехал" : "Катаюсь")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 120, height: 44)
                        .background(isCheckedIn ? Color.red : Color.green)
                        .cornerRadius(12)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(height: 68)
            .background(Color.black.opacity(0.95))
        }
    }
}

// Location manager for user location
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published var location: CLLocation?
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }
    
    func requestLocation() {
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        location = locations.first
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Silently fail - app works without location
    }
}

// Google Maps UIViewRepresentable wrapper
struct GoogleMapView: UIViewRepresentable {
    let spots: [Spot]
    let activeSpot: Spot?
    let onMarkerTapped: (Spot) -> Void
    @Binding var mapView: GMSMapView?
    
    func makeUIView(context: Context) -> GMSMapView {
        // Default location: San Francisco (can be changed to user location)
        let camera = GMSCameraPosition.camera(
            withLatitude: 37.7749,
            longitude: -122.4194,
            zoom: 12
        )
        let map = GMSMapView.map(withFrame: .zero, camera: camera)
        map.isMyLocationEnabled = true
        map.settings.myLocationButton = true
        map.delegate = context.coordinator
        mapView = map
        return map
    }
    
    func updateUIView(_ map: GMSMapView, context: Context) {
        // Remove old markers
        map.clear()
        
        // Add markers for each spot
        for spot in spots {
            let marker = GMSMarker()
            marker.position = CLLocationCoordinate2D(
                latitude: spot.latitude,
                longitude: spot.longitude
            )
            marker.title = spot.name
            marker.snippet = spot.currentCount == 1 ? "1 катается" : "\(spot.currentCount) катаются"
            marker.icon = createPinIcon(for: spot)
            marker.userData = spot
            marker.map = map
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(onMarkerTapped: onMarkerTapped)
    }
    
    class Coordinator: NSObject, GMSMapViewDelegate {
        let onMarkerTapped: (Spot) -> Void
        
        init(onMarkerTapped: @escaping (Spot) -> Void) {
            self.onMarkerTapped = onMarkerTapped
        }
        
        func mapView(_ mapView: GMSMapView, didTap marker: GMSMarker) -> Bool {
            if let spot = marker.userData as? Spot {
                onMarkerTapped(spot)
            }
            return true
        }
        
        func mapView(_ mapView: GMSMapView, didTapAt coordinate: CLLocationCoordinate2D) {
            // Map tap clears selection - handled by parent view
        }
    }
    
    // Create custom pin icon with count
    private func createPinIcon(for spot: Spot) -> UIImage? {
        let size = CGSize(width: 40, height: 50)
        let renderer = UIGraphicsImageRenderer(size: size)
        
        return renderer.image { context in
            let color = spot.pinColor.uiColor
            
            // Draw pin shape (circle + triangle)
            let circleRect = CGRect(x: 4, y: 0, width: 32, height: 32)
            let path = UIBezierPath(ovalIn: circleRect)
            color.setFill()
            path.fill()
            
            // White border
            UIColor.white.setStroke()
            path.lineWidth = 2
            path.stroke()
            
            // Draw count text
            let text = "\(spot.currentCount)"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 14),
                .foregroundColor: UIColor.white
            ]
            let textSize = text.size(withAttributes: attributes)
            let textRect = CGRect(
                x: circleRect.midX - textSize.width / 2,
                y: circleRect.midY - textSize.height / 2,
                width: textSize.width,
                height: textSize.height
            )
            text.draw(in: textRect, withAttributes: attributes)
            
            // Draw triangle pointer
            let trianglePath = UIBezierPath()
            trianglePath.move(to: CGPoint(x: size.width / 2, y: 32))
            trianglePath.addLine(to: CGPoint(x: size.width / 2 - 4, y: 40))
            trianglePath.addLine(to: CGPoint(x: size.width / 2 + 4, y: 40))
            trianglePath.close()
            color.setFill()
            trianglePath.fill()
        }
    }
}

