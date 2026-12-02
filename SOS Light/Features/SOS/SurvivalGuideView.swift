//
//  SurvivalGuideView.swift
//  SOS Light
//
//  Offline survival guide. Short, practical steps for the
//  situations SOS Light users are most likely to face, readable under
//  stress. Built into the app, so it works with no signal.
//
//  Content follows widely published public guidance (Red Cross / first-aid
//  basics, FEMA, national weather and search-and-rescue services). It is
//  general information, not a substitute for training or for calling
//  emergency services — the guide says so up front.
//

import SwiftUI

// MARK: - Content

struct GuideTopic: Identifiable {
    let id: String
    let icon: String
    let title: String
    let summary: String
    let steps: [String]
    let urgent: [String] // "Get help now if…"
}

enum SurvivalGuide {
    // Medical first-aid topics are held back until someone with first-aid
    // training has reviewed them. Their text stays here; remove an id from
    // this set to show that topic again.
    static let heldForReview: Set<String> = ["bleeding", "fracture", "burns", "cpr", "shock"]

    static var topics: [GuideTopic] {
        allTopics.filter { !heldForReview.contains($0.id) }
    }

    static let allTopics: [GuideTopic] = [
        GuideTopic(
            id: "lost", icon: "map", title: "Lost",
            summary: "Stop moving. Most people are found faster when they stay put.",
            steps: [
                "S.T.O.P.: Stop, Think, Observe, Plan. Sit down and breathe before doing anything.",
                "If anyone knows where you went, stay where you are. Walking usually takes you further from searchers.",
                "Try to call or text for help. Send My Location works on a weak signal; move to higher, open ground for a better one.",
                "Make yourself easy to see: open ground, bright clothing spread out, light at night.",
                "Signal in threes: three whistles, three shouts or three flashes, then listen.",
                "Save battery: Low Power SOS, low brightness, and lock the phone between signals."
            ],
            urgent: ["Darkness, bad weather or cold is coming and nobody knows where you are."]
        ),
        GuideTopic(
            id: "signal", icon: "light.max", title: "Signalling for Help",
            summary: "Three of anything means \"help\". Light and sound carry further than shouting.",
            steps: [
                "SOS in Morse is three short, three long, three short. SOS Light does this for you.",
                "Signal for about a minute, then stay quiet and listen for a reply. Repeat every 10–15 minutes.",
                "A whistle carries much further than your voice and uses less energy.",
                "In daylight, flash sunlight with a mirror, phone screen or anything shiny toward aircraft or distant people.",
                "Make a large \"V\" (need help) or \"X\" (need medical help) on open ground with rocks, branches or clothing, as big as you can.",
                "Three fires or three piles in a triangle is a recognised distress signal. Only light fires where it is safe."
            ],
            urgent: []
        ),
        GuideTopic(
            id: "cold", icon: "thermometer.snowflake", title: "Cold & Hypothermia",
            summary: "Cold creeps up quietly. Get out of the wind, stay dry, and protect the body's core.",
            steps: [
                "Get out of wind and rain. Wet clothing loses most of its warmth, so change into dry clothes if you have any.",
                "Sit on something (pack, branches, foam) rather than bare ground; the ground pulls heat away fast.",
                "Cover your head and neck. Put on all dry layers you have.",
                "Huddle together with others, sharing warmth.",
                "Warning signs: strong shivering, clumsy hands, slurred speech, confusion, unusual tiredness.",
                "Warm the person gently, starting with the chest, neck, armpits and groin. Warm (not hot) sweet drinks only if they're fully awake.",
                "Handle a very cold person gently and keep them lying flat. Don't rub their arms or legs, and no alcohol.",
                "If they become unresponsive and aren't breathing normally, call emergency services. The operator will guide you through CPR."
            ],
            urgent: ["Shivering stops while still cold, or the person becomes confused or very drowsy."]
        ),
        GuideTopic(
            id: "heat", icon: "sun.max", title: "Heat & Heat Stroke",
            summary: "Get into shade, cool down, and drink before you're very thirsty.",
            steps: [
                "Rest in shade during the hottest hours. Move in the early morning or evening.",
                "Wear loose, light clothing and cover your head from direct sun.",
                "Heat exhaustion: heavy sweating, weakness, headache, nausea, dizziness. Rest in shade, loosen clothing, sip water.",
                "Cool the body: wet the skin and fan it, or put cool wet cloths on the neck, armpits and groin.",
                "Not better within 30 minutes? Treat it as heat stroke and get help.",
                "Heat stroke is life-threatening: confusion, hot skin, fainting or seizures. Call emergency services, then cool them as fast as you can, with cold water over the whole body if possible.",
                "Don't give drinks to someone who is confused or not fully awake."
            ],
            urgent: ["Confusion, collapse, seizure, or very hot skin."]
        ),
        GuideTopic(
            id: "water", icon: "drop", title: "Water",
            summary: "Water matters more than food. Drink what you need; don't save it while you dehydrate.",
            steps: [
                "Drink small amounts regularly. Saving water while getting dehydrated makes you think less clearly.",
                "Reduce water loss: stay in shade, move less in heat, breathe through your nose.",
                "Safest sources: rain, flowing clear streams, springs. Avoid still, smelly or discoloured water if you can.",
                "Boiling makes water safe: a rolling boil for 1 minute (3 minutes at high altitude). Let it cool.",
                "Only if you can't treat water and are becoming badly dehydrated: clear, flowing water is the less risky choice.",
                "Never drink seawater or urine; they make dehydration worse."
            ],
            urgent: ["Very little or dark urine, dizziness, or confusion."]
        ),
        GuideTopic(
            id: "shelter", icon: "house", title: "Shelter & Night",
            summary: "A small, dry, insulated space close to where you are is enough.",
            steps: [
                "Choose a spot out of the wind, away from flood paths, dead trees and loose rock.",
                "Stay near open ground where searchers can see you or your signal.",
                "Insulation underneath matters most: a thick layer of dry leaves, branches or your pack.",
                "Keep the space small so your body heat warms it.",
                "At night, keep your light ready but off until you hear or see searchers, to save battery."
            ],
            urgent: []
        ),
        GuideTopic(
            id: "bleeding", icon: "bandage", title: "Severe Bleeding",
            summary: "Press hard on the wound and don't let go.",
            steps: [
                "Call emergency services, or get someone else to call.",
                "If you can, put gloves or a plastic bag between your hand and the blood.",
                "Press firmly and directly on the wound with a cloth, clothing or your hand.",
                "Keep pressing without lifting to check. If blood soaks through, add more cloth on top and press harder.",
                "Something stuck in the wound? Don't pull it out. Press firmly around it instead.",
                "Bleeding from an arm or leg that won't stop with pressure: if you have a tourniquet and know how, apply it 5–7 cm above the wound (not over a joint), tighten until bleeding stops, and note the time. Don't loosen or remove it; leave that to medical help.",
                "Keep the person lying down and warm."
            ],
            urgent: ["Blood spurting or pooling, or bleeding that doesn't slow with firm pressure."]
        ),
        GuideTopic(
            id: "fracture", icon: "figure.walk", title: "Broken Bones & Sprains",
            summary: "Keep it still in the position you found it.",
            steps: [
                "Don't try to straighten a limb that looks bent or out of place.",
                "Bone through the skin? Cover it loosely with a clean cloth. Don't push it back in.",
                "Keep it still: pad around it and support it with clothing, a pack or a splint (stick, rolled magazine) tied above and below the injury.",
                "Check fingers or toes past the injury stay warm and pink. Loosen ties if they go numb, pale or blue.",
                "Cool a sprain with cold water or a cold cloth for up to 20 minutes at a time (not ice directly on skin), and raise it if that's comfortable.",
                "Suspected neck or back injury: don't move the person unless they're in danger where they are. Keep their head still, in line with their body."
            ],
            urgent: ["Bone through the skin, a cold or pale limb, or a possible neck or back injury."]
        ),
        GuideTopic(
            id: "burns", icon: "flame", title: "Burns",
            summary: "Cool it with running water for 20 minutes. No ice, no creams.",
            steps: [
                "Electrical burn: don't touch the person until the power is switched off or they're away from the source.",
                "Chemical burn: brush off any dry chemical, then rinse with plenty of running water.",
                "Cool the burn under cool running water for 20 minutes, as soon as you can.",
                "Remove rings, watches and tight clothing near the burn, unless stuck to it.",
                "Cover loosely with cling film or a clean, non-fluffy cloth. Lay cling film on the burn; don't wrap it tightly around an arm or leg.",
                "Don't use ice, butter, oil or creams, and don't pop blisters.",
                "Keep the rest of the person warm while you cool the burn."
            ],
            urgent: [
                "Burns larger than the person's hand, or on the face, hands, feet or genitals.",
                "White, leathery or charred skin.",
                "Any electrical or chemical burn.",
                "Coughing, a hoarse voice or trouble breathing after smoke or fire.",
                "Any burn to a child or a pregnant person."
            ]
        ),
        GuideTopic(
            id: "cpr", icon: "heart", title: "Unresponsive Person & CPR",
            summary: "Not breathing normally? Call for help and push hard and fast in the centre of the chest.",
            steps: [
                "Check for danger, then tap their shoulders and shout. No response? Call emergency services.",
                "Tilt the head back gently and look, listen and feel for normal breathing for up to 10 seconds. Occasional gasps are not normal breathing.",
                "Not breathing normally (adult): push hard and fast in the centre of the chest, about 5–6 cm deep, 100–120 times a minute. Keep going until help arrives or they recover.",
                "For a child or baby, push more gently. The emergency operator will tell you exactly how.",
                "If a defibrillator (AED) is nearby, send someone for it. Switch it on and follow its spoken instructions.",
                "The emergency operator can coach you through CPR on speaker.",
                "Breathing normally: roll them onto their side (recovery position) so the airway stays clear, and keep checking."
            ],
            urgent: ["Anyone unresponsive and not breathing normally. Start CPR now."]
        ),
        GuideTopic(
            id: "shock", icon: "waveform.path.ecg", title: "Shock",
            summary: "After a serious injury: lay them down, keep them warm, get help.",
            steps: [
                "Signs: pale, cold, clammy skin; fast, weak pulse; fast breathing; confusion or anxiety.",
                "Call emergency services.",
                "Lay the person down. Treat any cause you can, such as bleeding.",
                "Severe allergic reaction (swelling, trouble breathing)? If they have an adrenaline auto-injector, help them use it.",
                "Loosen tight clothing and keep them warm with a cover underneath and on top.",
                "Don't give food or drink.",
                "Stay with them, reassure them, and keep checking breathing. If they stop breathing normally, start CPR."
            ],
            urgent: ["Always: shock is a medical emergency."]
        ),
        GuideTopic(
            id: "trapped", icon: "building.2", title: "Trapped After a Collapse",
            summary: "Protect your breathing and make noise that carries without exhausting you.",
            steps: [
                "Cover your nose and mouth with cloth to filter dust.",
                "Move as little as possible so you don't kick up dust or shift debris.",
                "Tap on a pipe or wall so rescuers can hear you. Use a whistle or SOS Light sound if you have it.",
                "Shout only as a last resort; it uses energy and you can breathe in dust.",
                "Don't light matches or lighters; there may be gas."
            ],
            urgent: []
        ),
        GuideTopic(
            id: "earthquake", icon: "waveform", title: "Earthquake",
            summary: "Drop, Cover, Hold On.",
            steps: [
                "Drop to your hands and knees.",
                "Cover your head and neck, under a sturdy table if one is close.",
                "Hold on until the shaking stops.",
                "Stay away from windows and things that can fall. Don't run outside during shaking.",
                "Outside: move away from buildings, trees and power lines.",
                "Afterwards, expect aftershocks. Near the coast, move to high ground if the shaking was strong or long."
            ],
            urgent: []
        ),
        GuideTopic(
            id: "flood", icon: "cloud.heavyrain", title: "Flood",
            summary: "Turn around, don't drown. Moving water is far stronger than it looks.",
            steps: [
                "Move to higher ground immediately.",
                "Never walk or drive through flood water. 15 cm of moving water can knock you over; 30 cm can sweep a car away.",
                "Stay away from rivers, drains and storm channels.",
                "Trapped in a building: go to the highest floor, but not a closed attic where you could be trapped. Get onto the roof only if you must.",
                "Signal from a window or the roof with light, sound and bright cloth."
            ],
            urgent: []
        ),
        GuideTopic(
            id: "fire", icon: "smoke", title: "Fire & Smoke",
            summary: "Get out, stay low, stay out.",
            steps: [
                "Get out fast. Don't stop for belongings.",
                "Stay low under smoke; the cleanest air is near the floor.",
                "Feel doors with the back of your hand before opening. If hot, use another way out.",
                "If your clothes catch fire: stop, drop and roll.",
                "Can't get out: close the door, block gaps with cloth, and signal from a window.",
                "Wildfire: follow official evacuation instructions. If you're cut off, move away from the fire's path, never uphill ahead of it."
            ],
            urgent: []
        ),
        GuideTopic(
            id: "battery", icon: "battery.25", title: "Phone Battery & Charging",
            summary: "Your phone is your lifeline. Plan its battery like water, and charge it whenever you can.",
            steps: [
                "Send your location to someone early, while you still have plenty of battery. Don't wait until it's almost empty.",
                "Turn on Low Power Mode (Settings › Battery) and SOS Light's Low Power SOS.",
                "Turn brightness to minimum and lock the phone whenever you're not using it.",
                "No signal? Airplane Mode stops the phone searching for a network, which drains battery fast. Turn it off now and then to try to send a message. Don't use Airplane Mode while you're waiting for emergency services to call you back.",
                "Use Remind so you only signal every 10 minutes instead of continuously.",
                "Keep the phone warm, inside your clothes. Cold can make the battery drop suddenly or switch the phone off. Warming it up again often brings the charge back.",
                "Close other apps. Don't play games, music or videos.",
                "Charging: a power bank is the most reliable way. A 10,000 mAh one charges most iPhones about twice.",
                "A solar panel works in open sun but very slowly under trees or clouds. Charge a power bank with it by day, then the phone at night.",
                "A car, motorbike or boat with a USB charger works too. Keep the engine running so you don't drain its battery.",
                "Some headlamps, GPS units and hand-crank radios have a USB port. Small adapters can charge a phone from AA batteries.",
                "Skip \"survival hacks\" like fruit or potato batteries. They make far too little power to charge a phone."
            ],
            urgent: []
        )
    ]
}

