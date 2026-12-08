import Foundation

/// Завдання («квест»), отримане із сервера.
struct RemoteTask: Decodable, Identifiable, Equatable {
    let id: Int
    let userId: Int
    let title: String
    let completed: Bool
}
