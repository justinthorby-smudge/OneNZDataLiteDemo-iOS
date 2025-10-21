//
//  ContentView.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 29/08/2025.
//

import SwiftUI

struct ContentView: View {
    
    @State private var viewModel = ViewModel()
    private var networkPathService = NetworkPathService.shared
    
    init() {
        networkPathService.register(observer: viewModel)
    }
    
    var body: some View {
        ZStack {
            Color("background").ignoresSafeArea()
            backgroundOverlayImageView
            VStack(alignment: .center, spacing: 40) {
                connectionStatusView
                scoreboardView
                highlightsContainerView
                Spacer()
                bottomView
            }
            .padding(.top, 40)
            .padding(.bottom, 20)
        }
        .task {
            await viewModel.requestScore()
        }
    }
    
    // MARK: BackgroundOverlayImage view
    
    private var backgroundOverlayImageView: some View {
        VStack {
            Spacer()
            Image("warriors-transparent")
                .resizable()
                .scaledToFit()
                .clipped()
                .padding(.bottom, -80)
        }
    }
    
    // MARK: Connection Status View
    
    private var connectionStatusView: some View {
        VStack {
            connectionStatusBadge
                .padding(12)
            connectionStatusText
                .font(.system(size: 14, weight: .semibold))
        }
    }
    
    private var connectionStatusBadge: some View {
        ZStack {
            Circle()
                .fill(.white)
                .frame(width: 45, height: 45)
                .shadow(color: .white, radius: 5)
            Image(systemName: viewModel.connectivity.systemIconName)
                .symbolRenderingMode(.monochrome)
                .foregroundStyle(viewModel.connectivity.iconTintColur)
                .font(.system(size: 24, weight: .semibold))
        }
    }
    
    private var connectionStatusText: some View {
        Text(viewModel.connectivity.description)
            .foregroundStyle(.white)
    }
    
    // MARK: Scoreboard View
    
    private var scoreboardView: some View {
        ZStack {
            Rectangle()
                .fill(Color("scoreboardBackground"))
                .cornerRadius(20)
                .padding(.horizontal, 20)
            HStack {
                teamScoreView(team: .warriors, score: viewModel.warriorsScore)
                timeView()
                teamScoreView(team: .titans, score: viewModel.titansScore)
            }
            .padding(.horizontal, 20)
        }
        .frame(height: 200)
    }
    
    private func teamScoreView(team: Team, score: Int) -> some View {
        VStack(alignment: .center, spacing: 10) {
            Text(String(score))
                .font(.system(size: 60, weight: .semibold))
                .foregroundStyle(.black)
            Image(team.logoResName)
                .resizable()
                .scaledToFit()
                .frame(width: 50, height: 50)
        }
        .frame(width: 100)
    }
    
    private func timeView() -> some View {
        ZStack {
            Rectangle()
                .frame(width: 130, height: 40)
                .foregroundStyle(Color("scoreboardTimeBackground"))
                .clipShape(.capsule)
            Text(viewModel.remainingTimeInHalfFormatted)
                .frame(width: 130, height: 40)
        }
    }
    
    // MARK: Highligts View
    
    private var highlightsContainerView: some View {
        Group {
            if viewModel.connectivity == .none {
                highlightsTextView("No network. Try again later.")
            }
            else if viewModel.connectivity == .limited {
                highlightsTextView("Highlights unavailable under limited network conditions.")
            }
            else if viewModel.playingVideo {
                highlightsTextView("We hope to bring you highlights before 2026 season!\n\nRefresh the score to reset this view.")
            }
            else {
                highlightsView
            }
        }
        .frame(width: 320, height: 180)
        .cornerRadius(10)
    }
    
    private var highlightsView: some View {
        ZStack {
            Image("highlightsSnapshot")
                .resizable()
                .scaledToFill()
                .overlay(
                    Color.black.opacity(0.2)
                )
            
            ZStack {
                Circle()
                    .frame(width: 52)
                    .glassEffect()
                Image(systemName: "play.fill")
                    .font(Font.system(size: 17, weight: .bold))
                    .foregroundStyle(.white)
            }
            .onTapGesture {
                viewModel.playingVideo = true
            }
        }
    }
    
    private func highlightsTextView(_ text: String) -> some View {
        return ZStack {
            Color.black.opacity(0.2)
            Text(text)
                .font(Font.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
        }
    }
    
    // MARK: Bottom View
    
    private var bottomView: some View {
        HStack {
            Button(action: {
                Task {
                    await viewModel.requestScore()
                }
                
                // Reset the video playing state
                viewModel.playingVideo = false
            }) {
                Label("Refresh Score", systemImage: "arrow.clockwise")
            }
            .padding(.horizontal, 20)
            .frame(height: 50)
            .foregroundStyle(Color(.white))
            .font(.system(size: 16, weight: .bold))
            .background(Color("button"))
            .clipShape(Capsule())
        }
    }
}

#Preview {
    ContentView()
}
