
import SwiftUI

struct ContentView: View {
    @StateObject private var healthKitManager = HealthKitManager.shared
    @State private var isSyncing = false
    @State private var lastSyncStatus = "Never"

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("FitChat Helper")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Spacer()

                VStack(alignment: .leading, spacing: 15) {
                    StatusRow(title: "HealthKit Status", status: healthKitManager.statusMessage)
                    StatusRow(title: "Last Sync", status: lastSyncStatus)
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(10)

                if !healthKitManager.isAuthorized {
                    Button(action: {
                        healthKitManager.requestAuthorization()
                    }) {
                        Text("Request HealthKit Permissions")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }

                Button(action: {
                    triggerManualSync()
                }) {
                    HStack {
                        if isSyncing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                        Text(isSyncing ? "Syncing..." : "Sync Manually")
                    }
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(healthKitManager.isAuthorized ? Color.green : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .disabled(!healthKitManager.isAuthorized || isSyncing)

                Spacer()
                Spacer()
            }
            .padding()
            .navigationTitle("Dashboard")
            .navigationBarHidden(true)
        }
    }

    private func triggerManualSync() {
        isSyncing = true
        lastSyncStatus = "In progress..."
        
        healthKitManager.fetchLatestHealthData { healthData in
            if !healthData.isEmpty {
                NetworkManager.shared.postHealthData(healthData) { success in
                    DispatchQueue.main.async {
                        isSyncing = false
                        if success {
                            lastSyncStatus = "Completed successfully at \(Date().formatted())"
                        } else {
                            lastSyncStatus = "Failed to sync."
                        }
                    }
                }
            } else {
                DispatchQueue.main.async {
                    isSyncing = false
                    lastSyncStatus = "No new data to sync."
                }
            }
        }
    }
}

struct StatusRow: View {
    var title: String
    var status: String

    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
            Spacer()
            Text(status)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.trailing)
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
