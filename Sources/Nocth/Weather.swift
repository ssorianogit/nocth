import Foundation

/// Current conditions from Open-Meteo (no API key): geocode the city name, then read the current weather.
enum Weather {
    struct Report {
        let city: String
        let temperature: Double
        let description: String
        let mood: Mood

        var summary: String { "\(city): \(Int(temperature.rounded()))°C, \(description)" }
    }

    enum Failure: Error {
        case cityNotFound
        case badResponse
    }

    private struct GeoResponse: Decodable {
        struct Place: Decodable {
            let name: String
            let latitude: Double
            let longitude: Double
        }
        let results: [Place]?
    }

    private struct ForecastResponse: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let weather_code: Int
            let is_day: Int
        }
        let current: Current
    }

    static func fetch(city: String) async throws -> Report {
        var geo = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        geo.queryItems = [
            URLQueryItem(name: "name", value: city),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "format", value: "json"),
        ]
        let place = try await load(GeoResponse.self, from: geo.url!).results?.first
        guard let place else { throw Failure.cityNotFound }

        var forecast = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        forecast.queryItems = [
            URLQueryItem(name: "latitude", value: String(place.latitude)),
            URLQueryItem(name: "longitude", value: String(place.longitude)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,is_day"),
            URLQueryItem(name: "timezone", value: "auto"),
        ]
        let current = try await load(ForecastResponse.self, from: forecast.url!).current
        let (description, mood) = describe(code: current.weather_code, isDay: current.is_day == 1)
        return Report(city: place.name, temperature: current.temperature_2m, description: description, mood: mood)
    }

    private static func load<T: Decodable>(_ type: T.Type, from url: URL) async throws -> T {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure.badResponse }
        return try JSONDecoder().decode(T.self, from: data)
    }

    /// WMO weather interpretation codes as used by Open-Meteo.
    static func describe(code: Int, isDay: Bool) -> (String, Mood) {
        switch code {
        case 0: return (isDay ? "sunny" : "clear night", .happy)
        case 1: return ("mostly clear", .happy)
        case 2: return ("partly cloudy", .neutral)
        case 3: return ("cloudy", .neutral)
        case 45, 48: return ("foggy", .sleepy)
        case 51...57: return ("drizzle", .sad)
        case 61...67, 80...82: return ("rain", .sad)
        case 71...77, 85, 86: return ("snow", .curious)
        case 95...99: return ("thunderstorm", .surprised)
        default: return ("unknown weather", .neutral)
        }
    }
}
