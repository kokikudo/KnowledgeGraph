import Foundation

struct Weather {
    let temperature: Double
    let weatherCode: Int
    let windSpeed: Double
    let humidity: Double

    var description: String {
        switch weatherCode {
        case 0:           return "快晴"
        case 1...3:       return "晴れ時々曇り"
        case 45, 48:      return "霧"
        case 51...55:     return "霧雨"
        case 61...65:     return "雨"
        case 71...75:     return "雪"
        case 80...82:     return "強雨"
        case 95...99:     return "雷雨"
        default:          return "不明"
        }
    }

    var symbolName: String {
        switch weatherCode {
        case 0:           return "sun.max.fill"
        case 1...3:       return "cloud.sun.fill"
        case 45, 48:      return "cloud.fog.fill"
        case 51...55:     return "cloud.drizzle.fill"
        case 61...65:     return "cloud.rain.fill"
        case 71...75:     return "cloud.snow.fill"
        case 80...82:     return "cloud.heavyrain.fill"
        case 95...99:     return "cloud.bolt.rain.fill"
        default:          return "questionmark.circle"
        }
    }
}

// MARK: - API Response DTOs

struct WeatherResponse: Decodable {
    let current: CurrentWeather

    struct CurrentWeather: Decodable {
        let temperature2m: Double
        let weatherCode: Int
        let windSpeed10m: Double
        let relativeHumidity2m: Double

        enum CodingKeys: String, CodingKey {
            case temperature2m = "temperature_2m"
            case weatherCode = "weather_code"
            case windSpeed10m = "wind_speed_10m"
            case relativeHumidity2m = "relative_humidity_2m"
        }
    }

    func toWeather() -> Weather {
        Weather(
            temperature: current.temperature2m,
            weatherCode: current.weatherCode,
            windSpeed: current.windSpeed10m,
            humidity: Double(current.relativeHumidity2m)
        )
    }
}
