//
//  SpotDetailView.swift
//  skateSpots
//

import SwiftUI

struct SpotDetailView: View {
    @StateObject private var viewModel: SpotDetailViewModel
    @Environment(\.dismiss) private var dismiss
    
    init(spotId: String, authService: AuthService) {
        _viewModel = StateObject(wrappedValue: SpotDetailViewModel(spotId: spotId, authService: authService))
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color.black.ignoresSafeArea()
                
                if viewModel.isLoading && viewModel.spot == nil {
                    ProgressView()
                        .scaleEffect(1.5)
                        .tint(.white)
                } else if let spot = viewModel.spot {
                    VStack(spacing: 24) {
                        // Spot name
                        Text(spot.name)
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.top, 20)
                        
                        // Spot type
                        Text(spot.type.capitalized)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.gray)
                        
                        Spacer()
                        
                        // Live skater count
                        VStack(spacing: 8) {
                            Text("\(spot.currentCount)")
                                .font(.system(size: 72, weight: .bold))
                                .foregroundColor(Color(spot.pinColor.uiColor))
                            
                            Text(spot.currentCount == 1 ? "катается" : "катаются")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        // Action buttons
                        VStack(spacing: 16) {
                            if viewModel.isCheckedIn {
                                Button(action: {
                                    viewModel.checkOut()
                                }) {
                                    Text("Уехал")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.red)
                                        .cornerRadius(12)
                                }
                                .disabled(viewModel.isLoading)
                            } else {
                                Button(action: {
                                    viewModel.checkIn()
                                }) {
                                    Text("Катаюсь тут")
                                        .font(.system(size: 18, weight: .semibold))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.green)
                                        .cornerRadius(12)
                                }
                                .disabled(viewModel.isLoading)
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                        
                        // Last updated
                        if let lastUpdated = formatDate(spot.lastUpdated) {
                            Text("Обновлено: \(lastUpdated)")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                                .padding(.bottom, 8)
                        }
                    }
                    .padding()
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
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            viewModel.loadSpot()
            viewModel.startListening()
        }
    }
    
    private func formatDate(_ date: Date) -> String? {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

