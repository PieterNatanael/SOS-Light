//
//  SurvivalGuideView.swift
//  SOS Light
//
//  Offline survival guide. Short, practical steps for the
//  situations SOS Light users are most likely to face, readable under
//  stress. Built into the app, so it works with no signal.
//
//  Content follows widely published public guidance (Red Cross / first-aid
//  basics, FEMA, national weather and search-and-rescue services; for the
//  City & Travel topics, government travel advice, police personal-safety
//  advice, published crowd-safety guidance, fire services' hotel advice and
//  governments' consular guidance; for Beach Flags, the lifesaving
//  organisations' flag standards). It is
//  general information, not a substitute for training, for a lawyer or for
//  calling emergency services — the guide says so up front.
//

import SwiftUI

// MARK: - Content

/// The sections of the guide, in the order the list shows them. A section
/// with no visible topics (First Aid, while it is held for review) is hidden.
enum GuideCategory: String, CaseIterable, Identifiable {
    case outdoors = "Outdoors"
    case city = "City & Travel"
    case disasters = "Disasters"
    case firstAid = "First Aid"
    case phone = "Phone & Signalling"

    var id: String { rawValue }
}

struct GuideTopic: Identifiable {
    let id: String
    let category: GuideCategory
    let icon: String
    let title: String
    /// Search only: words people may type that the topic's own text doesn't
    /// use ("robbed", "typhoon", "wifi"). Never shown.
    let keywords: [String]
    let summary: String
    let steps: [String]
    let urgent: [String] // "Get help now if…"
    /// The app's own tools offered as buttons on the topic page. Both by
    /// default; a topic lists fewer where one would not help.
    var actions: Set<GuideAction> = [.sendLocation, .call]

    /// True if the word appears anywhere in the topic's text or keywords.
    func matches(_ word: String) -> Bool {
        ([title, category.rawValue, summary] + keywords + steps + urgent)
            .contains { $0.localizedCaseInsensitiveContains(word) }
    }
}

