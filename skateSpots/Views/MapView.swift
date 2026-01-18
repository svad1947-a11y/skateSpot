//
//  MapView.swift
//  skateSpots
//

import SwiftUI
import GoogleMaps

struct MapView: View {
    @StateObject private var viewModel: MapViewModel
    @State private var mapView: GMSMapView?
    @State private var markers: [String: GMSMarker] = [:]
    
    init(authService: AuthService) {
        _viewModel = StateObject(wrappedValue: MapViewModel(authService: authService))
    }
    
    var body: some View {
        ZStack {
            GoogleMapView(
                spots: viewModel.spots,
                onMarkerTapped: { spot in
                    viewModel.selectSpot(spot)
                },
                mapView: $mapView
            )
            .ignoresSafeArea()
            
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
        .sheet(item: $viewModel.selectedSpot) { spot in
            SpotDetailView(spotId: spot.id, authService: viewModel.authService)
        }
        .onAppear {
            viewModel.loadSpots()
            viewModel.startListening()
        }
    }
}

// Google Maps UIViewRepresentable wrapper
struct GoogleMapView: UIViewRepresentable {
    let spots: [Spot]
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

