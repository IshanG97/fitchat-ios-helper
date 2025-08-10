
import Foundation

class NetworkManager {
    static let shared = NetworkManager()

    // IMPORTANT: Replace this with your actual server endpoint URL
    private let endpointURL = URL(string: "https://your-server-endpoint.com/api/healthdata")!

    private init() {}

    func postHealthData(_ data: [String: Any], completion: @escaping (Bool) -> Void) {
        var request = URLRequest(url: endpointURL)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            let jsonData = try JSONSerialization.data(withJSONObject: data, options: .prettyPrinted)
            request.httpBody = jsonData
            
            print("Posting JSON data:")
            print(String(data: jsonData, encoding: .utf8) ?? "Could not print JSON string")

        } catch {
            print("Error: Failed to serialize JSON: \(error.localizedDescription)")
            completion(false)
            return
        }

        let task = URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Error: Network request failed: \(error.localizedDescription)")
                completion(false)
                return
            }

            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                print("Error: Invalid server response. Status code: \((response as? HTTPURLResponse)?.statusCode ?? 0)")
                completion(false)
                return
            }

            print("Successfully posted data to server.")
            completion(true)
        }

        task.resume()
    }
}
