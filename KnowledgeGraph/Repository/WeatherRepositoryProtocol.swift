import Foundation

protocol WeatherRepositoryProtocol {
    func searchLocations(query: String) async throws -> [Location]
    func fetchWeather(latitude: Double, longitude: Double) async throws -> Weather
}
