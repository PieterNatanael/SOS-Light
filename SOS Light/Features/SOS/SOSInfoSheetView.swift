//
//  SOSInfoSheetView.swift
//  SOS Light
//
//  Extracted from ContentView for maintainability.
//

import SwiftUI

struct ShowAdsAndAppFunctionalityView: View {
    @Binding var isSoundOn: Bool
    var onConfirm: () -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color.black, Color(white: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        Text("SOS INFO")
                            .font(.system(size: 30, weight: .black, design: .rounded))
                            .tracking(1.5)
                            .foregroundColor(.white)
                        Spacer()
                    }

                    HStack {
                        Text("SOS Sound")
                            .font(.headline.bold())
                            .foregroundColor(.white)
                        Spacer()
                        Toggle("Sound", isOn: $isSoundOn)
                            .labelsHidden()
                            .toggleStyle(SwitchToggleStyle(tint: .white))
                    }
                    .padding()
                    .background(Color.white.opacity(0.08))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    )
                    .cornerRadius(12)

                    HStack {
                        Text("Also From Us")
                            .font(.title3.bold())
                            .foregroundColor(.white)
                        Spacer()
                    }

                    VStack(spacing: 8) {
                        AppCardView(systemImage: "battery.25", appName: "LBC - Low Battery Camera", appURL: "https://apps.apple.com/id/app/low-battery-camera/id6496689003")
                        AppCardView(systemImage: "desktopcomputer", appName: "Goodmood Screen Companion", appURL: "https://apps.apple.com/id/app/goodmood-screen-companion/id6765573775?mt=12")
                        AppCardView(systemImage: "waveform", appName: "LBVR - Low Battery Voice Recorder", appURL: "https://apps.apple.com/id/app/lbvr-low-battery-recorder/id6670330613")
                    }
                    .padding()
                    .background(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    )
                    .cornerRadius(12)

                    HStack {
                        Text("App Functionality")
                            .font(.title3.bold())
                            .foregroundColor(.white)
                        Spacer()
                    }

                    Text(
"""
   • Press 'Start SOS' to activate the SOS signal.
   • The screen and flash will blink in SOS pattern (three short signals, three long signals, and three short signals again).
   • Press 'Stop SOS' to deactivate the signal and stop the blinking.
   • Low Power: torch only with a dim screen and a longer pause between rounds, so the signal lasts much longer. The app suggests it when your battery drops below 20%.
   • Faster in an emergency: say "Hey Siri, Start SOS Light", or add the "Start SOS" shortcut to your Action button or Control Center (Settings › Action Button, or edit Control Center › Shortcut).
   • Tap the speaker to add a loud whistle-like tone in step with the light. It plays even in silent mode — turn your volume up. Leave it off if you need to stay quiet.
   • Tap 'Remind' while you wait for help: every 10 minutes (for 3 hours) a notification says it's time to signal. Lock your phone in between to save battery; tapping the reminder runs a 1-minute SOS round.
   • Press 'Call' for your local emergency numbers (police, ambulance, fire). Travelling? Tap Change to pick the country you're in. iPhone always asks before it dials.
   • 'Read Out to Rescuers' shows your GPS position in large type, as numbers and a Plus Code, so you can read it to an emergency operator. GPS works without mobile signal.
   • 'Show My Medical Info' (in Call for help) is a card for paramedics: blood type, allergies, medicines, conditions and languages. It stays only on this iPhone. Also set up Medical ID in the Health app so it shows on the Lock Screen.
   • Tap the book icon for the offline Survival Guide: first aid (bleeding, burns, CPR, broken bones), cold and heat, water, shelter, earthquakes, floods, fire, and making your battery last.
   • Going out? Tap 'Leave a trip plan' to text someone where you're going and when you'll be back. SOS Light reminds you to check in, and 'I'm Back Safe' lets them know you're OK.
   • Press 'Send My Location' to text your coordinates, a map link, the time and your battery level to your emergency contacts. Texts can get through on a weak signal without mobile data.
  
""")
                    .font(.body)
                    .foregroundColor(.white.opacity(0.86))
                    .multilineTextAlignment(.leading)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                    )
                    .cornerRadius(12)

                    HStack {
                        Text("""
                           Love SOS Light? Open SOS Relax to learn more.
                    """)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.86))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    Button("Close") {
                        onConfirm()
                    }
                    .font(.headline.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.white)
                    .foregroundColor(.black)
                    .cornerRadius(12)
                    .padding(.top, 4)
                }
                .padding()
            }
        }
    }
}

struct AppCardView: View {
    let systemImage: String
    let appName: String
    let appURL: String

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Image(systemName: systemImage)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(10)
                Text(appName)
                    .font(.headline.bold())
                    .foregroundColor(.white)
                Spacer()
            }
            .onTapGesture {
                if let url = URL(string: appURL) {
                    UIApplication.shared.open(url)
                }
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.06))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
        .cornerRadius(10)
    }
}
