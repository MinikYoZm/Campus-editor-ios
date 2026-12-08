import Foundation

enum LoadState<Value: Equatable>: Equatable {
    case idle
    case loading
    case empty
    case loaded(Value)
    case failed(String)
}

/// Джерело даних для демонстрації. `live` — реальний запит, решта — заглушки.
enum DemoMode: String, CaseIterable, Identifiable {
    case live, empty, serverError, offline, badData

    var id: String { rawValue }

    var title: String {
        switch self {
        case .live: return "Реальний сервер"
        case .empty: return "Порожня відповідь"
        case .serverError: return "Помилка сервера (500)"
        case .offline: return "Немає інтернету"
        case .badData: return "Некоректні дані"
        }
    }
}

@MainActor
final class TasksViewModel: ObservableObject {
    @Published private(set) var state: LoadState<[RemoteTask]> = .idle
    @Published private(set) var mode: DemoMode

    private let makeService: (DemoMode) -> TasksServicing
    private var loadGeneration = 0

    /// Залежність передається ззовні (фабрика сервісів за режимом).
    init(initialMode: DemoMode = .live, makeService: @escaping (DemoMode) -> TasksServicing) {
        self.mode = initialMode
        self.makeService = makeService
    }

    var completedCount: Int {
        if case .loaded(let tasks) = state { return tasks.filter(\.completed).count }
        return 0
    }

    func select(_ newMode: DemoMode) async {
        mode = newMode
        await load()
    }

    func load() async {
        loadGeneration += 1
        let generation = loadGeneration
        state = .loading

        do {
            let tasks = try await makeService(mode).fetchTasks()
            guard generation == loadGeneration else { return }   // застарілий запит
            state = tasks.isEmpty ? .empty : .loaded(tasks)
        } catch {
            guard generation == loadGeneration, !Task.isCancelled else { return }
            state = .failed((error as? LocalizedError)?.errorDescription
                            ?? "Сталася невідома помилка.")
        }
    }
}
