//
//  ContentView.swift
//  skateSpots
//
//  Created by 1234 on 17.01.2026.
//

import SwiftUI

struct ContentView: View {
//    @EnvironmentObject var authService: AuthService
    
    var body: some View {
        MapView(authService: authService)
            .preferredColorScheme(.dark)
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(authService())
    }
}
