import SwiftUI
import UIKit

final class DataStore: ObservableObject {
    @Published var entries: [DiaryEntry] = []

    // The diary's original storage key; kept so existing entries still load.
    private static let storageKey = "angerEntries"

    init() {
        loadEntries()
    }

    /// Newest first, the way the diary shows them.
    var newestFirst: [DiaryEntry] {
        entries.sorted { $0.date > $1.date }
    }

    func add(_ entry: DiaryEntry) {
        entries.append(entry)
        saveEntries()
    }

    func delete(ids: Set<UUID>) {
        entries.removeAll { ids.contains($0.id) }
        saveEntries()
    }

    func saveEntries() {
        do {
            let encodedData = try JSONEncoder().encode(entries)
            UserDefaults.standard.set(encodedData, forKey: Self.storageKey)
        } catch {
            print("Error saving entries: \(error)")
        }
    }

    func loadEntries() {
        guard let encodedData = UserDefaults.standard.data(forKey: Self.storageKey) else { return }
        do {
            entries = try JSONDecoder().decode([DiaryEntry].self, from: encodedData)
        } catch {
            print("Error loading entries: \(error)")
        }
    }

    func exportAllEntries() {
        Self.share(DiaryFormat.exportText(entries))
    }

    /// Presents the share sheet from whatever screen is on top, so it still
    /// opens when another sheet is already showing.
    static func share(_ text: String) {
        guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive })
                ?? UIApplication.shared.connectedScenes.first as? UIWindowScene,
              var top = scene.windows.first(where: \.isKeyWindow)?.rootViewController
                ?? scene.windows.first?.rootViewController
        else { return }
        while let presented = top.presentedViewController { top = presented }

        let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        if let popover = activity.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        top.present(activity, animated: true)
    }
}
