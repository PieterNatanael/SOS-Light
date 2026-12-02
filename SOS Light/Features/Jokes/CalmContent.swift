//
//  CalmContent.swift
//  SOS Light
//
//  Built-in content for SOS Relax, so it works with no signal at all:
//  200+ jokes (including knock-knocks) and 90 riddles.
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
        Joke(setup: "What do you call a rescue dog that tells jokes?", punchline: "A Saint Bernard with good delivery."),
        Joke(setup: "What do you call a fake noodle?", punchline: "An impasta."),
        Joke(setup: "Why did the cow cross the road?", punchline: "To get to the udder side."),
        Joke(setup: "What do you call a sleeping bull?", punchline: "A bulldozer."),
        Joke(setup: "Why are elevator jokes so good?", punchline: "They work on so many levels."),
        Joke(setup: "What did one hat say to the other?", punchline: "You stay here, I'll go on ahead."),
        Joke(setup: "Why did the student bring a ladder to school?", punchline: "She wanted to go to high school."),
        Joke(setup: "What do you call a bear caught in the rain?", punchline: "A drizzly bear."),
        Joke(setup: "What do you call an alligator in a vest?", punchline: "An investigator."),
        Joke(setup: "Why don't oysters share their pearls?", punchline: "Because they're shellfish."),
        Joke(setup: "Why did the music teacher need a ladder?", punchline: "To reach the high notes."),
        Joke(setup: "Why did the gym close down?", punchline: "It just didn't work out."),
        Joke(setup: "What do you call a dinosaur with a huge vocabulary?", punchline: "A thesaurus."),
        Joke(setup: "Why don't scientists trust atoms?", punchline: "Because they make up everything."),
        Joke(setup: "What did the pirate say on his 80th birthday?", punchline: "Aye, matey!"),
        Joke(setup: "Why was six afraid of seven?", punchline: "Because seven ate nine."),
        Joke(setup: "What did the buffalo say when his son left for school?", punchline: "Bison."),
        Joke(setup: "Why do fish live in salt water?", punchline: "Because pepper makes them sneeze."),
        Joke(setup: "What do you call a pig that does karate?", punchline: "A pork chop."),
        Joke(setup: "What do lawyers wear to court?", punchline: "Lawsuits."),
        Joke(setup: "What do you call a boomerang that won't come back?", punchline: "A stick."),
        Joke(setup: "How does the moon cut its hair?", punchline: "Eclipse it."),
        Joke(setup: "What kind of music do mummies like?", punchline: "Wrap music."),
        Joke(setup: "What's a skeleton's least favourite room?", punchline: "The living room."),
        Joke(setup: "Why did the chicken join a band?", punchline: "Because it already had the drumsticks."),
        Joke(setup: "What do you call a duck that gets top marks?", punchline: "A wise quacker."),
        Joke(setup: "How do you organise a party in space?", punchline: "You planet."),
        Joke(setup: "Why did the boy throw the clock out of the window?", punchline: "He wanted to see time fly."),
        Joke(setup: "What do you call a belt made of watches?", punchline: "A waist of time."),
        Joke(setup: "Why are fish so clever?", punchline: "They live in schools."),
        Joke(setup: "What do you call a can opener that doesn't work?", punchline: "A can't opener."),
        Joke(setup: "What did the left sock say to the right sock?", punchline: "We make a great pair."),
        Joke(setup: "What do you get from a pampered cow?", punchline: "Spoiled milk."),
        Joke(setup: "Why did the baker go to therapy?", punchline: "He kneaded it."),
        Joke(setup: "What do you call a fish wearing a bow tie?", punchline: "Sofishticated."),
        Joke(setup: "What's brown and sticky?", punchline: "A stick."),
        Joke(setup: "Why did the orange stop rolling?", punchline: "It ran out of juice."),
        Joke(setup: "Why did the computer go to the doctor?", punchline: "It had a virus."),
        Joke(setup: "What do you call a snake that builds houses?", punchline: "A boa constructor."),
        Joke(setup: "What do you call a group of musical whales?", punchline: "An orca-stra."),
        Joke(setup: "Why did the robot go on holiday?", punchline: "To recharge its batteries."),
        Joke(setup: "What do you call a dog that can tell the time?", punchline: "A watchdog."),
        Joke(setup: "How do bees get to school?", punchline: "On the school buzz."),
        Joke(setup: "What do you call a bee that can't make up its mind?", punchline: "A maybe."),
        Joke(setup: "Why are teddy bears never hungry?", punchline: "They're always stuffed."),
        Joke(setup: "What do you call a sheep with no legs?", punchline: "A cloud."),
        Joke(setup: "Where do cows go on a Friday night?", punchline: "To the moo-vies."),
        Joke(setup: "What do you call a rabbit that tells jokes?", punchline: "A funny bunny."),
        Joke(setup: "Why did the tree go to the dentist?", punchline: "To get a root canal."),
        Joke(setup: "What do elves learn at school?", punchline: "The elf-abet."),
        Joke(setup: "What did one plate say to the other plate?", punchline: "Dinner is on me."),
        Joke(setup: "What do you call a pony with a sore throat?", punchline: "A little hoarse."),
        Joke(setup: "How does a scientist freshen her breath?", punchline: "With experi-mints."),
        Joke(setup: "Why did the cow go to space?", punchline: "To see the moooon."),
        Joke(setup: "What's a cat's favourite colour?", punchline: "Purr-ple."),
        Joke(setup: "What's an astronaut's favourite key on the keyboard?", punchline: "The space bar."),
        Joke(setup: "Why did the student bring scissors to the exam?", punchline: "To take a short cut."),
        Joke(setup: "What did the triangle say to the circle?", punchline: "You're pointless."),
        Joke(setup: "Why do plants hate maths?", punchline: "It gives them square roots."),
        Joke(setup: "How do you make an egg roll?", punchline: "You give it a little push."),
        Joke(setup: "Why did the sun go to school?", punchline: "To get even brighter."),
        Joke(setup: "What did one volcano say to the other?", punchline: "I lava you."),
        Joke(setup: "How do penguins drink?", punchline: "Out of beak-ers."),
        Joke(setup: "What kind of key opens a banana?", punchline: "A mon-key."),
        Joke(setup: "What do you call a dog that loves bubble baths?", punchline: "A shampoodle."),
        Joke(setup: "What's a frog's favourite drink?", punchline: "Croak-a-cola."),
        Joke(setup: "What did the hamburger name its daughter?", punchline: "Patty."),
        Joke(setup: "What do you call a sleeping pizza?", punchline: "A piz-zzz-a."),
        Joke(setup: "How do you make a lemon drop?", punchline: "Just let it fall."),
        Joke(setup: "What does a lemon say when it answers the phone?", punchline: "Yellow!"),
        Joke(setup: "Why did the melon jump into the lake?", punchline: "It wanted to be a watermelon."),
        Joke(setup: "What did baby corn say to mama corn?", punchline: "Where's popcorn?"),
        Joke(setup: "Why did the potato cross the road?", punchline: "It saw a fork up ahead."),
        Joke(setup: "What do you call a peanut in a spacesuit?", punchline: "An astro-nut."),
        Joke(setup: "Why did the ghost ride the lift?", punchline: "To lift its spirits."),
        Joke(setup: "What do you call a witch at the beach?", punchline: "A sand-witch."),
        Joke(setup: "Why don't mummies take holidays?", punchline: "They're afraid they'll relax and unwind."),
        Joke(setup: "What did the stamp say to the envelope?", punchline: "Stick with me and we'll go places."),
        Joke(setup: "Why was the clock sent out of class?", punchline: "It tocked too much."),
        Joke(setup: "What do sprinters eat before a race?", punchline: "Nothing. They fast."),
        Joke(setup: "What's the best thing about Switzerland?", punchline: "I'm not sure, but the flag is a big plus."),
        Joke(setup: "Where do fish keep their money?", punchline: "In the river bank."),
        Joke(setup: "What do you call a flower that runs on electricity?", punchline: "A power plant."),
        Joke(setup: "What did the tree say to autumn?", punchline: "Leaf me alone."),
        Joke(setup: "What do you call a camel with no humps?", punchline: "Humphrey."),
        Joke(setup: "What do you call a snowman in summer?", punchline: "A puddle."),
        Joke(setup: "How do snowmen get around?", punchline: "By icicle."),
        Joke(setup: "What do you call a deer with no eyes and no legs?", punchline: "Still no idea."),
        Joke(setup: "What do you call an elephant that doesn't matter?", punchline: "An irrelephant."),
        Joke(setup: "Why don't elephants use computers?", punchline: "They're scared of the mouse."),
        Joke(setup: "What time is it when an elephant sits on your fence?", punchline: "Time to get a new fence."),
        Joke(setup: "Why are giraffes slow to apologise?", punchline: "It takes them a long time to swallow their pride."),
        Joke(setup: "What do you call a fly without wings?", punchline: "A walk."),
        Joke(setup: "What did the firefly say when it left the party?", punchline: "Got to glow!"),
        Joke(setup: "Why did the firefly get good grades?", punchline: "It was very bright."),
        Joke(setup: "What did the thermometer say to the measuring cup?", punchline: "You may have graduated, but I've got more degrees."),
        Joke(setup: "What do you call a lamb covered in chocolate?", punchline: "A candy baa."),
        Joke(setup: "Why did the mushroom get invited to every party?", punchline: "Because he's a fungi."),
        Joke(setup: "What do you call a sad strawberry?", punchline: "A blueberry."),
        Joke(setup: "What do you call two birds in love?", punchline: "Tweethearts."),
        Joke(setup: "What do you call a parrot that flew away?", punchline: "A polygon."),
        Joke(setup: "What sound does a sneezing sheep make?", punchline: "A-baa-choo!"),
        Joke(setup: "Why did the student study on the aeroplane?", punchline: "She wanted a higher education."),
        Joke(setup: "How do mountains hear?", punchline: "With mountain-ears."),
        Joke(setup: "What do you call a man lying on your doorstep?", punchline: "Matt."),
        Joke(setup: "Why don't penguins fly?", punchline: "They're not tall enough to be pilots."),
        Joke(setup: "Why don't mountains get cold?", punchline: "They wear snow caps."),
        Joke(setup: "What did the tent say to the camper?", punchline: "You're in-tents."),
        Joke(setup: "How do you catch a squirrel?", punchline: "Climb a tree and act like a nut."),
        Joke(setup: "What did one star say to the other?", punchline: "Glad to meteor you."),
        Joke(setup: "Why do we tell actors to break a leg?", punchline: "Because every play has a cast."),
        Joke(setup: "What did the fisherman say to the magician?", punchline: "Pick a cod, any cod."),
        Joke(setup: "What do you call a fish that does operations?", punchline: "A sturgeon."),
        Joke(setup: "How do you fix a cracked pumpkin?", punchline: "With a pumpkin patch."),
        Joke(setup: "Why was the pony sent to its room?", punchline: "It wouldn't stop horsing around."),
        Joke(setup: "Why do hummingbirds hum?", punchline: "Because they forgot the words."),
        Joke(setup: "What do you give a poorly lemon?", punchline: "Lemon aid."),
        Joke(setup: "Why did the cucumber need a lawyer?", punchline: "It was in a pickle."),
        Joke(setup: "How do you make a milkshake?", punchline: "Give a cow a pogo stick."),
        Joke(setup: "What do you call a bear with no ears?", punchline: "A B."),
        Joke(setup: "What do you call a cow that plays an instrument?", punchline: "A moo-sician."),
        Joke(setup: "How do you count cows?", punchline: "With a cow-culator."),
        Joke(setup: "What do you call a bee having a bad hair day?", punchline: "A frisbee."),
        Joke(setup: "What's a bee's favourite haircut?", punchline: "A buzz cut."),
        Joke(setup: "What do you call a group of rabbits hopping backwards?", punchline: "A receding hare line."),
        Joke(setup: "What did the cat say when it lost all its money?", punchline: "I'm paw."),
        Joke(setup: "Why did the cat sit on the computer?", punchline: "To keep an eye on the mouse."),
        Joke(setup: "What do you call a dog with a fever?", punchline: "A hot dog."),
        Joke(setup: "What's a dog's favourite instrument?", punchline: "The trom-bone."),
        Joke(setup: "Why do dogs run in circles?", punchline: "It's hard to run in squares."),
        Joke(setup: "What do you call a snail on a ship?", punchline: "A snailor."),
        Joke(setup: "What did the spider do on the computer?", punchline: "Made a website."),
        Joke(setup: "Why did the monkey like the banana?", punchline: "Because it had appeal."),
        Joke(setup: "What's black and white and read all over?", punchline: "A newspaper."),
        Joke(setup: "Why did the teacher wear sunglasses?", punchline: "Her students were so bright."),
        Joke(setup: "Why did the bicycle get invited to the party?", punchline: "Because it was wheely fun."),
        Joke(setup: "What did the map say to the lost hiker?", punchline: "Don't worry, I've got you covered."),
        Joke(setup: "What do you call a grumpy cow?", punchline: "Moody."),
        Joke(setup: "How do you talk to a giant?", punchline: "Use big words."),
        Joke(setup: "Knock, knock. Who's there? Lettuce. Lettuce who?", punchline: "Lettuce in, it's cold out here!"),
        Joke(setup: "Knock, knock. Who's there? Boo. Boo who?", punchline: "Don't cry, it's only a joke!"),
        Joke(setup: "Knock, knock. Who's there? Cow says. Cow says who?", punchline: "No, silly, a cow says moo!"),
        Joke(setup: "Knock, knock. Who's there? Interrupting cow. Interrupting c—", punchline: "MOO!"),
        Joke(setup: "Knock, knock. Who's there? Banana. Banana who? Knock, knock. Who's there? Orange. Orange who?", punchline: "Orange you glad I didn't say banana?"),
        Joke(setup: "Knock, knock. Who's there? Atch. Atch who?", punchline: "Bless you!"),
        Joke(setup: "Knock, knock. Who's there? Olive. Olive who?", punchline: "Olive you!"),
        Joke(setup: "Knock, knock. Who's there? Tank. Tank who?", punchline: "You're welcome!"),
        Joke(setup: "Knock, knock. Who's there? Owls say. Owls say who?", punchline: "Yes, they do!"),
        Joke(setup: "Knock, knock. Who's there? Water. Water who?", punchline: "Water you doing? Open the door!"),
        Joke(setup: "Knock, knock. Who's there? Harry. Harry who?", punchline: "Harry up, it's chilly out here!"),
        Joke(setup: "Knock, knock. Who's there? Justin. Justin who?", punchline: "Justin time for dinner!"),
        Joke(setup: "Knock, knock. Who's there? Luke. Luke who?", punchline: "Luke through the window and see!"),
        Joke(setup: "Knock, knock. Who's there? Wooden shoe. Wooden shoe who?", punchline: "Wooden shoe like to hear another joke?")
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
        Joke(setup: "I shine in the dark and blink in threes when you need help. What am I?", punchline: "SOS Light."),
        Joke(setup: "What can you break even if you never pick it up or touch it?", punchline: "A promise."),
        Joke(setup: "What goes up and down but never moves?", punchline: "A staircase."),
        Joke(setup: "What has one head, one foot and four legs?", punchline: "A bed."),
        Joke(setup: "What can you keep after giving it to someone?", punchline: "Your word."),
        Joke(setup: "I have cities but no houses, forests but no trees, and water but no fish. What am I?", punchline: "A map."),
        Joke(setup: "What has many eyes but can't see?", punchline: "A potato."),
        Joke(setup: "What runs all around a garden without moving?", punchline: "A fence."),
        Joke(setup: "What kind of band never plays music?", punchline: "A rubber band."),
        Joke(setup: "What has its bottom at the top?", punchline: "Your legs."),
        Joke(setup: "What building has the most stories?", punchline: "A library."),
        Joke(setup: "What speaks without a mouth and hears without ears?", punchline: "An echo."),
        Joke(setup: "What is always in front of you but can't be seen?", punchline: "The future."),
        Joke(setup: "What starts with T, ends with T and has T in it?", punchline: "A teapot."),
        Joke(setup: "What invention lets you look right through a wall?", punchline: "A window."),
        Joke(setup: "What has 13 hearts but no other organs?", punchline: "A deck of cards."),
        Joke(setup: "What is black when you buy it, red when you use it and grey when you throw it away?", punchline: "Charcoal."),
        Joke(setup: "What goes through towns and fields but never moves?", punchline: "A road."),
        Joke(setup: "Forward I am heavy, but backward I am not. What am I?", punchline: "A ton."),
        Joke(setup: "What is so light that a feather weighs more, yet the strongest person can't hold it for long?", punchline: "Your breath."),
        Joke(setup: "What has roots nobody sees, is taller than trees, and up it goes yet never grows?", punchline: "A mountain."),
        Joke(setup: "What kind of room has no doors or windows?", punchline: "A mushroom."),
        Joke(setup: "If you have me, you want to share me. If you share me, you no longer have me. What am I?", punchline: "A secret."),
        Joke(setup: "What comes once in a minute, twice in a moment, but never in a thousand years?", punchline: "The letter M."),
        Joke(setup: "What starts with E, ends with E, but usually holds just one letter?", punchline: "An envelope."),
        Joke(setup: "What has many needles but never sews?", punchline: "A pine tree."),
        Joke(setup: "What goes up when the rain comes down?", punchline: "An umbrella."),
        Joke(setup: "Where does today come before yesterday?", punchline: "In the dictionary."),
        Joke(setup: "What has keys and a space but no room, and you can enter but can't go inside?", punchline: "A keyboard."),
        Joke(setup: "I shave every day, but my beard stays the same. Who am I?", punchline: "A barber."),
        Joke(setup: "What tastes better than it smells?", punchline: "Your tongue."),
        Joke(setup: "What is easy to get into but hard to get out of?", punchline: "Trouble."),
        Joke(setup: "What two things can you never eat for breakfast?", punchline: "Lunch and dinner."),
        Joke(setup: "The more of it there is, the less you see. What is it?", punchline: "Darkness."),
        Joke(setup: "What do you throw out when you want to use it, and take in when you don't?", punchline: "An anchor."),
        Joke(setup: "Which weighs more, a kilogram of feathers or a kilogram of stones?", punchline: "Neither. They both weigh a kilogram."),
        Joke(setup: "A rooster lays an egg on the very top of a barn roof. Which way does it roll?", punchline: "Neither way. Roosters don't lay eggs."),
        Joke(setup: "How many months have 31 days?", punchline: "Seven."),
        Joke(setup: "What word becomes shorter when you add two letters to it?", punchline: "Short."),
        Joke(setup: "What is always coming but never arrives?", punchline: "Tomorrow."),
        Joke(setup: "What runs but has no legs?", punchline: "A tap."),
        Joke(setup: "What kind of coat is best put on wet?", punchline: "A coat of paint."),
        Joke(setup: "What has a heart that doesn't beat?", punchline: "An artichoke."),
        Joke(setup: "Feed me and I live, give me a drink and I die. What am I?", punchline: "Fire."),
        Joke(setup: "What flies without wings and cries without eyes?", punchline: "A cloud."),
        Joke(setup: "Which letter of the alphabet holds the most water?", punchline: "C."),
        Joke(setup: "What starts with P, ends with E and has thousands of letters?", punchline: "A post office."),
        Joke(setup: "What has many rings but no fingers?", punchline: "A tree."),
        Joke(setup: "How can someone go eight days without sleep?", punchline: "They sleep at night."),
        Joke(setup: "What can you find in the middle of March and April, but not at the start or end of either?", punchline: "The letter R."),
        Joke(setup: "What has a tongue but can't talk?", punchline: "A shoe."),
        Joke(setup: "What is the end of everything?", punchline: "The letter G."),
        Joke(setup: "Turn me on my side and I am everything. Cut me in half and I am nothing. What am I?", punchline: "The number 8."),
        Joke(setup: "A girl has as many brothers as sisters, but each brother has only half as many brothers as sisters. How many children are in the family?", punchline: "Seven: four girls and three boys."),
        Joke(setup: "If two's company and three's a crowd, what are four and five?", punchline: "Nine."),
        Joke(setup: "Mary's father has five daughters: Nana, Nene, Nini and Nono. What is the fifth daughter's name?", punchline: "Mary."),
        Joke(setup: "What has only three letters but starts with \"gas\"?", punchline: "A car."),
        Joke(setup: "What is at the end of a rainbow?", punchline: "The letter W."),
        Joke(setup: "How far can a fox run into the woods?", punchline: "Halfway. After that, it's running out of the woods."),
        Joke(setup: "What gets sharper the more you use it?", punchline: "Your mind."),
        Joke(setup: "What has to be answered but never asks a question?", punchline: "A telephone."),
        Joke(setup: "I'm found in socks, scarves and mittens, and often in the paws of playful kittens. What am I?", punchline: "Yarn.")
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

// MARK: - No repeats

// Picks the next joke or riddle the person hasn't seen yet. What they've
// seen is remembered across launches (by the setup text, so adding new
// content in an update never breaks it). Only after every single one has
// been shown does it start over, and never with the one just shown.
enum NoRepeatDeck {
    static func next(from items: [Joke], key: String, after last: Joke?) -> Joke {
        let defaults = UserDefaults.standard
        var seen = Set(defaults.stringArray(forKey: key) ?? [])
        var unseen = items.filter { !seen.contains($0.setup) }
        if unseen.isEmpty {
            seen = []
            unseen = items.filter { $0 != last }
        }
        let pick = unseen.randomElement() ?? items[0]
        seen.insert(pick.setup)
        defaults.set(Array(seen), forKey: key)
        return pick
    }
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
