import XCTest
@testable import Campus_editor

final class StubURLProtocol: URLProtocol {
    static var handler: ((URLRequest) -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let (status, data) = Self.handler?(request) ?? (500, Data())
        let response = HTTPURLResponse(url: request.url!, statusCode: status,
                                       httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class NetworkLayerTests: XCTestCase {
    private let endpoint = Endpoint(baseURL: URL(string: "https://example.com")!, path: "todos")

    private func makeClient() -> URLSessionHTTPClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return URLSessionHTTPClient(session: URLSession(configuration: config))
    }

    func testSuccessDecodesTasks() async throws {
        let json = #"[{"userId":1,"id":1,"title":"Лаба","completed":true}]"#
        StubURLProtocol.handler = { _ in (200, Data(json.utf8)) }
        let tasks = try await makeClient().get(endpoint, as: [RemoteTask].self)
        XCTAssertEqual(tasks, [RemoteTask(id: 1, userId: 1, title: "Лаба", completed: true)])
    }

    func testBadStatusIsReportedBeforeDecoding() async {
        StubURLProtocol.handler = { _ in (500, Data("[]".utf8)) }
        do {
            _ = try await makeClient().get(endpoint, as: [RemoteTask].self)
            XCTFail("Очікувалась помилка")
        } catch NetworkError.badStatus(let code) {
            XCTAssertEqual(code, 500)
        } catch {
            XCTFail("Неправильна помилка: \(error)")
        }
    }

    func testInvalidJSONIsDecodingError() async {
        StubURLProtocol.handler = { _ in (200, Data(#"{"oops":1}"#.utf8)) }
        do {
            _ = try await makeClient().get(endpoint, as: [RemoteTask].self)
            XCTFail("Очікувалась помилка")
        } catch NetworkError.decoding {
            // ok
        } catch {
            XCTFail("Неправильна помилка: \(error)")
        }
    }

    @MainActor
    func testViewModelEmptyState() async {
        let vm = TasksViewModel { _ in MockTasksService(scenario: .empty, delayNanoseconds: 0) }
        await vm.load()
        XCTAssertEqual(vm.state, .empty)
    }

    @MainActor
    func testViewModelErrorStateAndRetry() async {
        var shouldFail = true
        let vm = TasksViewModel { _ in
            shouldFail
                ? MockTasksService(scenario: .failure(.badStatus(500)), delayNanoseconds: 0)
                : MockTasksService(scenario: .success([RemoteTask(id: 1, userId: 1, title: "A", completed: false)]),
                                   delayNanoseconds: 0)
        }
        await vm.load()
        if case .failed = vm.state {} else { XCTFail("Очікувався стан помилки") }

        shouldFail = false
        await vm.load()   // «Повторити»
        if case .loaded(let tasks) = vm.state { XCTAssertEqual(tasks.count, 1) }
        else { XCTFail("Очікувався успішний стан") }
    }
}
