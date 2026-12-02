//
//  CalmContent.swift
//  SOS Light
//
//  Built-in content for SOS Relax, so it works with no signal at all.
//  Everything here is family friendly — people often wait with children.
//

import Foundation
import UIKit

enum CalmContent {
    // Short, gentle jokes. Setup + punchline, revealed one at a time.
    static let jokes: [Joke] = [
        Joke(setup: "Why did the scarecrow win an award?", punchline: "Because he was outstanding in his field."),
        Joke(setup: "What do you call a bear with no teeth?", punchline: "A gummy bear."),
        Joke(setup: "Why don't eggs tell jokes?", punchline: "They'd crack each other up."),
        Joke(setup: "What do you call a fish with no eyes?", punchline: "A fsh."),
        Joke(setup: "Why did the bicycle fall over?", punchline: "It was two-tired."),
        Joke(setup: "What do you call a sleeping dinosaur?", punchline: "A dino-snore."),
        Joke(setup: "Why can't you trust stairs?", punchline: "They're always up to something."),
        Joke(setup: "What did the ocean say to the beach?", punchline: "Nothing. It just waved."),
        Joke(setup: "Why did the cookie go to the doctor?", punchline: "It was feeling crummy."),
        Joke(setup: "What do you call cheese that isn't yours?", punchline: "Nacho cheese."),
        Joke(setup: "Why did the math book look sad?", punchline: "It had too many problems."),
        Joke(setup: "How does a penguin build its house?", punchline: "Igloos it together."),
        Joke(setup: "What do you call a cow with no legs?", punchline: "Ground beef."),
        Joke(setup: "Why are ghosts bad at lying?", punchline: "You can see right through them."),
        Joke(setup: "What did one wall say to the other?", punchline: "I'll meet you at the corner."),
        Joke(setup: "Why did the tomato blush?", punchline: "It saw the salad dressing."),
        Joke(setup: "What's orange and sounds like a parrot?", punchline: "A carrot."),
        Joke(setup: "Why do bees have sticky hair?", punchline: "Because they use honeycombs."),
        Joke(setup: "What do you call a dog that does magic?", punchline: "A labracadabrador."),
        Joke(setup: "Why did the golfer bring two pairs of trousers?", punchline: "In case he got a hole in one."),
        Joke(setup: "What do clouds wear under their shorts?", punchline: "Thunderwear."),
        Joke(setup: "Why was the broom late?", punchline: "It over-swept."),
        Joke(setup: "What do you call a lazy kangaroo?", punchline: "A pouch potato."),
        Joke(setup: "How do trees get online?", punchline: "They log in."),
        Joke(setup: "Why did the banana go to the doctor?", punchline: "It wasn't peeling well."),
        Joke(setup: "What kind of tree fits in your hand?", punchline: "A palm tree."),
        Joke(setup: "Why do cows wear bells?", punchline: "Because their horns don't work."),
        Joke(setup: "What did the big flower say to the little flower?", punchline: "Hi, bud!"),
        Joke(setup: "Why did the student eat his homework?", punchline: "The teacher said it was a piece of cake."),
        Joke(setup: "What do you call a snowman with a six-pack?", punchline: "An abdominal snowman."),
        Joke(setup: "Why are frogs so happy?", punchline: "They eat whatever bugs them."),
        Joke(setup: "What has ears but cannot hear?", punchline: "A cornfield."),
        Joke(setup: "Why did the owl invite friends over?", punchline: "It didn't want to be owl by itself."),
        Joke(setup: "What do you call a train carrying bubblegum?", punchline: "A chew-chew train."),
        Joke(setup: "Why did the moon skip dinner?", punchline: "It was already full."),
        Joke(setup: "What do you get when you cross a snowman and a vampire?", punchline: "Frostbite."),
        Joke(setup: "Why don't skeletons fight each other?", punchline: "They don't have the guts."),
        Joke(setup: "What do you call a pile of kittens?", punchline: "A meowntain."),
        Joke(setup: "Why did the picture go to jail?", punchline: "It was framed."),
        Joke(setup: "What did the zero say to the eight?", punchline: "Nice belt."),
        Joke(setup: "Why do seagulls fly over the sea?", punchline: "If they flew over the bay, they'd be bagels."),
        Joke(setup: "What's a tornado's favourite game?", punchline: "Twister."),
        Joke(setup: "Why was the computer cold?", punchline: "It left its Windows open."),
        Joke(setup: "What do you call a deer with no eyes?", punchline: "No idea."),
        Joke(setup: "Why did the stadium get hot after the game?", punchline: "All the fans left."),
        Joke(setup: "What did the left eye say to the right eye?", punchline: "Between you and me, something smells."),
        Joke(setup: "Why did the coffee file a police report?", punchline: "It got mugged."),
        Joke(setup: "What do you call a factory that makes okay products?", punchline: "A satisfactory."),
        Joke(setup: "Why can't a nose be twelve inches long?", punchline: "Because then it would be a foot."),
        Joke(setup: "What did the grape do when it got stepped on?", punchline: "It let out a little wine."),
        Joke(setup: "Why are mountains so funny?", punchline: "They're hill-arious."),
        Joke(setup: "What did the torch say to the dark?", punchline: "Don't worry, I've got this covered. Sort of."),
        Joke(setup: "Why did the compass break up with the map?", punchline: "It felt like they were going in different directions."),
        Joke(setup: "What do you call a rescue dog that tells jokes?", punchline: "A Saint Bernard with good delivery.")
    ]

