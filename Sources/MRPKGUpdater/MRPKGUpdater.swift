import Foundation
import Cocoa



public extension Notification.Name {
    static let MRPKGUpdaterDidFinishInstall = Notification.Name("MRPKGUpdaterDidFinishInstall")
}


public class MRPKGUpdater {
    
    public static let shared = MRPKGUpdater()
    
    private init() {}
    
    // MARK: - Download & Install mit GUI-Prompt
    public func downloadAndInstallUpdate(downloadURL: String, completion: ((Bool) -> Void)? = nil) {
        guard let url = URL(string: downloadURL) else {
            completion?(false)
            return
        }
        
        // Download starten
        // Download starten
        let task = URLSession.shared.downloadTask(with: url) { localURL, _, error in
            guard let localURL = localURL, error == nil else {
                completion?(false)
                return
            }

            // Neue temporäre Datei anlegen
            let tmpDir = FileManager.default.temporaryDirectory
            let tmpFile = tmpDir.appendingPathComponent(url.lastPathComponent)

            do {
                // Alte Datei entfernen, falls vorhanden
                if FileManager.default.fileExists(atPath: tmpFile.path) {
                    try FileManager.default.removeItem(at: tmpFile)
                }

                // Download-Datei kopieren
                try FileManager.default.copyItem(at: localURL, to: tmpFile)

                // GUI-Dialog vor Installation
                DispatchQueue.main.async {
                    let alert = NSAlert()
                    alert.messageText = "Update Available!"
                    alert.informativeText = "Do you want to install the new version now?"
                    alert.addButton(withTitle: "Yes")
                    alert.addButton(withTitle: "No")

                    if alert.runModal() == .alertFirstButtonReturn {
                        self.installPkgWithAppleScript(pkgURL: tmpFile) { success in
                            if success {
                                print("Update successfully installed.")
                            } else {
                                print("Update installation failed.")
                            }
                            completion?(success)
                        }
                    } else {
                        completion?(false)
                    }
                }

            } catch {
                completion?(false)
            }
        }

        
        task.resume()
    }
    
    // MARK: - Current Version
    public func currentVersion() -> String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
    }
    
    // MARK: - GitHub PKG Release Check
    public func checkGitHubPkgRelease(user: String, repo: String, completion: @escaping (Bool, String?, String?) -> Void) {
        let urlStr = "https://api.github.com/repos/\(user)/\(repo)/releases/latest"
        guard let url = URL(string: urlStr) else {
            completion(false, nil, nil)
            return
        }

        let task = URLSession.shared.dataTask(with: url) { data, _, error in
            guard let data = data, error == nil else {
                completion(false, nil, nil)
                return
            }

            do {
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let tag = json["tag_name"] as? String,
                   let assets = json["assets"] as? [[String: Any]] {
                    
                    if let pkgAsset = assets.first(where: { ($0["name"] as? String)?.hasSuffix(".pkg") ?? false }),
                       let downloadURL = pkgAsset["browser_download_url"] as? String {
                        
                        let updateAvailable = tag.compare(self.currentVersion(), options: .numeric) == .orderedDescending
                        completion(updateAvailable, tag, downloadURL)
                        return
                    }
                }
                completion(false, nil, nil)
            } catch {
                completion(false, nil, nil)
            }
        }

        task.resume()
    }
    
    // MARK: - Installation mit sudo (GUI-Prompt)
    private func installPkgWithAppleScript(pkgURL: URL, completion: ((Bool) -> Void)? = nil) {
        let appName = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "App"
        let script = """
        do shell script "installer -pkg '\(pkgURL.path)' -target /" with administrator privileges
        """
        
        
        DispatchQueue.global(qos: .userInitiated).async {
            var errorDict: NSDictionary?
            if let appleScript = NSAppleScript(source: script) {
                appleScript.executeAndReturnError(&errorDict)
                DispatchQueue.main.async {
                    let success = (errorDict == nil)
                    
                    NotificationCenter.default.post(
                        name: .MRPKGUpdaterDidFinishInstall,
                        object: self,
                        userInfo: ["success": success]
                    )

                    // Optional Alert nur bei Fehler
//                    if let errorDict = errorDict {
//                        let alert = NSAlert()
//                        alert.messageText = "Update failed"
//                        alert.informativeText = errorDict.description
//                        alert.runModal()
//                    }

                    completion?(success)
                }
            } else {
                DispatchQueue.main.async {
                    let success = false
                    NotificationCenter.default.post(name: .MRPKGUpdaterDidFinishInstall,
                                                    object: nil,
                                                    userInfo: ["success": success])
                    completion?(success)
                }
            }

        }
        
       

        
    }


    
    // MARK: - Update Dialog (für JSON/Legacy)
    public func showUpdateDialog(version: String, downloadURL: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "Update Available!"
            alert.informativeText = "Version \(version) is available. Do you want to download and install it?"
            alert.addButton(withTitle: "Yes")
            alert.addButton(withTitle: "No")
            
            if alert.runModal() == .alertFirstButtonReturn {
                self.downloadAndInstallUpdate(downloadURL: downloadURL)
            }
        }
    }
    
    //MARK: - Relaunch App
    
    public func relaunchApp() {
        let appName = Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "App"
        
        let script = """
        sleep 1
        killall "\(appName)"
        sleep 2
        open -a "\(appName)"
        """
        
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/bash")
        task.arguments = ["-c", script]
        
        do {
            try task.run()
            print("App wird beendet und in 2 Sekunden neu gestartet.")
            
            // Aktuelle Instanz verzögert beenden, damit der externe Task noch läuft
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                exit(0)
            }
        } catch {
            print("Fehler beim Neustarten der App: \(error.localizedDescription)")
        }
    }

    
}
