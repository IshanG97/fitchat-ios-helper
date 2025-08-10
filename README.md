# FitChat iOS Helper App

This folder contains the Swift source code for a background iOS helper app. The app is designed to read data from HealthKit (Apple Health) and post it to a server endpoint.

**IMPORTANT:** You cannot run this code directly. You must follow these steps to create a functional iOS application using Xcode.

## Prerequisites

- A Mac with the latest version of Xcode installed.
- An Apple Developer account (required to enable certain capabilities).
- A physical iPhone to test on (HealthKit does not work in the iOS Simulator).

## Step-by-Step Instructions

### 1. Create a New Xcode Project

1.  Open Xcode.
2.  Go to `File > New > Project...`.
3.  Select the **iOS** platform and choose the **App** template.
4.  Click **Next**.
5.  Enter your product name (e.g., `FitChatHelper`).
6.  Choose your team (this is your Apple Developer account).
7.  Use a unique **Bundle Identifier**. A common convention is `com.yourdomain.AppName` (e.g., `com.fitchat.helper`). **Remember this identifier!**
8.  For the **Interface**, select **SwiftUI**.
9.  For the **Language**, select **Swift**.
10. Click **Next** and choose a location to save your project.

### 2. Add the Generated Source Files

1.  In the Xcode Project Navigator (the left-hand pane), right-click on the main project folder (the one with your app's name).
2.  Select **Add Files to "[Your App Name]"...**.
3.  Navigate to this `FitChatHelper` directory.
4.  Select all the `.swift` files (`HealthKitManager.swift`, `NetworkManager.swift`, `AppDelegate.swift`, `FitChatHelperApp.swift`, and `ContentView.swift`).
5.  Ensure **Copy items if needed** is checked.
6.  Ensure your app's target is selected in the **Add to targets** box.
7.  Click **Add**. Xcode might ask if you want to create a Bridging Header. You do **not** need one; click **Don't Create**.

### 3. Configure Project Capabilities

This is a critical step. You need to tell iOS that your app requires access to HealthKit and can run tasks in the background.

1.  In the Project Navigator, click on the top-level project file.
2.  Select your app's target from the list.
3.  Go to the **Signing & Capabilities** tab.
4.  Click **+ Capability**.
5.  Find and add **HealthKit**. It will appear in your capabilities list.
6.  Click **+ Capability** again.
7.  Find and add **Background Modes**.
8.  In the new **Background Modes** section that appears, check the box for **Background processing**.

### 4. Configure Info.plist

Your app needs to explain to the user *why* it needs access to their health data. You also need to register the background task identifier.

1.  Go to the **Info** tab of your app's target.
2.  Add the following **Privacy - Health Update Usage Description**: 
    - **Key:** `Privacy - Health Update Usage Description`
    - **Type:** `String`
    - **Value:** `We need access to your health data to sync it with our service.` (You should write a clear, user-friendly description).
3.  Add the **Permitted background task scheduler identifiers**:
    - **Key:** `Permitted background task scheduler identifiers`
    - **Type:** `Array`
    - Click the arrow to add an item to the array.
    - **Item 0:** `String`
    - **Value:** `com.yourapp.fitchat.refresh` (This **MUST** match the `backgroundTaskIdentifier` in `AppDelegate.swift` and should be unique to your app).

### 5. Update the Network Manager

1.  Open `NetworkManager.swift` in Xcode.
2.  Find the `endpointURL` constant.
3.  **Replace the placeholder URL** (`https://your-server-endpoint.com/api/healthdata`) with your actual server address.

### 6. Build and Run the App

1.  Connect your iPhone to your Mac.
2.  Select your iPhone from the device list at the top of the Xcode window.
3.  Click the **Run** button (the play icon).

## How It Works

- When you first launch the app, it will ask for HealthKit permissions. You must grant them for the app to work.
- The app will automatically schedule a background task to run approximately every 15 minutes (iOS ultimately decides the exact timing to save battery).
- When the background task runs, it fetches the latest health data and POSTs it in JSON format to the URL you configured.
- You can use the "Sync Manually" button in the app to test the data fetching and network posting functionality immediately.