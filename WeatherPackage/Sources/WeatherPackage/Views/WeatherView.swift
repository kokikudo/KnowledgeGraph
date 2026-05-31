import SwiftUI

struct WeatherView: View {
    @Environment(WeatherViewModel.self) var viewModel: WeatherViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    searchBar
                    locationList
                    weatherDetail
                }
                .padding(.top)
            }
            .navigationTitle("天気")
            .alert("エラー", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") { viewModel.errorMessage = nil }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
    }

    // MARK: - Subviews

    private var searchBar: some View {
        @Bindable var viewModel = viewModel
        return HStack {
            TextField("地域名を入力", text: $viewModel.searchText)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.search)
                .onSubmit {
                    Task { await viewModel.searchLocations() }
                }

            Button {
                Task { await viewModel.searchLocations() }
            } label: {
                if viewModel.isSearching {
                    ProgressView()
                        .frame(width: 44, height: 36)
                } else {
                    Image(systemName: "magnifyingglass")
                        .frame(width: 44, height: 36)
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(viewModel.isSearching)
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private var locationList: some View {
        if let locations = viewModel.locations {
            VStack(alignment: .leading, spacing: 0) {
                Text("検索結果")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .padding(.bottom, 4)

                LazyVStack(spacing: 0) {
                    ForEach(locations.locations) { location in
                        Button {
                            Task { await viewModel.fetchWeather(for: location) }
                        } label: {
                            HStack {
                                LocationRowView(location: location)
                                Spacer()
                                if viewModel.isLoadingWeather && viewModel.selectedLocation?.id == location.id {
                                    ProgressView()
                                } else {
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.tertiary)
                                        .font(.caption)
                                }
                            }
                            .contentShape(Rectangle())
                            .padding(.horizontal)
                            .padding(.vertical, 2)
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading)
                    }
                }
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                )
                .padding(.horizontal)
            }
        } else if !viewModel.searchText.isEmpty && !viewModel.isSearching {
            Text("該当する地域が見つかりませんでした")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.top, 8)
        }
    }

    @ViewBuilder
    private var weatherDetail: some View {
        if let location = viewModel.selectedLocation, let weather = viewModel.weather {
            WeatherDetailView(location: location, weather: weather)
        }
    }
}
