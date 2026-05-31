import SwiftUI

struct WeatherDetailView: View {
    let location: Location
    let weather: Weather

    var body: some View {
        VStack(spacing: 16) {
            Text(location.displayName)
                .font(.headline)
                .multilineTextAlignment(.center)

            Image(systemName: weather.symbolName)
                .font(.system(size: 64))
                .symbolRenderingMode(.multicolor)

            Text(weather.description)
                .font(.title3)
                .foregroundStyle(.secondary)

            Text(String(format: "%.1f°C", weather.temperature))
                .font(.system(size: 56, weight: .thin))

            HStack(spacing: 32) {
                Label(String(format: "%.1f km/h", weather.windSpeed), systemImage: "wind")
                Label(String(format: "%.0f%%", weather.humidity), systemImage: "humidity")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
    }
}
