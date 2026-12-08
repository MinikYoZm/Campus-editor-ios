import Foundation

/// Типи відмов мережевого шару: транспорт, HTTP-статус, декодування.
enum NetworkError: Error, LocalizedError {
    case invalidURL
    case transport(URLError) // немає мережі, таймаут тощо
    case invalidResponse // відповідь не HTTP
    case badStatus(Int) // HTTP-статус не 2xx
    case decoding(Error) // JSON не відповідає моделі

    var errorDescription: String? {
        switch self {
        case .invalidURL, .invalidResponse:
            return "Некоректна відповідь сервера. Спробуйте пізніше."
        case .transport(let error):
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return "Немає підключення до інтернету."
            case .timedOut:
                return "Сервер не відповів вчасно."
            default:
                return "Не вдалося зв'язатися із сервером."
            }
        case .badStatus(let code):
            return "Сервер повернув помилку (код \(code))."
        case .decoding:
            return "Не вдалося обробити дані від сервера."
        }
    }
}