// MARK: - List

struct SurvivalGuideView: View {
    @CurrentTheme private var theme
    @Binding var isPresented: Bool
    @State private var search = ""
    @State private var showCall = false

    private var filtered: [GuideTopic] {
        guard !search.isEmpty else { return SurvivalGuide.topics }
        return SurvivalGuide.topics.filter { topic in
            topic.title.localizedCaseInsensitiveContains(search)
                || topic.summary.localizedCaseInsensitiveContains(search)
                || topic.steps.contains { $0.localizedCaseInsensitiveContains(search) }
        }
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    Text("Works offline. Call emergency services first if you can; this guide is general information, not a substitute for training.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                // Always visible, including while searching, so anyone looking
                // for first aid is pointed to a trained operator.
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Someone is hurt?", systemImage: "cross.case.fill")
                            .font(.headline)
                        Text("Call emergency services. The operator can coach you through first aid step by step, on speaker.")
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("No signal? Keep the person still, warm and lying down, and signal for help.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Button(action: { showCall = true }) {
                            Label("Call for Help", systemImage: "phone.fill")
                                .font(.subheadline.bold())
                        }
                        .padding(.top, 2)
                    }
                    .padding(.vertical, 4)
                }
                Section {
                    ForEach(filtered) { topic in
                        NavigationLink(destination: GuideTopicView(topic: topic)) {
                            HStack(spacing: 14) {
                                Image(systemName: topic.icon)
                                    .font(.system(size: 20, weight: .semibold))
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(topic.title).font(.headline)
                                    Text(topic.summary)
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                        .lineLimit(2)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search, e.g. cold")
            .navigationTitle("Survival Guide")
            .sheet(isPresented: $showCall) { EmergencyCallView(isPresented: $showCall) }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { isPresented = false }
                }
            }
        }
        .navigationViewStyle(.stack)
        .preferredColorScheme(.dark)
        .accentColor(theme.isModern ? theme.accent : nil)
    }
}

// MARK: - Topic

struct GuideTopicView: View {
    let topic: GuideTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(topic.summary)
                    .font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)

                if !topic.urgent.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("GET HELP NOW IF", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption.bold())
                        ForEach(topic.urgent, id: \.self) { line in
                            Text(line)
                                .font(.body.bold())
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .foregroundColor(.black)
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white)
                    .cornerRadius(12)
                }

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(topic.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .frame(width: 28, height: 28)
                                .background(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1.5))
                            Text(step)
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                // Shown on every topic, so it's seen even when arriving via search.
                Label("General information, not medical advice. Call emergency services first whenever you can.", systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundColor(.white.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 8)
            }
            .foregroundColor(.white)
            .padding()
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
