import Foundation

enum WeatherError: LocalizedError {
    case invalidURL
    case httpError(Int)
    case noResults

    var errorDescription: String? {
        switch self {
        case .invalidURL:        return "URLの生成に失敗しました"
        case .httpError(let c): return "通信エラー (HTTP \(c))"
        case .noResults:         return "該当する地域が見つかりませんでした"
        }
    }
}

final class WeatherRepository: WeatherRepositoryProtocol {

    private let session: URLSession
    private let decoder: JSONDecoder

    init(session: URLSession = .shared) {
        self.session = session
        self.decoder = JSONDecoder()
    }

    /// APIから地名を取得
    ///
    /// - graph-stack: weatherrepository-feature
    /// - graph-domain: Repository
    /// - graph-business: 文字列をキーにAPI通信。ヒットした地名の配列を返す
    /// - graph-connects: WeatherViewModel.searchLocations [calls, via:query] 地名データを返却
    func searchLocations(query: String) async throws -> Locations {
        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "name",     value: query),
            URLQueryItem(name: "count",    value: "10"),
            URLQueryItem(name: "language", value: "ja"),
            URLQueryItem(name: "format",   value: "json")
        ]
        guard let url = components.url else { throw WeatherError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validate(response)

        let geocoding = try decoder.decode(GeocodingResponse.self, from: data)
        
        let results = geocoding.results ?? []
        
        return Locations(locations: results)
    }

    func fetchWeather(latitude: Double, longitude: Double) async throws -> Weather {
        var components = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        components.queryItems = [
            URLQueryItem(name: "latitude",  value: String(latitude)),
            URLQueryItem(name: "longitude", value: String(longitude)),
            URLQueryItem(name: "current",   value: "temperature_2m,weather_code,wind_speed_10m,relative_humidity_2m"),
            URLQueryItem(name: "timezone",  value: "auto")
        ]
        guard let url = components.url else { throw WeatherError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validate(response)

        let weatherResponse = try decoder.decode(WeatherResponse.self, from: data)
        return weatherResponse.toWeather()
    }

    private func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard (200..<300).contains(http.statusCode) else {
            throw WeatherError.httpError(http.statusCode)
        }
    }
}
