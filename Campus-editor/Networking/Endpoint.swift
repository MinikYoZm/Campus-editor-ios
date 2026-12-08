import Foundation

/// Опис одного GET-запиту: базова адреса, шлях і параметри.
struct Endpoint {
    let baseURL: URL
    let path: String
    var query: [URLQueryItem] = []

    var urlRequest: URLRequest? {
        var components = URLComponents(
            url: baseURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = query.isEmpty ? nil : query
        guard let url = components?.url else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}
