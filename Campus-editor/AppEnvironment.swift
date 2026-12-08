import Foundation

/// Composition root: тут обираються конкретні реалізації залежностей.
enum AppEnvironment {
    /// Початковий режим можна задати аргументом запуску: `-tasksMode empty`
    /// (live, empty, serverError, offline, badData).
    static var initialMode: DemoMode {
        UserDefaults.standard.string(forKey: "tasksMode").flatMap(DemoMode.init(rawValue:)) ?? .live
    }

    static func makeTasksService(for mode: DemoMode) -> TasksServicing {
        switch mode {
        case .live:
            return JSONPlaceholderTasksService(client: URLSessionHTTPClient())
        case .empty:
            return MockTasksService(scenario: .empty)
        case .serverError:
            return MockTasksService(scenario: .failure(.badStatus(500)))
        case .offline:
            return MockTasksService(scenario: .failure(.transport(URLError(.notConnectedToInternet))))
        case .badData:
            let reason = DecodingError.dataCorrupted(
                .init(codingPath: [], debugDescription: "Demo: invalid JSON")
            )
            return MockTasksService(scenario: .failure(.decoding(reason)))
        }
    }
}
