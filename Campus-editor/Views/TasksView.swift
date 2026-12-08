import SwiftUI

struct TasksView: View {
    @StateObject private var viewModel: TasksViewModel

    init(makeService: @escaping (DemoMode) -> TasksServicing, initialMode: DemoMode = .live) {
        _viewModel = StateObject(
            wrappedValue: TasksViewModel(initialMode: initialMode, makeService: makeService)
        )
    }

    var body: some View {
        content
            .navigationTitle("Завдання з сервера")
            .toolbar {
                ToolbarItem { sourceMenu }
            }
            .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            VStack(spacing: 12) {
                ProgressView()
                Text("Завантаження завдань…").foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityIdentifier("tasks-loading")

        case .empty:
            message(icon: "tray", title: "Завдань немає",
                    text: "Сервер не повернув жодного завдання.", retry: true)
                .accessibilityIdentifier("tasks-empty")

        case .failed(let text):
            message(icon: "exclamationmark.triangle", title: "Помилка", text: text, retry: true)
                .accessibilityIdentifier("tasks-error")

        case .loaded(let tasks):
            List {
                Section(footer: Text("Режим: \(viewModel.mode.title)")) {
                    ForEach(tasks) { task in
                        HStack {
                            Image(systemName: task.completed ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(task.completed ? .green : .secondary)
                            Text(task.title)
                        }
                    }
                }
                Section {
                    Text("Виконано \(viewModel.completedCount) із \(tasks.count)")
                        .foregroundColor(.secondary)
                }
            }
            .refreshable { await viewModel.load() }
            .accessibilityIdentifier("tasks-list")
        }
    }

    private func message(icon: String, title: String, text: String, retry: Bool) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon).font(.largeTitle).foregroundColor(.secondary)
            Text(title).font(.headline)
            Text(text).multilineTextAlignment(.center).foregroundColor(.secondary)
            if retry {
                Button("Повторити") { Task { await viewModel.load() } }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("tasks-retry")
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Перемикач джерела для демонстрації станів (завдання 7).
    private var sourceMenu: some View {
        Menu {
            ForEach(DemoMode.allCases) { mode in
                Button {
                    Task { await viewModel.select(mode) }
                } label: {
                    if mode == viewModel.mode {
                        Label(mode.title, systemImage: "checkmark")
                    } else {
                        Text(mode.title)
                    }
                }
            }
        } label: {
            Text("Джерело")
        }
        .accessibilityIdentifier("tasks-source-menu")
    }
}
