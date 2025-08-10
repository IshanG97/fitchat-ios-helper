
import Foundation
import HealthKit

class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()
    let healthStore = HKHealthStore()

    @Published var isAuthorized = false
    @Published var statusMessage = "HealthKit authorization not determined."

    // Define the data types we want to read from HealthKit
    private var readTypes: Set<HKObjectType> {
        return [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.workoutType()
        ]
    }

    private init() {
        checkAuthorizationStatus()
    }

    func checkAuthorizationStatus() {
        guard HKHealthStore.isHealthDataAvailable() else {
            self.statusMessage = "HealthKit is not available on this device."
            self.isAuthorized = false
            return
        }

        healthStore.getRequestStatusForAuthorization(toShare: [], read: readTypes) { (status, error) in
            DispatchQueue.main.async {
                switch status {
                case .unnecessary:
                    self.statusMessage = "Authorization previously granted."
                    self.isAuthorized = true
                case .shouldRequest:
                    self.statusMessage = "Authorization not yet requested."
                    self.isAuthorized = false
                case .unknown:
                    self.statusMessage = "Authorization status is unknown."
                    self.isAuthorized = false
                @unknown default:
                    self.statusMessage = "An unknown authorization status was returned."
                    self.isAuthorized = false
                }
            }
        }
    }

    func requestAuthorization() {
        guard HKHealthStore.isHealthDataAvailable() else {
            self.statusMessage = "HealthKit is not available on this device."
            return
        }

        healthStore.requestAuthorization(toShare: [], read: readTypes) { (success, error) in
            DispatchQueue.main.async {
                if success {
                    self.statusMessage = "HealthKit Authorization Granted."
                    self.isAuthorized = true
                } else {
                    self.statusMessage = "HealthKit Authorization Denied."
                    if let error = error {
                        self.statusMessage += " Error: \(error.localizedDescription)"
                    }
                    self.isAuthorized = false
                }
            }
        }
    }

    func fetchLatestHealthData(completion: @escaping ([String: Any]) -> Void) {
        guard isAuthorized else {
            print("Not authorized to fetch health data.")
            completion([:])
            return
        }

        var healthData: [String: Any] = [:]
        let dispatchGroup = DispatchGroup()

        // 1. Fetch Latest Heart Rate
        dispatchGroup.enter()
        fetchMostRecentSample(for: .quantityType(forIdentifier: .heartRate)!) { sample in
            if let sample = sample {
                let heartRate = sample.quantity.doubleValue(for: HKUnit(from: "count/min"))
                healthData["heartRate"] = heartRate
                healthData["heartRateTimestamp"] = sample.endDate.ISO8601Format()
            }
            dispatchGroup.leave()
        }

        // 2. Fetch Today's Step Count
        dispatchGroup.enter()
        fetchCumulativeSum(for: .quantityType(forIdentifier: .stepCount)!) { totalSteps in
            healthData["stepCountToday"] = totalSteps
            dispatchGroup.leave()
        }
        
        // 3. Fetch Today's Active Energy Burned
        dispatchGroup.enter()
        fetchCumulativeSum(for: .quantityType(forIdentifier: .activeEnergyBurned)!) { totalCalories in
            healthData["activeEnergyBurnedToday"] = totalCalories
            dispatchGroup.leave()
        }

        // Notify when all async calls are complete
        dispatchGroup.notify(queue: .main) {
            print("Completed fetching data: \(healthData)")
            completion(healthData)
        }
    }

    private func fetchMostRecentSample(for sampleType: HKSampleType, completion: @escaping (HKQuantitySample?) -> Void) {
        let mostRecentPredicate = HKQuery.predicateForSamples(withStart: Date.distantPast, end: Date(), options: .strictEndDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
        let query = HKSampleQuery(sampleType: sampleType, predicate: mostRecentPredicate, limit: 1, sortDescriptors: [sortDescriptor]) { (query, samples, error) in
            DispatchQueue.main.async {
                guard let samples = samples, let mostRecentSample = samples.first as? HKQuantitySample else {
                    completion(nil)
                    return
                }
                completion(mostRecentSample)
            }
        }
        healthStore.execute(query)
    }
    
    private func fetchCumulativeSum(for quantityType: HKQuantityType, completion: @escaping (Double) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)
        
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: now, options: .strictStartDate)
        
        let query = HKStatisticsQuery(quantityType: quantityType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, error in
            DispatchQueue.main.async {
                guard let result = result, let sum = result.sumQuantity() else {
                    completion(0.0)
                    return
                }
                let unit = (quantityType.identifier == HKQuantityTypeIdentifier.stepCount.rawValue) ? HKUnit.count() : HKUnit.kilocalorie()
                completion(sum.doubleValue(for: unit))
            }
        }
        healthStore.execute(query)
    }
}
