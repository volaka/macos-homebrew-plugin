import Foundation

/// What the Updates menu item and the status bar badge show, decided from the checker's values.
public struct MenuState: Equatable {
    public let updatesTitle: String
    public let badgeTitle: String
    /// Non-pinned packages Update All would upgrade, whatever the search text.
    public let updateAllCount: Int
    public let showsPackageList: Bool
    /// The latest check failed after an earlier one succeeded, so the list shown may be out of date.
    public let lastCheckFailed: Bool

    public init(packages: [any BrewPackageProtocol], searchQuery: String, lastCheckedAt: Date?, lastError: String?) {
        let total = packages.count
        let upgradable = packages.filter { !$0.isPinned }.count
        updateAllCount = upgradable
        showsPackageList = total > 0
        lastCheckFailed = lastError != nil && lastCheckedAt != nil
        if total > 0 {
            badgeTitle = upgradable > 0 ? " \(upgradable)" : ""
            if searchQuery.isEmpty {
                updatesTitle = "Updates (\(total))"
            } else {
                let shown = packages.filter { $0.name.localizedCaseInsensitiveContains(searchQuery) }.count
                updatesTitle = "Results (\(shown) of \(total))"
            }
        } else if lastCheckedAt != nil {
            updatesTitle = "All packages up to date"
            badgeTitle = ""
        } else if lastError != nil {
            updatesTitle = "Check failed. See Settings"
            badgeTitle = " !"
        } else {
            updatesTitle = "Checking…"
            badgeTitle = ""
        }
    }
}

/// The names Update All passes to brew, split by kind. Pinned packages are left out.
public struct UpdateAllPlan: Equatable {
    public let formulae: [String]
    public let casks: [String]
    public var count: Int { formulae.count + casks.count }

    public init(packages: [any BrewPackageProtocol]) {
        let upgradable = packages.filter { !$0.isPinned }
        formulae = upgradable.filter { $0.kind == .formula }.map(\.name)
        casks = upgradable.filter { $0.kind == .cask }.map(\.name)
    }
}

/// Text of the "Upgrade?" confirmation alerts.
public struct UpgradeConfirmation: Equatable {
    public let message: String
    public let detail: String

    public static let maxListedNames = 10

    public static func single(name: String, installed: String, current: String) -> UpgradeConfirmation {
        UpgradeConfirmation(message: "Upgrade \(name)?", detail: "\(installed) → \(current)")
    }

    public static func all(names: [String]) -> UpgradeConfirmation {
        let noun = names.count == 1 ? "package" : "packages"
        var detail = names.prefix(maxListedNames).joined(separator: "\n")
        if names.count > maxListedNames {
            detail += "\nand \(names.count - maxListedNames) more"
        }
        return UpgradeConfirmation(message: "Upgrade \(names.count) \(noun)?", detail: detail)
    }
}
