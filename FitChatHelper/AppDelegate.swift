
import UIKit
import BackgroundTasks

class AppDelegate: UIResponder, UIApplicationDelegate {

    // Define your background task identifier. This MUST match the identifier in your project settings.
    let backgroundTaskIdentifier = "com.fitchat.helper.refresh"

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        registerBackgroundTask()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        scheduleAppRefresh()
    }

    func registerBackgroundTask() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: backgroundTaskIdentifier, using: nil) { task in
            self.handleAppRefresh(task: task as! BGAppRefreshTask)
        }
    }

    func scheduleAppRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: backgroundTaskIdentifier)
        // Set the earliest time to start the task. iOS will decide the actual time.
        // Setting it to 15 minutes from now for demonstration.
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60)

        do {
            try BGTaskScheduler.shared.submit(request)
            print("Background task scheduled.")
        } catch {
            print("Could not schedule background task: \(error)")
        }
    }

    func handleAppRefresh(task: BGAppRefreshTask) {
        // Schedule a new refresh task to keep the cycle going.
        scheduleAppRefresh()

        // A flag to safely check if the task is already completed.
        var isCompleted = false
        let lock = NSLock()

        // Define the task expiration handler.
        task.expirationHandler = {
            lock.lock()
            defer { lock.unlock() }
            if !isCompleted {
                task.setTaskCompleted(success: false)
                isCompleted = true
            }
        }

        // Perform the work on a background thread
        DispatchQueue.global().async {
            let semaphore = DispatchSemaphore(value: 0)
            
            HealthKitManager.shared.fetchLatestHealthData { healthData in
                if !healthData.isEmpty {
                    NetworkManager.shared.postHealthData(healthData) { success in
                        lock.lock()
                        defer { lock.unlock() }
                        if !isCompleted {
                            task.setTaskCompleted(success: success)
                            isCompleted = true
                        }
                        semaphore.signal()
                    }
                } else {
                    // No data to post, complete the task.
                    lock.lock()
                    defer { lock.unlock() }
                    if !isCompleted {
                        task.setTaskCompleted(success: true)
                        isCompleted = true
                    }
                    semaphore.signal()
                }
            }
            
            // Wait for a maximum of 25 seconds for the async operations to complete.
            let result = semaphore.wait(timeout: .now() + 25)
            
            if result == .timedOut {
                lock.lock()
                defer { lock.unlock() }
                if !isCompleted {
                    task.setTaskCompleted(success: false)
                    isCompleted = true
                }
            }
        }
    }
}
