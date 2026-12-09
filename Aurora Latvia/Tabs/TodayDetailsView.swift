//
//  TodayDetailsView.swift
//  Aurora Latvia
//
//  Created by Sergey Klus on 18/10/2026.
//

import SwiftUI
import WeatherKit
import Charts

struct TodayDetailsView: View {
    @State private var locationManager = LocationManager()
    @State private var weatherManager = WeatherManager()
    
    @State private var tonightCloudCover: [CloudCover] = []
    @State private var kpIndex: KpItem? = nil
    @State private var tonightKpIndexes: [KpItem] = []
    @State private var currentWindMagnitude: CurrentRTSWWindMagnitude?
    @State private var currentWindSpeed: CurrentRTSWWindSpped?
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.background.ignoresSafeArea(.all)
                ScrollView {
                    VStack(spacing: 12) {
                        KpIndexCardView(kpIndex: kpIndex, tonightKpIndexes: tonightKpIndexes)
                        
                        CloudCoverView(tonightCloudCover: tonightCloudCover, currentWeather: weatherManager.currentWeather)
                        
                        VStack(spacing: 20) {
                            HStack(spacing: 10) {
                                Image(systemName: "moon")
                                    .foregroundStyle(.moonMain)
                                    .frame(width: 30, height: 30)
                                    .background(.moonLight, in: .rect(corners: .concentric(minimum: .fixed(10))))
                                
                                VStack(alignment: .leading) {
                                    Text("Darkness and the Moon")
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(.cardText)
                                    
                                    Text("Dark 20:25 – 06:00 · Moon 12%")
                                        .font(.system(size: 12))
                                        .foregroundStyle(.cardTextSecondary)
                                }
                                
                                Spacer()
                                
                                Text("Good")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.mainGreen)
                            }
                        }
                        .padding()
                        .background(.cardBackground, in: .rect(corners: .concentric(minimum: .fixed(24))))
                        
                        SolarWindCardView(currentWindMagnitude: currentWindMagnitude, currentWindSpeed: currentWindSpeed)
                    }
                    .padding()
                }
            }
            .task {
                Task {
                    await reloadData()
                }
            }
            // Re-runs every time LocationManager publishes a new location.
            .task(id: locationManager.location) {
                guard let location = locationManager.location else { return }
                await weatherManager.getCurrentWeather(for: location)
                tonightCloudCover = weatherManager.getTonightCloudCover()
            }
            .navigationBarTitle("Today")
            .toolbar {
                ToolbarItem {
                    if isLoading {
                        ProgressView()
                    } else {
                        Button("Refresh", systemImage: "arrow.trianglehead.clockwise.rotate.90") {
                            Task {
                                await reloadData()
                            }
                        }
                    }
                }
            }
        }
    }
    
    private func reloadData() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        // Weather is loaded by .task(id:) once the new location arrives.
        locationManager.requestLocation()
        
        let kpResult = await NetworkManager.getKp()
        kpIndex = kpResult.getCurrentKpIndex()
        tonightKpIndexes = kpResult.getIndexesForCurrentNight()
        
        let magResult = await NetworkManager.getRtswMagnitude()
        currentWindMagnitude = magResult.getCurrentMagnitude()
        
        let windResult = await NetworkManager.getRtswWind()
        currentWindSpeed = windResult.getCurrentSpeedAndDensity()
    }
}

#Preview {
    TabView {
        TodayDetailsView()
            .tabItem {
                Label("Today", systemImage: "square.grid.2x2")
            }
    }
    .tint(.selectedTabItem)
}
