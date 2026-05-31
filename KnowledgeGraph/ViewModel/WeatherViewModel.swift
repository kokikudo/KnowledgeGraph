import Foundation


@MainActor
@Observable
final class WeatherViewModel {

    var searchText = ""
    var locations: [Location] = []
    var selectedLocation: Location?
    var weather: Weather?
    var isSearching = false
    var isLoadingWeather = false
    var errorMessage: String?

    private let repository: WeatherRepositoryProtocol

    init(repository: WeatherRepositoryProtocol = WeatherRepository()) {
        self.repository = repository
    }

    func searchLocations() async {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else {
            locations = []
            return
        }

        isSearching = true
        errorMessage = nil

        do {
            locations = try await repository.searchLocations(query: query)
        } catch {
            errorMessage = error.localizedDescription
            locations = []
        }

        isSearching = false
    }

    func fetchWeather(for location: Location) async {
        selectedLocation = location
        weather = nil
        isLoadingWeather = true
        errorMessage = nil

        do {
            weather = try await repository.fetchWeather(
                latitude: location.latitude,
                longitude: location.longitude
            )
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoadingWeather = false
    }
}