enum GuideAction {
    case sendLocation
    case call
    case stay // the Where I'm Staying card
    case helpCards // sentences in the local language; hidden while unavailable
    case tripNumbers // embassy, insurer, bank and local contact, with tap to call
    case findNearby // a maps search for a hospital, pharmacy, police station or embassy
    case alarm // the loud siren, on at once
    case fakeCall // the phone rings after the wait saved in Safety Tools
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
            id: "lost", category: .outdoors, icon: "map", title: "Lost in the Wild",
            keywords: ["hiking", "hike", "trail", "trek", "forest", "woods", "jungle", "mountain", "wilderness", "camping", "missing"],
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
            id: "signal", category: .phone, icon: "light.max", title: "Signalling for Help",
            keywords: ["rescue", "distress", "helicopter", "plane", "flare", "torch", "flashlight", "smoke", "found"],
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
            id: "cold", category: .outdoors, icon: "thermometer.snowflake", title: "Cold & Hypothermia",
            keywords: ["freezing", "frozen", "snow", "ice", "winter", "blizzard", "chill", "frost"],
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
            id: "heat", category: .outdoors, icon: "sun.max", title: "Heat & Heat Stroke",
            keywords: ["hot", "sun", "sunstroke", "desert", "heatwave", "overheating", "summer", "dehydration"],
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
            id: "water", category: .outdoors, icon: "drop", title: "Water",
            keywords: ["thirst", "thirsty", "dehydration", "drinking", "river", "lake", "purify", "filter"],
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
            id: "shelter", category: .outdoors, icon: "house", title: "Shelter & Night",
            keywords: ["camp", "tent", "sleep", "sleeping", "overnight", "dark", "bivouac", "rain"],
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
            id: "lightning", category: .outdoors, icon: "cloud.bolt", title: "Thunderstorm & Lightning",
            keywords: ["storm", "bolt", "electric", "weather", "rain", "hail"],
            summary: "If you can hear thunder, you are close enough to be struck. Get inside a building or a car.",
            steps: [
                "Head for shelter as soon as you hear thunder: a solid building, or a hard-topped car with the windows closed.",
                "Tents, open shelters, bus stops and rock overhangs don't protect you.",
                "No shelter nearby: get off peaks, ridges and open ground, and move downhill.",
                "Keep away from lone tall trees, poles, metal fences and water. In a forest, stay among a group of smaller trees.",
                "Swimming or in a boat? Get to land and away from the shore straight away.",
                "In a group, spread out several metres apart, so one strike can't hurt everyone.",
                "Last resort, if your hair stands up or your skin tingles: crouch low on the balls of your feet, feet together, head down. Don't lie flat.",
                "Wait 30 minutes after the last thunder before going back into the open."
            ],
            urgent: ["Someone has been struck. They are safe to touch; call emergency services."]
        ),
        GuideTopic(
            id: "ripcurrent", category: .outdoors, icon: "lifepreserver", title: "Rip Current",
            keywords: ["sea", "ocean", "drowning", "drown", "tide", "riptide", "undertow", "surf", "swimmer"],
            summary: "Pulled away from the beach? Don't fight it. Float, then swim sideways out of the current.",
            steps: [
                "Don't swim straight back against it. Even strong swimmers tire and lose.",
                "Float first: lean back with your ears in the water, spread your arms and legs, and breathe slowly until the panic passes.",
                "Raise one arm and shout for help.",
                "If you can stand, wade instead of swimming.",
                "Swim parallel to the beach until the pull stops; rip currents are usually narrow. Then swim back in at an angle, with the breaking waves.",
                "Too tired to swim? Keep floating and signalling. A rip carries you away from the beach, not under the water, and it weakens beyond the breaking waves.",
                "Someone else is caught: don't go in after them. Tell a lifeguard or call emergency services, and throw them something that floats.",
                "Before you swim: choose a beach with lifeguards, stay between their flags, and ask locally where it is safe."
            ],
            urgent: ["Someone is struggling in the water or has gone under."]
        ),
        GuideTopic(
            id: "beach-flags", category: .outdoors, icon: "flag", title: "Beach Flags",
            keywords: ["swim", "swimming", "sea", "ocean", "seaside", "coast", "lifeguard", "warning", "red flag", "yellow flag", "green flag", "jellyfish", "waves", "surf", "inflatable", "lilo"],
            summary: "Check the flags before you go in. Red means stay out. Swim between the red-and-yellow flags.",
            steps: [
                "Look for the flags and the sign at the beach entrance before you swim. Colours vary a little between countries, so ask a lifeguard if you're not sure.",
                "Red and yellow (half and half): lifeguards are on duty. Swim between two of these flags, where they are watching.",
                "Red: danger. Stay out of the water. Two red flags: the water is closed to everyone.",
                "Yellow: take care. Waves or currents are moderate. Weak swimmers and children should stay out.",
                "Green, where it is used: calm conditions. Still stay within your depth and keep watching children.",
                "Purple: something harmful in the water, usually jellyfish or other stinging sea life. In some countries it warns of pollution.",
                "Black and white squares: an area for surfboards, kayaks and other craft. Don't swim there.",
                "Orange windsock: the wind is blowing out to sea. Don't use inflatables; they get carried out fast.",
                "Red and white squares (used in some countries): an emergency. Get out of the water at once.",
                "No flags and no lifeguard doesn't mean safe. It means nobody is watching. Ask locally, never swim alone, and stay out after drinking alcohol or after dark."
            ],
            urgent: ["Someone is in trouble in the water. Tell a lifeguard or call emergency services. Don't go in after them; throw something that floats."]
        ),
        GuideTopic(
            id: "animals", category: .outdoors, icon: "pawprint", title: "Animal Encounters",
            keywords: ["bear", "wolf", "boar", "elephant", "big cat", "crocodile", "bite", "attack", "wildlife", "rabid"],
            summary: "Don't run. Stay calm, give the animal space, and back away slowly.",
            steps: [
                "Don't run and don't scream. Running makes many animals chase.",
                "Back away slowly, keeping the animal in view. Leave it a clear way out.",
                "Never feed wild animals, monkeys or stray dogs, and never get between an animal and its young or its food.",
                "Dog: stand still and side-on with your arms in, and don't stare at it. Put a bag, jacket or bike between you. If you're knocked over, curl up and protect your face and neck with your arms.",
                "Monkeys: keep food and shiny things out of sight, don't show your teeth, and if one grabs something, let it go.",
                "Snake: stop, then step back slowly. Never try to kill it or pick it up; that is when most bites happen. Watch where you put your feet and hands, and use a light at night.",
                "Large wild animals: keep your distance, stay in a group, speak calmly and keep backing away. Follow local park advice; the right response differs by animal.",
                "Camping: keep food sealed and away from where you sleep."
            ],
            urgent: ["You are bitten or scratched by any animal, even slightly. Get medical care the same day; rabies and snake venom need fast treatment."]
        ),
        GuideTopic(
            id: "vehicle", category: .outdoors, icon: "car", title: "Stranded with a Vehicle",
            keywords: ["car", "breakdown", "broken down", "motorbike", "motorcycle", "flat tyre", "flat tire", "puncture", "out of fuel", "petrol", "gas", "stuck", "highway", "motorway"],
            summary: "In a remote place, stay with the vehicle. On a busy road, get everyone away from the traffic.",
            steps: [
                "On a busy road: pull over as far as you can and switch on the hazard lights. Get everyone out on the side away from traffic and wait well back from the road, behind a barrier if there is one.",
                "Can't get out safely? Stay belted in with the hazard lights on and call for help.",
                "In a remote place: stay with the vehicle. It is shelter, and far easier for searchers to spot than a person walking.",
                "Call or text for help and use Send My Location. Say which road you are on and which way you were heading.",
                "Show that you need help: bonnet (hood) up, hazard lights at night, bright cloth tied to a door or aerial.",
                "Cold or snow: run the engine for about 10 minutes each hour for heat. First clear snow from the exhaust pipe and open a window slightly, to keep exhaust fumes out.",
                "Heat or desert: sit in the shade beside the vehicle rather than inside it. Don't walk for help in the heat of the day.",
                "Leave only if you can see help close by, or you are sure nobody is coming and you know the way. Leave a note saying when you left and which way you went."
            ],
            urgent: ["Nobody knows where you are, and you are short of water, fuel or warmth."]
        ),
        GuideTopic(
            id: "lost-city", category: .city, icon: "signpost.right", title: "Lost in a City",
            keywords: ["tourist", "travel", "abroad", "foreign", "town", "street", "directions", "navigate", "holiday", "vacation", "language"],
            summary: "Stop wandering. Go somewhere lit and staffed, then work out the way back.",
            steps: [
                "Step into a lit, staffed place: a shop, café, hotel lobby or station. Work things out there, not on the street.",
                "Open Send My Location. GPS needs no mobile data, so it shows your coordinates even without a roaming plan, and you can send them to someone you trust.",
                "Ask staff rather than passers-by: hotel reception, shop or station staff, or police. Show them your Where I'm Staying card, or the name and address of your hotel.",
                "Saved your hotel's spot? Open Where I'm Staying and tap Point Me Back. An arrow shows the direction and distance with no internet. It points in a straight line, so follow streets that lead that way.",
                "No address? Look for the hotel's name on your key card, in a booking email or in a photo you took nearby. The name is often enough for a taxi driver.",
                "Take a taxi from an official rank, or ask staff to call one. Don't get into a car that approaches you offering a ride.",
                "Phone battery low? Send your location first. Then lower the brightness and lock the phone between checks.",
                "Next time, before you go out: save your hotel's name and address in Where I'm Staying, written the way locals write it, and tap Save This Spot while you are there."
            ],
            urgent: [
                "You feel unsafe, or someone is following you.",
                "You're unwell or have a child with you, and can't find anyone to help."
            ],
            actions: [.sendLocation, .call, .stay, .helpCards]
        ),
        GuideTopic(
            id: "separated", category: .city, icon: "person.fill.questionmark", title: "Separated from Your Group",
            keywords: ["kid", "son", "daughter", "toddler", "friend", "family", "parent", "tour", "missing person", "lost child"],
            summary: "Lost your group, or a child in a crowd? Go back to where you last saw each other.",
            steps: [
                "You are the one who is lost: stay where you last saw the others, or go to the meeting point you agreed. When both sides search, they keep missing each other.",
                "Call or message them, then use Send My Location so they can walk to you.",
                "No answer? Wait somewhere obvious close by, such as a main entrance, information desk or ticket office.",
                "A child is missing: tell the nearest staff or police straight away. Shops, stations and venues can alert all their staff and watch the exits.",
                "Describe the child clearly: age, height, and what they are wearing today from head to shoes. Show a recent photo if you have one.",
                "One adult stays where the child was last seen, because children often come back to that spot. Others check nearby, starting with water, roads and anything that would attract a child.",
                "Before the next outing: agree a meeting point, take a photo of each child that morning, and put your phone number in their pocket."
            ],
            urgent: ["A child is missing and a quick look around hasn't found them. Call the police now; you don't need to wait."],
            actions: [.sendLocation, .call, .helpCards]
        ),
        GuideTopic(
            id: "followed", category: .city, icon: "eye", title: "Followed or Feeling Unsafe",
            keywords: ["stalker", "stalking", "harassment", "harassed", "mugging", "mugged", "robbery", "robbed", "attack", "assault", "danger", "scared", "afraid", "stranger", "alone"],
            summary: "Trust the feeling. Get to people and light, and call for help early.",
            steps: [
                "You don't need to be sure. Act on the feeling now; being wrong costs you nothing.",
                "Check by crossing the street or changing direction. If the person does the same, treat it as real.",
                "Go where people are: an open shop, restaurant, hotel or station. Tell staff you're being followed and ask to wait inside.",
                "Don't lead them to your hotel, home or car. Avoid shortcuts through parks, alleys and empty streets.",
                "Call the local emergency number. Say where you are and what the person looks like, and stay on the line.",
                "Not ready to call the police? Phone someone you trust and say out loud where you are, or use Send My Location. Nobody picks up? Fake Call rings your phone so you can talk as if someone is waiting for you.",
                "If you're threatened, make noise: shout, and tap Sound Alarm for a loud siren. Noise brings attention.",
                "If someone demands your phone or wallet, hand it over. Things can be replaced."
            ],
            urgent: ["Someone threatens you, grabs you, or keeps following after you've changed direction."],
            actions: [.sendLocation, .call, .alarm, .fakeCall, .helpCards, .findNearby]
        ),
        GuideTopic(
            id: "stolen", category: .city, icon: "creditcard", title: "Lost Passport or Wallet",
            keywords: ["stolen", "pickpocket", "robbed", "robbery", "mugged", "thief", "bag", "purse", "money", "credit card", "debit", "documents", "visa", "insurance", "scam", "fraud"],
            summary: "Block the cards first, then report it, then replace the passport.",
            steps: [
                "Check once, calmly: pockets, bags, the hotel safe, the last place you paid. Then act; don't wait a day hoping it turns up.",
                "Block your bank cards first. Most banking apps can freeze a card in seconds. Otherwise call your bank's lost-card line: it is in Trip Numbers if you saved it, and on your bank's website.",
                "A phone was taken too? From another device, sign in at iCloud.com/find to mark it as lost, then change your email password.",
                "Report the loss or theft to the local police and ask for a written report. Embassies and insurers usually ask for it. Find Nearby looks up the nearest police station, and embassies, in your maps app.",
                "Passport gone: contact your country's embassy or consulate, in person or by phone. They can issue an emergency travel document to get you home.",
                "No money: ask your bank about emergency cash, or ask family to send a transfer. Tell your hotel; they deal with this often and can help you make calls.",
                "Tell your travel insurer soon. Many policies set a time limit for reporting.",
                "Next time: save your bank, embassy and insurer in Trip Numbers before you go. Keep a paper copy and a photo of your passport somewhere you can reach without your phone or wallet, and carry one card separately."
            ],
            urgent: ["You were robbed with force or threats, or you are hurt."],
            actions: [.call, .helpCards, .tripNumbers, .findNearby]
        ),
        GuideTopic(
            id: "nosignal", category: .city, icon: "wifi.slash", title: "No Signal or Data Abroad",
            keywords: ["internet", "offline", "reception", "coverage", "no service", "sim", "esim", "mobile", "cellular", "bars", "connection", "wifi"],
            summary: "You can still call for help and find your position without a data plan.",
            steps: [
                "Emergency calls need no plan and no credit. Your phone uses any network it can reach, not only your own provider's.",
                "The number changes by country. Call for Help in SOS Light shows the local one; 112 also works from mobile phones in most countries.",
                "GPS works without data. Send My Location still shows your coordinates to read out or write down.",
                "Text messages (SMS) can get through on a weak signal, even without mobile data.",
                "Find Wi-Fi: hotels, cafés, airports, stations and libraries often have it. Messaging apps and Wi-Fi calling work over it.",
                "If you must, switch on Data Roaming in Settings just long enough to send your location, then switch it off again.",
                "No network at all? Move to open or higher ground, or towards a road or town, and try again. Basements, thick walls and valleys block signal.",
                "iPhone 14 and later can text emergency services by satellite in some countries. Call the emergency number under open sky; the option appears if no network is found.",
                "Before the next trip: download an offline map of the area, and save your hotel's address in Where I'm Staying."
            ],
            urgent: ["Someone is hurt or in danger. Try the emergency number even if the phone shows no service."],
            actions: [.sendLocation, .call, .stay, .helpCards]
        ),
        GuideTopic(
            id: "crowd", category: .city, icon: "person.3.fill", title: "Caught in a Crowd",
            keywords: ["stampede", "crush", "concert", "festival", "stadium", "panic", "protest", "riot", "demonstration", "trampled"],
            summary: "Leave while you still can. If you can't, protect your chest and stay on your feet.",
            steps: [
                "Warning sign: people touch you on all sides, or you can't lift your arms freely. Leave now, before it gets tighter.",
                "When you arrive anywhere crowded, note the exits, including ones away from the main entrance.",
                "Stay on your feet. Hold your arms up in front of your chest, like a boxer, to keep room to breathe.",
                "Don't push against the flow. Move with it, and work diagonally towards the edge each time the pressure eases.",
                "Keep away from walls, fences, barriers and stairs, where people get pinned or fall.",
                "Dropped something? Leave it. Bending down is how people go under.",
                "If you fall, get up at once. If you can't, curl up on your side and shield your head with your arms.",
                "Someone falls next to you: pull them up straight away and shout for the people behind to stop.",
                "Lift small children up and carry them; don't let them walk."
            ],
            urgent: ["People have fallen or are being crushed. Call the local emergency number and alert staff or police."]
        ),
        GuideTopic(
            id: "taxi", category: .city, icon: "figure.wave", title: "Taxi & Ride Safety",
            keywords: ["cab", "uber", "grab", "bolt", "ride app", "rideshare", "ride-hailing", "driver", "tuk tuk", "rickshaw", "airport", "transfer", "fare", "overcharged", "kidnap"],
            summary: "Choose the car yourself, agree the price first, and get out if it feels wrong.",
            steps: [
                "Take taxis from an official rank or a ride app, or ask your hotel or restaurant to call one. Don't go with a driver who approaches you, least of all at an airport or at night.",
                "Before you get in, check it is the right car. Ride app: the number plate, car and driver must match the app. Ask \"Who are you here for?\" instead of saying your name. Street taxi: look for the taxi sign, licence and meter.",
                "Agree the fare before the car moves, or check that the meter is running. Ask your hotel roughly what the trip should cost.",
                "Sit in the back. Keep your phone and small bag with you, and have small notes ready to pay.",
                "Show the address in writing. Your Where I'm Staying card is made for this.",
                "Tell someone about the trip: share it from the ride app, or use Send My Location. A phone call the driver can hear, saying where you are and when you'll arrive, helps too; Fake Call rings your phone if nobody picks up.",
                "Follow the route on your own map. If the driver takes detours you didn't ask for, or strangers get in and you feel uneasy, ask to stop and get out.",
                "Something feels wrong? Ask firmly to stop somewhere busy and lit, such as a petrol station or a hotel. Pay and get out.",
                "The driver won't stop: call the emergency number and say out loud where you are and the car's number plate. Get out when the car stops where there are people.",
                "Argument over the fare: don't fight it out on an empty street. Get out with your bags, pay what you must, note the plate or licence number, and report it afterwards to your hotel, the app or the police.",
                "Motorbike taxi or tuk-tuk: agree the price first, and wear a helmet on a motorbike. Hold your bag in front of you, away from the road side."
            ],
            urgent: ["The driver refuses to stop or let you out, or you are threatened."],
            actions: [.sendLocation, .call, .stay, .fakeCall]
        ),
        GuideTopic(
            id: "scams", category: .city, icon: "banknote", title: "Tourist Scams",
            keywords: ["scammed", "scammer", "con", "trick", "fraud", "cheated", "ripped off", "overcharged", "fake police", "pickpocket", "tout", "bracelet", "petition", "atm", "exchange", "spiked", "deposit", "jet ski"],
            summary: "Most scams start with a stranger's offer or a sudden problem. Slow down, say no, and walk away.",
            steps: [
                "A stranger comes to you with an offer, a gift or a problem: that is how most scams begin. Say \"no, thank you\" and keep walking. You don't owe anyone an explanation.",
                "Told that your hotel, the sight or the station is closed, full or has moved? Check for yourself before you follow anyone.",
                "Agree the price before anything starts: a ride, a guide, a photo, a massage, a round of drinks. Ask for a menu with prices, and check the bill.",
                "Something is pushed into your hand or tied on your wrist, such as a bracelet or a flower: don't take it. If it is already on you, hand it back and walk on.",
                "A spill on your clothes, a dropped ring, a petition to sign, a sudden crowd: hold your bag and phone and step away. Someone else may be picking your pocket.",
                "\"Police\" who want to check your cash or cards in the street: ask to see ID and offer to go to the nearest police station. Don't hand over your wallet or passport.",
                "Paying: keep your card in sight, cover your PIN, and count your change before you leave. Use cash machines inside banks, and change money only at banks or official exchange offices.",
                "Renting a scooter, car or jet ski: photograph every side before you take it. Never leave your passport as the deposit; offer a copy or cash instead.",
                "Drinks: watch yours being poured and keep it with you. Be careful with drinks, food or cigarettes offered by people you've just met.",
                "Already caught? Get away first; don't argue it out. Then freeze the card in your banking app or call your bank, and ask the police for a written report if you will claim on insurance."
            ],
            urgent: ["You are threatened, or kept in a shop, bar or car until you pay. Pay to get out safely, then call the police."],
            actions: [.call, .tripNumbers, .findNearby]
        ),
        GuideTopic(
            id: "road-accident", category: .city, icon: "car.2.fill", title: "Road or Scooter Accident",
            keywords: ["crash", "collision", "car", "motorbike", "motorcycle", "moped", "bike", "bicycle", "rental", "hire car", "knocked down", "pedestrian", "insurance", "traffic", "driver", "helmet"],
            summary: "Stop, make the scene safe, call for help, then record everything.",
            steps: [
                "Stop. Leaving the scene of an accident is a crime in most countries. Switch on the hazard lights.",
                "Get everyone who can walk away from the traffic, behind a barrier if there is one. Put on a hi-vis vest and set out the warning triangle if the vehicle has them.",
                "Anyone hurt? Call the emergency number. Give the road, the direction you were heading and how many people are hurt. Send My Location shows your coordinates to read out.",
                "Don't move someone who is badly hurt unless they are in danger where they are. Stay with them; the operator will tell you what to do.",
                "Call the police if anyone is hurt, the road is blocked, or the other driver won't share details. In many countries you must call them for any accident, and insurers ask for the police report.",
                "If people at the scene turn angry and you feel in danger, go to a safe place nearby and call the police from there.",
                "Record it, if it is safe: photograph where the vehicles are, the damage, the number plates and the road before anything is moved. Swap names, phone numbers and insurance details, and take witnesses' numbers.",
                "Don't admit fault, and don't sign anything you can't read. Ask for an interpreter. In Europe you may be handed an accident statement form: sign it only if you understand and agree with it, and keep a copy.",
                "Rented vehicle: call the rental company straight away, using the number on the agreement or the key ring. Don't have it repaired yourself.",
                "Tell your travel insurer the same day, and see a doctor even if you feel fine. Keep every report, receipt and photo.",
                "Before you rent a scooter: check that your licence and travel insurance cover it, wear a helmet, and photograph the scooter first. Many policies don't pay out without the right licence and a helmet."
            ],
            urgent: ["Someone is hurt or trapped, or a vehicle is smoking or leaking fuel. Get people away from it and call emergency services."],
            actions: [.sendLocation, .call, .tripNumbers, .findNearby]
        ),
        GuideTopic(
            id: "hotel-fire", category: .city, icon: "building", title: "Hotel Fire",
            keywords: ["alarm", "smoke", "burning", "flames", "evacuate", "escape", "exit", "hostel", "apartment", "airbnb", "stairs", "elevator", "high-rise"],
            summary: "Know your way out before you sleep. If the alarm sounds, take your key and go.",
            steps: [
                "When you arrive, take one minute: find the two nearest exits and count the doors between your room and each one. In smoke or darkness you can then find them by touch.",
                "Keep your room key, phone and shoes beside the bed.",
                "The alarm sounds, or you smell smoke: treat it as real. Take your key and leave. Don't stop to pack.",
                "Feel the door with the back of your hand before you open it. Cool: open it slowly and go. Hot, or smoke in the corridor: stay in the room.",
                "Use the stairs, never the lift (elevator). Stay low under smoke and close doors behind you.",
                "Smoke on the stairs? Try the other exit. If both are blocked, go back to your room; this is why you took the key.",
                "Staying in the room: shut the door, switch off the fan and air conditioning, and pack wet towels or sheets along the bottom of the door and over the vents.",
                "Call the fire service yourself, not only reception. Give the hotel's name, your floor and your room number. Where I'm Staying shows the hotel's name and address if you saved them.",
                "Wait at the window and signal with a light or a light-coloured cloth. Open it for air only if there is no smoke outside. Don't jump from a high floor.",
                "Once you're out, stay out. Go to the meeting point and tell the firefighters about anyone who is missing."
            ],
            urgent: ["Smoke is coming into your room and you can't get out. Call the fire service and give your floor and room number."],
            actions: [.call, .stay]
        ),
        GuideTopic(
            id: "detained", category: .city, icon: "lock", title: "Arrested or Detained",
            keywords: ["arrest", "police", "custody", "jail", "prison", "cell", "detention", "lawyer", "attorney", "consul", "bribe", "immigration", "border", "customs", "deported", "legal"],
            summary: "Stay calm, don't resist, and ask for your embassy.",
            steps: [
                "Stay calm and polite. Don't resist, argue or run, and keep your hands where they can be seen.",
                "Ask why you are being held. If you don't understand what is said, ask for an interpreter.",
                "Ask the police to tell your country's embassy or consulate that you are being held. Under international agreement you may ask for this. If nothing happens, keep asking, politely.",
                "Ask for a lawyer. Your embassy can give you a list of local lawyers, some of whom speak your language.",
                "Don't sign anything you can't read or don't understand. Ask for it in a language you know.",
                "Don't offer money to make it go away; that can be a crime in itself. Told to pay a fine? Ask for it in writing, or to pay at the police station, and get a receipt.",
                "Ask to phone a family member or friend, and tell them where you are being held. Still have your phone? Send your location now.",
                "Say straight away if you are ill or hurt, or need medicine you take regularly.",
                "What an embassy can do: contact you, tell your family, give you a list of lawyers and check how you are treated. What it can't do: get you released, pay fines or legal costs, or act as your lawyer.",
                "A travel companion is detained: find out which station is holding them and why, then call their embassy and their family. Trip Numbers and Find Nearby can help you reach the embassy.",
                "Local law applies to you, not the law at home, and it differs in every country. This page is general information, not legal advice; a local lawyer can tell you where you stand."
            ],
            urgent: ["You are hurt or ill, or you are being mistreated. Say so clearly, ask for a doctor, and ask again for your embassy."],
            actions: [.sendLocation, .helpCards, .tripNumbers, .findNearby]
        ),
        GuideTopic(
            id: "bleeding", category: .firstAid, icon: "bandage", title: "Severe Bleeding",
            keywords: ["blood", "bleed", "cut", "wound", "stab", "gash", "haemorrhage", "hemorrhage"],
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
            id: "fracture", category: .firstAid, icon: "figure.walk", title: "Broken Bones & Sprains",
            keywords: ["fracture", "sprained", "twisted", "ankle", "wrist", "leg", "arm", "dislocated", "fall"],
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
            id: "burns", category: .firstAid, icon: "flame", title: "Burns",
            keywords: ["scald", "burnt", "burned", "sunburn", "hot water", "fire"],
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
            id: "cpr", category: .firstAid, icon: "heart", title: "Unresponsive Person & CPR",
            keywords: ["unconscious", "collapsed", "passed out", "fainted", "heart attack", "cardiac arrest", "resuscitation"],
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
            id: "shock", category: .firstAid, icon: "waveform.path.ecg", title: "Shock",
            keywords: ["pale", "faint", "collapse", "anaphylaxis", "allergy"],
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
            id: "trapped", category: .disasters, icon: "building.2", title: "Trapped After a Collapse",
            keywords: ["rubble", "buried", "building", "stuck", "cave-in", "explosion"],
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
            id: "earthquake", category: .disasters, icon: "waveform", title: "Earthquake",
            keywords: ["quake", "tremor", "shake", "seismic"],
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
            id: "tsunami", category: .disasters, icon: "drop.triangle", title: "Tsunami",
            keywords: ["tidal wave", "wave", "beach", "ocean", "evacuate"],
            summary: "A strong or long earthquake at the coast is your warning. Go high and inland now.",
            steps: [
                "Natural warnings: an earthquake that is hard to stand in or lasts 20 seconds or more, the sea suddenly pulling back or rising, or a loud roar from the ocean.",
                "Don't wait for a siren or an official alert, and don't go to look at the sea. Leave as soon as the shaking stops.",
                "Go on foot if you can; roads jam quickly. Follow tsunami evacuation signs where there are any.",
                "Aim for 30 metres above sea level or 3 km inland. If you can't get that far, go as high and as far as you can; every metre helps.",
                "Keep away from rivers and streams that lead to the sea. Waves travel up them.",
                "No time to get away: go to the third floor or higher of a strong concrete building. As a last resort, climb a sturdy tree or hold on to something that floats.",
                "Stay up there. A tsunami is a series of waves over hours, and the first is often not the biggest. Go back only when the authorities say it is safe."
            ],
            urgent: []
        ),
        GuideTopic(
            id: "flood", category: .disasters, icon: "cloud.heavyrain", title: "Flood",
            keywords: ["flooding", "flash flood", "rain", "monsoon", "storm surge", "overflow", "swept away"],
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
            id: "storm", category: .disasters, icon: "hurricane", title: "Severe Storm & Tornado",
            keywords: ["twister", "gale", "windstorm", "tropical storm", "monsoon", "hail", "squall"],
            summary: "Hurricane, typhoon, cyclone or tornado: get inside something solid, away from windows.",
            steps: [
                "Told to evacuate? Go early. Storm surge and flooding kill more people than the wind does.",
                "Staying put: shelter in a small inner room, away from windows and glass doors, on the lowest floor that won't flood.",
                "Charge your phone and power bank now, and fill bottles with drinking water before the power and taps fail.",
                "Water rising indoors: move up a floor, but not into a closed attic where you could be trapped.",
                "Hurricane, typhoon or cyclone: if it suddenly goes calm, you may be in the eye. Stay inside; the wind returns quickly from the opposite direction.",
                "Tornado: go to a basement or the lowest floor, into an inner room with no windows. Get under something sturdy and cover your head and neck.",
                "Tents, caravans, mobile homes and cars are not safe in a tornado. Get to a solid building if there is time.",
                "Caught outside with no building: lie flat in a ditch or the lowest spot you can find, away from trees and cars, and cover your head. Don't shelter under a bridge.",
                "Afterwards: keep away from fallen power lines, flood water and damaged buildings."
            ],
            urgent: ["You are trapped by rising water or under debris."]
        ),
        GuideTopic(
            id: "fire", category: .disasters, icon: "smoke", title: "Fire & Smoke",
            keywords: ["burning", "flames", "blaze", "house fire", "hotel fire", "alarm", "escape", "evacuate"],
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
            id: "wildfire", category: .disasters, icon: "flame.fill", title: "Wildfire",
            keywords: ["bushfire", "forest fire", "brush fire", "grass fire", "burning", "flames", "evacuate"],
            summary: "Leave early. Fire moves faster than you can run, especially uphill.",
            steps: [
                "Smell smoke or see fire in the distance? Leave now, before you are told to. Leaving late is the biggest danger.",
                "Follow official evacuation routes and instructions, and tell someone which way you are going.",
                "Move out of the fire's path, downhill if you can. Never try to outrun it uphill, and stay out of gullies and canyons, which funnel fire.",
                "Cover your skin with cotton or wool: long sleeves, long trousers and sturdy shoes. Synthetic fabric melts.",
                "Driving through smoke: windows up, vents closed, air on recirculate, headlights on, and drive slowly.",
                "Cut off on foot: get to ground with nothing to burn, such as rock, a road, a ploughed field, water or ground that has already burned. Lie face down and cover yourself until the fire front has passed.",
                "Cut off in a car: park away from trees and grass, close the windows and vents, get below window level and cover yourself with a coat or blanket, wool if you have it. Stay inside until the front has passed.",
                "In a building with no way out: stay inside, close all doors and windows but leave them unlocked, and keep away from outside walls."
            ],
            urgent: ["Fire or thick smoke is between you and your way out. Call emergency services and say exactly where you are."]
        ),
        GuideTopic(
            id: "battery", category: .phone, icon: "battery.25", title: "Phone Battery & Charging",
            keywords: ["dead", "died", "drained", "flat", "charger", "cable", "powerbank", "save power"],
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
            urgent: [],
            actions: [.sendLocation]
        )
    ]
}

