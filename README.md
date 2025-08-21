# MRPKGUpdater

`MRPKGUpdater` is a Swift macOS utility class for downloading and installing `.pkg` updates with a GUI prompt.
It supports GitHub release checks, update dialogs, and optional app relaunch after installation.

---

## Features

- Check for updates from GitHub releases
- Download and install `.pkg` files
- User-friendly GUI dialogs (NSAlert)
- Optional app relaunch after update
- NotificationCenter event when installation finishes

---

## Installation

Simply add `MRPKGUpdater.swift` to your project.  
No external dependencies required.

---

## Usage

### 1. Import

`import MRPKGUpdater`

### 2. Check for GitHub updates

`MRPKGUpdater.shared.checkGitHubPkgRelease(user: "GitHubUser", repo: "RepoName") { updateAvailable, latestVersion, downloadURL in
if updateAvailable, let url = downloadURL, let version = latestVersion {
print("Update available: (version)")
    // Optional: Show update dialog
    MRPKGUpdater.shared.showUpdateDialog(version: version, downloadURL: url)
} else {
    print("No updates available")
}
}`

### 3. Download and install directly

`MRPKGUpdater.shared.downloadAndInstallUpdate(downloadURL: "https://github.com/User/Repo/releases/download/v1.2.3/App.pkg") { success in
if success {
print("Update installed successfully")
} else {
print("Update failed or canceled")
}
}`

### 4. Observe installation completion

`NotificationCenter.default.addObserver(forName: .MRPKGUpdaterDidFinishInstall, object: nil, queue: .main) { notification in
if let success = notification.userInfo?["success"] as? Bool {
print("Installation finished: (success ? "Success" : "Failed")")
}
}`

### 5. Relaunch the app after update

`MRPKGUpdater.shared.relaunchApp()`

### 6. Get the current app version

`let currentVersion = MRPKGUpdater.shared.currentVersion()
print("Current version: (currentVersion)")`

---

## Notes

- Installation requires administrator privileges (uses AppleScript `installer -pkg ... -target /`).
- GUI dialogs run on the main thread.
- Only works on macOS.
