# SwiftModelDetector
Offline Apple device model detection for Swift. Turns the hardware identifier (`iPhone17,1`) into a readable name (`iPhone 16 Pro`), and builds the app, OS and device info text for support mails. It needs no network access, no private API and no `UIDevice`.



## 📦 Features

- Reads the hardware identifier on the device (`sysctl hw.machine`, `hw.model` on a Mac)
- Reports the simulated device in the simulator (`SIMULATOR_MODEL_IDENTIFIER`)
- Built-in table of model identifiers and names: iPhone, iPad, Apple Watch, iPod touch, Apple TV, Apple Vision Pro and Apple Silicon Macs, up to the end of 2026
- Device family as an enum, also for identifiers that are not in the table yet
- Looks up any identifier, e.g. one read from a logfile
- Ready-made support mail text with app version, build, OS version and device name
- Works completely on-device: no network, no tracking
- Swift 6 and strict concurrency ready, no main actor needed

---


## 📥 Installation

### Swift Package Manager

1. Open your Xcode project
2. Go to **File > Add Package Dependencies**
3. Enter the repository URL:
   ```
   https://github.com/patrickfezer/SwiftModelDetector
   ```
4. Choose the latest version and add it to your target

Or add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/patrickfezer/SwiftModelDetector", from: "1.0.0")
]
```

### Requirements

- iOS 18, iPadOS 18, macOS 15, watchOS 11, tvOS 18 or visionOS 2 or later
- Swift 6

### Import

```swift
import SwiftModelDetector
```

---


## 🧪 Example Usage

### ✅ Current Device

```swift
let model = ModelDetector.current

model.identifier   // "iPhone17,1"
model.name         // "iPhone 16 Pro"
model.family       // .iPhone
model.isSimulator  // false
model.isKnown      // true, the identifier is in the table
model.displayName  // "iPhone 16 Pro", or "iPhone 16 Pro (Simulator)" in the simulator
```

If the identifier is not in the table (a device released after this version of the package), `name` falls back to the identifier and `isKnown` is `false`. The family is still detected from the prefix:

```swift
let future = ModelDetector.model(for: "iPhone99,1")
future.name    // "iPhone99,1"
future.family  // .iPhone
```


### 🔎 Any Identifier

Useful for identifiers read from logfiles, crash reports or analytics:

```swift
ModelDetector.name(for: "Watch7,12")      // "Apple Watch Ultra 3"
ModelDetector.name(for: "iPad16,5")       // "iPad Pro 13\" (M4)"
ModelDetector.name(for: "Mac16,10")       // "Mac mini (M4)"
ModelDetector.name(for: "unknown1,1")     // nil

ModelDetector.family(for: "AppleTV14,1")  // .appleTV
```

Leading and trailing whitespace (and a trailing NUL byte) are ignored.


### ✉️ Support Mail

`SupportInfo` reads the app version and build from `Bundle.main` and the OS version from `ProcessInfo`:

```swift
let info = SupportInfo.current

info.appVersion   // "2.3.0"
info.buildNumber  // "76"
info.osName       // "iOS" (or "iPadOS", "watchOS", …)
info.osVersion    // "26.1"
info.device.name  // "iPhone 17 Pro"

info.text
// App Version: 2.3.0 (76)
// iOS Version: 26.1
// Device: iPhone 17 Pro

info.mailBody
// (two empty lines for the user's message)
// ___________________
// App Version: 2.3.0 (76)
// iOS Version: 26.1
// Device: iPhone 17 Pro
```

With `MFMailComposeViewController`:

```swift
let mail = MFMailComposeViewController()
mail.setToRecipients(["support@example.com"])
mail.setSubject("Support request")
mail.setMessageBody(SupportInfo.current.mailBody, isHTML: false)
```

Or with a `mailto:` link in SwiftUI:

```swift
var components = URLComponents()
components.scheme = "mailto"
components.path = "support@example.com"
components.queryItems = [URLQueryItem(name: "body", value: SupportInfo.current.mailBody)]

Link("Contact support", destination: components.url!)
```

For an app extension, pass its bundle: `SupportInfo.make(bundle: Bundle(for: SomeClass.self))`.

---


## 📂 Device Families

| Case          | Identifier prefix                                           | Example             |
|---------------|-------------------------------------------------------------|---------------------|
| `.iPhone`     | `iPhone`                                                    | `iPhone18,1`        |
| `.iPad`       | `iPad`                                                      | `iPad16,3`          |
| `.iPod`       | `iPod`                                                      | `iPod9,1`           |
| `.appleWatch` | `Watch`                                                     | `Watch8,1`          |
| `.appleTV`    | `AppleTV`                                                   | `AppleTV14,1`       |
| `.vision`     | `RealityDevice`                                             | `RealityDevice14,1` |
| `.mac`        | `Mac`, `MacBookAir`, `MacBookPro`, `Macmini`, `iMac`, …     | `Mac16,10`          |
| `.unknown`    | anything else                                               | `arm64`             |

---


## 🔍 How Detection Works

| Environment                          | Source                                  |
|--------------------------------------|-----------------------------------------|
| iPhone, iPad, Apple Watch, Apple TV, Vision Pro | `sysctl hw.machine`          |
| Simulator                            | `SIMULATOR_MODEL_IDENTIFIER`            |
| Mac, Mac Catalyst, iOS app on a Mac  | `sysctl hw.model` (`hw.machine` is only `arm64` there) |

The table only contains identifiers confirmed by a reliable source (theapplewiki.com, appledb.dev, everymac.com). Intel Macs are not listed and resolve to their raw identifier.

---


## 📃 License

MIT License. Feel free to use, modify, and contribute.