    // Riddles: something to think about for a minute or two.
    static let riddles: [Joke] = [
        Joke(setup: "What has to be broken before you can use it?", punchline: "An egg."),
        Joke(setup: "I'm tall when I'm young and short when I'm old. What am I?", punchline: "A candle."),
        Joke(setup: "What has many keys but can't open a single lock?", punchline: "A piano."),
        Joke(setup: "What can you catch but not throw?", punchline: "A cold."),
        Joke(setup: "What has a neck but no head?", punchline: "A bottle."),
        Joke(setup: "What gets wetter the more it dries?", punchline: "A towel."),
        Joke(setup: "What has hands but can't clap?", punchline: "A clock."),
        Joke(setup: "What goes up but never comes down?", punchline: "Your age."),
        Joke(setup: "What has one eye but can't see?", punchline: "A needle."),
        Joke(setup: "The more of them you take, the more you leave behind. What are they?", punchline: "Footsteps."),
        Joke(setup: "What can travel around the world while staying in a corner?", punchline: "A stamp."),
        Joke(setup: "What has a head and a tail but no body?", punchline: "A coin."),
        Joke(setup: "What is full of holes but still holds water?", punchline: "A sponge."),
        Joke(setup: "What belongs to you, but other people use it more than you do?", punchline: "Your name."),
        Joke(setup: "What runs but never walks, has a mouth but never talks?", punchline: "A river."),
        Joke(setup: "What has legs but doesn't walk?", punchline: "A table."),
        Joke(setup: "What can fill a room but takes up no space?", punchline: "Light."),
        Joke(setup: "If you drop me I'm sure to crack, but smile at me and I'll smile back. What am I?", punchline: "A mirror."),
        Joke(setup: "What has words but never speaks?", punchline: "A book."),
        Joke(setup: "What comes down but never goes up?", punchline: "Rain."),
        Joke(setup: "What has lots of teeth but can't bite?", punchline: "A comb."),
        Joke(setup: "What is so fragile that saying its name breaks it?", punchline: "Silence."),
        Joke(setup: "What can you hold in your right hand but never in your left?", punchline: "Your left hand."),
        Joke(setup: "What has four wheels and flies?", punchline: "A rubbish truck."),
        Joke(setup: "What month has 28 days?", punchline: "All of them."),
        Joke(setup: "What word is spelled wrong in every dictionary?", punchline: "\"Wrong\"."),
        Joke(setup: "What has a thumb and four fingers but isn't alive?", punchline: "A glove."),
        Joke(setup: "What gets bigger the more you take away from it?", punchline: "A hole."),
        Joke(setup: "I point north but I'm not a finger. What am I?", punchline: "A compass needle."),
        Joke(setup: "I shine in the dark and blink in threes when you need help. What am I?", punchline: "SOS Light.")
    ]

    // Practical, true guidance for waiting to be found. Never promises that
    // help is coming — the app can't know that.
    static let waitingSteps: [(icon: String, title: String, detail: String)] = [
        ("figure.stand", "Stay where you are",
         "If you've already called or texted for help, stay put. A person who isn't moving is much easier to find."),
        ("light.max", "Signal, then listen",
         "Every 10–15 minutes, run SOS for a minute or give three loud whistles or shouts. Then stay quiet and listen for a reply. Tap Remind on the SOS screen and SOS Light will tell you when."),
        ("ear", "Keep your ears free",
         "Don't play music. Rescuers often call out and listen for an answer."),
        ("battery.25", "Save battery",
         "Use Low Power SOS, turn brightness down, and lock your screen between signals."),
        ("thermometer.snowflake", "Stay warm and dry",
         "Get out of wind and rain, sit on something rather than bare ground, and cover your head."),
        ("eye", "Be easy to see",
         "Spread bright clothing in an open spot. At night, light is your best signal."),
        ("drop", "Sip water if you have it",
         "Small sips help you stay clear-headed.")
    ]

    // 5-4-3-2-1 grounding: a common technique for calming panic by focusing
    // on the senses.
    static let groundingSteps: [String] = [
        "Name 5 things you can see.",
        "Name 4 things you can touch.",
        "Name 3 things you can hear.",
        "Name 2 things you can smell.",
        "Name 1 slow breath you can take right now."
    ]
}

// MARK: - Emergency context

// When someone may be in a real emergency, SOS Relax drops the daily joke
// limit and never shows a subscribe prompt.
enum EmergencyContext {
    private static let lastSOSKey = "SOS.lastActivatedAt"
    private static let window: TimeInterval = 6 * 60 * 60

    static func markSOSUsed() {
        UserDefaults.standard.set(Date(), forKey: lastSOSKey)
    }

    static var isLikelyEmergency: Bool {
        if let last = UserDefaults.standard.object(forKey: lastSOSKey) as? Date,
           Date().timeIntervalSince(last) < window {
            return true
        }
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let charging = device.batteryState == .charging || device.batteryState == .full
        return device.batteryLevel >= 0 && device.batteryLevel < 0.2 && !charging
    }
}