// MARK: - List

struct SurvivalGuideView: View {
    @CurrentTheme private var theme
    @Binding var isPresented: Bool
    @ObservedObject private var checklist = TravelChecklistStore.shared
    @ObservedObject private var tripNumbers = TripNumbersStore.shared
    @State private var search = ""
    @State private var showCall = false

    private var searchWords: [String] {
        search.split(whereSeparator: { $0.isWhitespace }).map(String.init)
    }

    /// Every word typed must appear somewhere in the topic, in any order, so
    /// "phone stolen" and "lost child" work as well as single words.
    private var filtered: [GuideTopic] {
        let words = searchWords
        guard !words.isEmpty else { return SurvivalGuide.topics }
        return SurvivalGuide.topics.filter { topic in
            words.allSatisfy { topic.matches($0) }
        }
    }

    /// The Before You Travel checklist closes the City & Travel section, and
    /// search finds it by the same rule as a topic.
    private var showChecklist: Bool {
        searchWords.allSatisfy { TravelChecklist.matches($0) }
    }

    /// Help Cards sits just above it, found the same way. Left out while
    /// every language is still held for review.
    private var showHelpCards: Bool {
        HelpCards.isAvailable && searchWords.allSatisfy { HelpCards.matches($0) }
    }

    /// Safety Tools (alarm, fake call, quick check-in) leads the tools.
    private var showSafetyTools: Bool {
        searchWords.allSatisfy { SafetyTools.matches($0) }
    }

