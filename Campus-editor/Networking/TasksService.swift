import Foundation

/// Протокол, через який решта застосунку отримує завдання з сервера.
protocol TasksServicing {
    func fetchTasks() async throws -> [RemoteTask]
}

/// Реальний сервіс: JSONPlaceholder, GET /todos?userId=1&_limit=10
struct JSONPlaceholderTasksService: TasksServicing {
    let client: HTTPClient
    var baseURL = URL(string: "https://jsonplaceholder.typicode.com")!

    func fetchTasks() async throws -> [RemoteTask] {
        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "todos",
            query: [
                URLQueryItem(name: "userId", value: "2"),
                URLQueryItem(name: "_limit", value: "10")
            ]
        )
        return try await client.get(endpoint, as: [RemoteTask].self)
    }
}

/// Заглушка для керованого відтворення порожньої відповіді та помилок.
struct MockTasksService: TasksServicing {
    enum Scenario {
        case success([RemoteTask])
        case empty
        case failure(NetworkError)
    }

    let scenario: Scenario
    var delayNanoseconds: UInt64 = 800_000_000   // щоб було видно індикатор завантаження

    func fetchTasks() async throws -> [RemoteTask] {
        if delayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: delayNanoseconds)
        }
        switch scenario {
        case .success(let tasks): return tasks
        case .empty: return []
        case .failure(let error): throw error
        }
    }
}
