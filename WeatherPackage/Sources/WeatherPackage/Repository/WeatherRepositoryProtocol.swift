import Foundation

protocol WeatherRepositoryProtocol: Sendable {
    func searchLocations(query: String) async throws -> Locations
    func fetchWeather(latitude: Double, longitude: Double) async throws -> Weather
}
