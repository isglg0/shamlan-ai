import Foundation

struct ChatMessage: Identifiable, Equatable {
    enum Role {
        case user
        case assistant
    }

    enum Kind: Equatable {
        case text
        case image(Data)
        case video(URL)
    }

    let id = UUID()
    let role: Role
    var text: String
    var kind: Kind = .text
}
