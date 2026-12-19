# FieldVisit

Open FieldVisit.xcodeproj in Xcode 16 or newer on macOS. Select the FieldVisit scheme and an iPhone simulator running iOS 17 or later. Use Cmd+R to run and Cmd+U for the Swift Testing target. For a physical device select your signing team and change the example bundle identifier.

## Delivery plan

| Phase | Included | Acceptance check |
| --- | --- | --- |
| 1. Project | SwiftUI app and test targets, no packages | Build both targets on Mac |
| 2. Local data | SwiftData repository, UUIDs, persistent queue | Save offline, force quit, reopen and compare fields |
| 3. Visit flow | Today’s list, summary, form and validation | Check whitespace rejection, outcome selection and newest-first ordering |
| 4. Sync | Connectivity monitor, startup and foreground checks, manual retry, exponential backoff | Reconnect and watch Pending → Failed → Synced. Close during upload and verify recovery |
| 5. Photos | Camera, PhotoKit gallery, system picker and compressed local JPEG | Test camera on iPhone, limited/full/denied gallery access, cancellation and offline relaunch |
| 6. Verification | Retry, duplicate suppression and delay tests provided | Run tests, check midnight rollover and older pending entries, record demo and link it here |

Source prepared on Windows. Xcode build, tests, device checks and recording are still pending.

## Design

The app target uses Xcode folder synchronization. App creates the store, Data/SwiftData contains the persistent model and container, and Data/Repositories handles writes and pending queries. Models holds outcome types. Views and ViewModels are paired by screen. Networking contains connectivity and the demo endpoint. Sync schedules uploads and retries.

Add shop photo offers three choices. Take photo requests camera permission and captures directly into the form without saving to Photos. Browse gallery requests PhotoKit access and lists permitted images newest first. Choose one photo uses the system picker without library-wide permission. iOS remembers permission decisions. Denial leaves the form available and offers Settings. Cloud-only photos may require connectivity. The form saves a compressed JPEG with the visit. The demo endpoint sends nothing off the phone.

The form view model validates input before saving. The list observes SwiftData directly through @Query and uses SyncManager for upload state. A visit with no syncedAt timestamp is its own queue entry across all dates. Only the active upload ID lives in memory, so interrupted uploads remain eligible after restart.

The local stub intentionally times out once per visit, then acknowledges its UUID in memory. No data leaves the device. This simulates sync and provides no remote backup. Retry delays start at 5 seconds and double up to 300 seconds. Pull to refresh checks due work. Retry now bypasses the delay. Suspended apps resume work on activation.

For production, replace DemoEndpoint with a service that persists the complete visit and photo, deduplicates by UUID on the server and distinguishes permanent errors from temporary failures.

## Screen Recording



https://github.com/user-attachments/assets/c10ef0ed-e841-4180-b164-ba4c206c0af1









## Demo checklist

On a device with Wi-Fi and cellular disabled, log a shop and attach a local photo. Relaunch offline. Restore connectivity, observe the simulated timeout and wait for automatic recovery. Repeat with Retry now. Record these steps after validation.
