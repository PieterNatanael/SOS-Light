import Foundation

// Setup + punchline. Used for both jokes and riddles (riddle + answer).
struct Joke: Codable, Equatable {
    let setup: String
    let punchline: String
}
