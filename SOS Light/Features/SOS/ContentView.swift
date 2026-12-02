//
//  ContentView.swift
//  SOS Light
//
//  Created by Pieter Yoshua Natanael on 11/06/24.
//
//SOS Light is designed to maximize the chances of getting help in emergency situations, both indoors and outdoors, for users of all ages. With a simple tap, the app activates your screen and camera flash to blink a Morse code: SOS
//link Apple store :https://apps.apple.com/app/s0s-light/id6504213303

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = SOSViewModel()
    @State private var showAdsAndAppFunctionality = false
    @State private var pulse = false
    @State private var showSendLocation = false
    // Requests from Siri / Shortcuts / Action button (see SOSIntents.swift).
    @ObservedObject private var actionRouter = SOSActionRouter.shared
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 28) {
                HStack {
                    Text("SOS LIGHT")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                        .tracking(2)
                    Spacer()
                    Button(action: {
                        viewModel.isSoundOn.toggle()
                    }) {
                        Image(systemName: viewModel.isSoundOn ? "speaker.wave.3.fill" : "speaker.slash.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .frame(width: 24, height: 24)
                            .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                            .padding(10)
                            .overlay(
                                Circle()
                                    .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.5) : Color.white.opacity(0.45), lineWidth: 1)
                            )
                    }
                    .accessibilityLabel(viewModel.isSoundOn ? "SOS sound on" : "SOS sound off")
                    .accessibilityHint("Plays a loud tone with the light signal, even in silent mode")
                    Button(action: {
                        showAdsAndAppFunctionality = true
                    }) {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                            .padding(10)
                            .overlay(
                                Circle()
                                    .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.5) : Color.white.opacity(0.45), lineWidth: 1)
                            )
                    }
                }
                .padding(.top, geometry.safeAreaInsets.top + 8)

                VStack(spacing: 10) {
                    Text(viewModel.isSOSActive ? "BROADCASTING" : "STANDBY")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .tracking(1.2)
                        .foregroundColor(viewModel.screenColor == .white ? .black.opacity(0.8) : .white.opacity(0.8))

                    HStack(spacing: 10) {
                        Circle()
                            .fill(viewModel.screenColor == .white ? Color.black : Color.white)
                            .frame(width: 8, height: 8)
                            .opacity(viewModel.isSOSActive ? (pulse ? 0.25 : 1.0) : 0.35)

                        Text(viewModel.isSOSActive ? "SOS ACTIVE" : "SOS INACTIVE")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                    }
                }

                ZStack {
                    Circle()
                        .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.2) : Color.white.opacity(0.2), lineWidth: 1)
                        .frame(width: 240, height: 240)

                    Circle()
                        .stroke(viewModel.screenColor == .white ? Color.black.opacity(0.35) : Color.white.opacity(0.35), lineWidth: 2)
                        .frame(width: 210, height: 210)
                        .scaleEffect(viewModel.isSOSActive && pulse ? 1.08 : 1.0)
                        .opacity(viewModel.isSOSActive ? 1 : 0.5)
                        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)

                    Button(action: {
                        viewModel.toggleSOS()
                    }) {
                        Text(viewModel.isSOSActive ? "STOP SOS" : "START SOS")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .tracking(1)
                            .frame(width: 170, height: 170)
                            .background(viewModel.screenColor == .white ? Color.black : Color.white)
                            .foregroundColor(viewModel.screenColor == .white ? .white : .black)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(viewModel.screenColor == .white ? Color.black : Color.white, lineWidth: 2)
                            )
                    }
                    .shadow(color: (viewModel.screenColor == .white ? Color.black : Color.white).opacity(0.15), radius: 12, x: 0, y: 6)
                }

                Button(action: {
                    showSendLocation = true
                }) {
                    Label("SEND MY LOCATION", systemImage: "location.fill")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .frame(maxWidth: 280)
                        .padding(.vertical, 14)
                        .foregroundColor(viewModel.screenColor == .white ? .black : .white)
                        .overlay(
                            Capsule()
                                .stroke(viewModel.screenColor == .white ? Color.black : Color.white, lineWidth: 1.5)
                        )
                }
                .accessibilityHint("Opens a text message with your location for your emergency contacts")
                .sheet(isPresented: $showSendLocation) {
                    SendLocationView(isPresented: $showSendLocation)
                }

                Text(viewModel.isSoundOn
                     ? "Sound is ON: a loud tone plays with the light, even in silent mode. Turn your volume all the way up."
                     : "Tap once to send the SOS signal pattern with flash + screen. Tap the speaker to add a loud sound.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundColor(viewModel.screenColor == .white ? .black.opacity(0.7) : .white.opacity(0.7))
                    .padding(.horizontal)
                
                Spacer(minLength: 10)
//                Text("❤️ Love SOS Light? Open SOS Relax to learn more")
//                    .font(.footnote)
//                    .multilineTextAlignment(.center)
//                    .padding(.horizontal)
//                    .padding()
                
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 22)
            .background(viewModel.screenColor.edgesIgnoringSafeArea(.all))
            .sheet(isPresented: $showAdsAndAppFunctionality) {
                ShowAdsAndAppFunctionalityView(isSoundOn: $viewModel.isSoundOn, onConfirm: {
                    showAdsAndAppFunctionality = false
                })
            }
            .onAppear {
                pulse = true
                handlePendingAction()
            }
        }
        // iOS suspends the app in the background, which freezes the pattern
        // and can leave the torch stuck on. Stop cleanly so the torch is off
        // and the UI matches reality when the user returns.
        .onChange(of: scenePhase) { phase in
            if phase == .background && viewModel.isSOSActive {
                viewModel.stopSOS()
            }
            if phase == .active {
                handlePendingAction()
            }
        }
        .onChange(of: actionRouter.pendingAction) { _ in
            handlePendingAction()
        }
    }

    // Only act once the app is actually in the foreground: a shortcut can
    // run while the app is still coming up from the background, and SOS
    // started then would be stopped by the background handler above.
    private func handlePendingAction() {
        guard scenePhase == .active, let action = actionRouter.consume() else { return }
        switch action {
        case .startSOS:
            if !viewModel.isSOSActive { viewModel.startSOS() }
        case .stopSOS:
            if viewModel.isSOSActive { viewModel.stopSOS() }
        case .sendLocation:
            showSendLocation = true
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        MainAppView()
    }
}