    /// Trip Numbers sits with them, found the same way.
    private var showTripNumbers: Bool {
        searchWords.allSatisfy { TripNumbers.matches($0) }
    }

    /// So does Find Nearby.
    private var showFindNearby: Bool {
        searchWords.allSatisfy { FindNearby.matches($0) }
    }

    private var tripNumbersSummary: String {
        let count = tripNumbers.numbers.count
        let saved = count == 0 ? String(localized: "None saved yet.") : String(localized: "\(count) saved.")
        return String(localized: "Your embassy, insurer, bank and a local contact, with tap to call. \(saved)")
    }

    /// Search results stay grouped; sections with no match are left out.
    private var sections: [(category: GuideCategory, topics: [GuideTopic])] {
        let found = filtered
        let withTools = showChecklist || showHelpCards || showTripNumbers || showFindNearby || showSafetyTools
        return GuideCategory.allCases.compactMap { category in
            let topics = found.filter { $0.category == category }
            let hasTools = category == .city && withTools
            return topics.isEmpty && !hasTools ? nil : (category, topics)
        }
    }

    var body: some View {
        NavigationView {
            List {
                Group {
                    Section {
                        Text(verbatim: "Works offline. Call emergency services first if you can; this guide is general information, not a substitute for training.")
                            .font(.footnote)
                            .foregroundColor(theme.textSecondary)
                        // The guide's safety text isn't translated until a
                        // native speaker has checked it; say so in the app's language.
                        if !(Bundle.main.preferredLocalizations.first ?? "en").hasPrefix("en") {
                            Text("The Survival Guide is in English for now, so every safety step stays exactly as checked.")
                                .font(.footnote)
                                .foregroundColor(theme.textSecondary)
                        }
                    }
                    // Always visible, including while searching, so anyone looking
                    // for first aid is pointed to a trained operator.
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Label { Text(verbatim: "Someone is hurt?") } icon: { Image(systemName: "cross.case.fill") }
                                .font(.headline)
                            Text(verbatim: "Call emergency services. The operator can coach you through first aid step by step, on speaker.")
                                .font(.subheadline)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(verbatim: "No signal? Keep the person still, warm and lying down, and signal for help.")
                                .font(.subheadline)
                                .foregroundColor(theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Button(action: { showCall = true }) {
                                Label("Call for Help", systemImage: "phone.fill")
                                    .font(.subheadline.bold())
                            }
                            .padding(.top, 2)
                        }
                        .padding(.vertical, 4)
                    }
                    if sections.isEmpty {
                        Section {
                            Text("No topic matches \"\(search)\". Try a single word, such as lost, fire or phone.")
                                .font(.subheadline)
                                .foregroundColor(theme.textSecondary)
                        }
                    }
                    ForEach(sections, id: \.category) { section in
                        Section(header: Text(section.category.rawValue)) {
                            ForEach(section.topics) { topic in
                                NavigationLink(destination: GuideTopicView(topic: topic)) {
                                    HStack(spacing: 14) {
                                        Image(systemName: topic.icon)
                                            .font(.system(size: 20, weight: .semibold))
                                            .frame(width: 30)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(topic.title).font(.headline)
                                            // In full: a cut-off summary can
                                            // lose the part that matters.
                                            Text(topic.summary)
                                                .font(.subheadline)
                                                .foregroundColor(theme.textSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                            if section.category == .city && showSafetyTools {
                                NavigationLink(destination: SafetyToolsView()) {
                                    HStack(spacing: 14) {
                                        Image(systemName: SafetyTools.icon)
                                            .font(.system(size: 20, weight: .semibold))
                                            .frame(width: 30)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(SafetyTools.title).font(.headline)
                                            Text(SafetyTools.summary)
                                                .font(.subheadline)
                                                .foregroundColor(theme.textSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                            if section.category == .city && showHelpCards {
                                NavigationLink(destination: HelpCardsView()) {
                                    HStack(spacing: 14) {
                                        Image(systemName: HelpCards.icon)
                                            .font(.system(size: 20, weight: .semibold))
                                            .frame(width: 30)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(HelpCards.title).font(.headline)
                                            Text("Sentences in the local language to show someone nearby. Works offline.")
                                                .font(.subheadline)
                                                .foregroundColor(theme.textSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                            if section.category == .city && showTripNumbers {
                                NavigationLink(destination: TripNumbersView()) {
                                    HStack(spacing: 14) {
                                        Image(systemName: TripNumbers.icon)
                                            .font(.system(size: 20, weight: .semibold))
                                            .frame(width: 30)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(TripNumbers.title).font(.headline)
                                            Text(tripNumbersSummary)
                                                .font(.subheadline)
                                                .foregroundColor(theme.textSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                            if section.category == .city && showFindNearby {
                                NavigationLink(destination: FindNearbyView()) {
                                    HStack(spacing: 14) {
                                        Image(systemName: FindNearby.icon)
                                            .font(.system(size: 20, weight: .semibold))
                                            .frame(width: 30)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(FindNearby.title).font(.headline)
                                            Text(FindNearby.summary)
                                                .font(.subheadline)
                                                .foregroundColor(theme.textSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                            if section.category == .city && showChecklist {
                                NavigationLink(destination: TravelChecklistView()) {
                                    HStack(spacing: 14) {
                                        Image(systemName: TravelChecklist.icon)
                                            .font(.system(size: 20, weight: .semibold))
                                            .frame(width: 30)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(TravelChecklist.title).font(.headline)
                                            Text("A checklist to finish at home. \(checklist.progressText) done.")
                                                .font(.subheadline)
                                                .foregroundColor(theme.textSecondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                }
                .themedRows(theme)
            }
            .themedList(theme)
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
    @CurrentTheme private var theme
    let topic: GuideTopic
    @State private var showSendLocation = false
    @State private var showCall = false
    @State private var showStay = false
    @State private var showHelpCards = false
    @State private var showTripNumbers = false
    @State private var showFindNearby = false

    private var offersHelpCards: Bool {
        topic.actions.contains(.helpCards) && HelpCards.isAvailable
    }

    private struct ToolButton: Identifiable {
        let id: String
        let title: String
        let icon: String
        let action: () -> Void
    }

    /// The travel tools this topic offers, two to a row so the titles stay
    /// readable on a small iPhone.
    private var toolRows: [[ToolButton]] {
        var tools: [ToolButton] = []
        // These two act at once: the siren starts, the call counts down.
        if topic.actions.contains(.alarm) {
            tools.append(ToolButton(id: "alarm", title: String(localized: "Sound Alarm"), icon: LoudAlarm.icon) { LoudAlarm.shared.start() })
        }
        if topic.actions.contains(.fakeCall) {
            tools.append(ToolButton(id: "fakeCall", title: FakeCallStore.title, icon: FakeCallStore.icon) { FakeCallStore.shared.schedule() })
        }
        if topic.actions.contains(.stay) {
            tools.append(ToolButton(id: "stay", title: String(localized: "Where I'm Staying"), icon: "bed.double.fill") { showStay = true })
        }
        if offersHelpCards {
            tools.append(ToolButton(id: "helpCards", title: HelpCards.title, icon: HelpCards.icon) { showHelpCards = true })
        }
        if topic.actions.contains(.tripNumbers) {
            tools.append(ToolButton(id: "tripNumbers", title: TripNumbers.title, icon: TripNumbers.icon) { showTripNumbers = true })
        }
        if topic.actions.contains(.findNearby) {
            tools.append(ToolButton(id: "findNearby", title: FindNearby.title, icon: FindNearby.icon) { showFindNearby = true })
        }
        return stride(from: 0, to: tools.count, by: 2).map { Array(tools[$0..<min($0 + 2, tools.count)]) }
    }

    // The same two tools as the SOS screen, so nobody has to leave the guide
    // to find them. Above the steps, where they show without scrolling.
    // Travel topics add the Where I'm Staying card, Help Cards, Trip Numbers
    // or Find Nearby underneath.
    private var actionRow: some View {
        VStack(spacing: 10) {
            if topic.actions.contains(.sendLocation) || topic.actions.contains(.call) {
                HStack(spacing: 10) {
                    if topic.actions.contains(.sendLocation) {
                        actionButton(String(localized: "Send My Location"), systemImage: "location.fill") { showSendLocation = true }
                    }
                    if topic.actions.contains(.call) {
                        actionButton(String(localized: "Call for Help"), systemImage: "phone.fill") { showCall = true }
                    }
                }
            }
            ForEach(Array(toolRows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 10) {
                    ForEach(row) { tool in
                        actionButton(tool.title, systemImage: tool.icon, action: tool.action)
                    }
                }
            }
        }
    }

    // Outlined in Classic, grey pill in the modern looks, like the app's
    // other secondary buttons.
    private func actionButton(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .foregroundColor(theme.isModern ? theme.accent : .white)
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .font(.system(size: 15, weight: .bold))
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(TactileChipStyle(theme: theme, radius: theme.isModern ? 16 : 12))
    }

    // Outlined in Classic; a filled disc with the accent colour in the
    // modern looks.
    private func stepNumber(_ number: Int) -> some View {
        Text("\(number)")
            .font(.system(size: badgeSize * 0.53, weight: .black, design: .rounded))
            .foregroundColor(theme.isModern ? theme.accent : theme.textPrimary)
            .frame(width: badgeSize, height: badgeSize)
            .background(
                Circle().fill(theme.isModern ? theme.elevated : Color.clear)
            )
            .overlay(
                Circle().stroke(theme.isModern ? Color.clear : Color.white.opacity(0.7), lineWidth: 1.5)
            )
    }

    // Read at arm's length, outdoors, under stress: the steps are set a
    // little larger than body text. Both sizes still follow the user's
    // text-size setting.
    @ScaledMetric(relativeTo: .body) private var stepSize: CGFloat = 19
    @ScaledMetric(relativeTo: .body) private var badgeSize: CGFloat = 30

    var body: some View {
        ZStack {
            theme.backgroundView

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text(topic.summary)
                        .font(.title2.bold())
                        .foregroundColor(theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    // Black on white in every look: the one part of the page
                    // that must not be missed.
                    if !topic.urgent.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Label { Text(verbatim: "GET HELP NOW IF") } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                                .font(.footnote.bold())
                            ForEach(topic.urgent, id: \.self) { line in
                                Text(line)
                                    .font(.system(size: stepSize, weight: .bold))
                                    .lineSpacing(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .foregroundColor(.black)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white)
                        .cornerRadius(12)
                    }

                    if !topic.actions.isEmpty {
                        actionRow
                    }

                    VStack(alignment: .leading, spacing: 20) {
                        ForEach(Array(topic.steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .firstTextBaseline, spacing: 14) {
                                stepNumber(index + 1)
                                Text(step)
                                    .font(.system(size: stepSize))
                                    .lineSpacing(4)
                                    .foregroundColor(theme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }

                    // Shown on every topic, so it's seen even when arriving via search.
                    Label { Text(verbatim: "General information, not medical or legal advice. In an emergency, call emergency services first.") } icon: { Image(systemName: "info.circle") }
                        .font(.footnote)
                        .foregroundColor(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 4)
                }
                .padding()
            }
        }
        // Presented from out here, not from the buttons, so no text colour
        // set on the page carries into the sheets and washes out their
        // Cancel, Save and delete buttons.
        .background(EmptyView().sheet(isPresented: $showSendLocation) { SendLocationView(isPresented: $showSendLocation) })
        .background(EmptyView().sheet(isPresented: $showCall) { EmergencyCallView(isPresented: $showCall) })
        .background(EmptyView().fullScreenCover(isPresented: $showStay) { StayCardView(isPresented: $showStay) })
        // Help Cards, Trip Numbers and Find Nearby are pages, not sheets:
        // pushed on the guide's own stack.
        .background(
            NavigationLink(destination: HelpCardsView(), isActive: $showHelpCards) { EmptyView() }
                .hidden()
        )
        .background(
            NavigationLink(destination: TripNumbersView(), isActive: $showTripNumbers) { EmptyView() }
                .hidden()
        )
        .background(
            NavigationLink(destination: FindNearbyView(), isActive: $showFindNearby) { EmptyView() }
                .hidden()
        )
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
