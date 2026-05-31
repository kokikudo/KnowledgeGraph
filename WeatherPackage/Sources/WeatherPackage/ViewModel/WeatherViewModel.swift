import Foundation


actor Locations {
    var locations: [Location] = []
    
    init(locations: [Location]) {
        self.locations = locations
    }
}

@MainActor
@Observable
final class WeatherViewModel {

    var searchText = ""
    var locations: Locations? = nil
    var selectedLocation: Location?
    var weather: Weather?
    var isSearching = false
    var isLoadingWeather = false
    var errorMessage: String?

    private let repository: WeatherRepositoryProtocol

    init(repository: WeatherRepositoryProtocol = WeatherRepository()) {
        self.repository = repository
    }

    /// searchTextをもとに地名候補を検索し、locationsを更新する
    ///
    /// - graph-stack: weather-feature
    /// - graph-domain: ViewModel
    /// - graph-business: searchTextをクエリとしてリポジトリに検索を委譲し、結果をlocationsに格納する
    /// - graph-connects: WeatherRepository.searchLocations [calls, via:query] 地名検索をリポジトリに委譲
    func searchLocations() async {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else {
            locations = nil
            return
        }

        isSearching = true
        errorMessage = nil

        do {
            locations = try await repository.searchLocations(query: query)
        } catch {
            errorMessage = error.localizedDescription
            locations = nil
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
