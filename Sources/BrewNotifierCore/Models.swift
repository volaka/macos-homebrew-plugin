import Foundation

public enum PackageKind: String, Sendable {
    case formula
    case cask
}

public struct BrewPackage: Identifiable, Decodable, Sendable {
    public var id: String { name }
    public let name: String
    public let installedVersions: [String]
    public let currentVersion: String
    /// Whether `brew pin` holds this formula back. Absent in older output, so defaults to `false`.
    public let pinned: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case installedVersions = "installed_versions"
        case currentVersion = "current_version"
        case pinned
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decode(String.self, forKey: .name)
        installedVersions = try container.decode([String].self, forKey: .installedVersions)
        currentVersion = try container.decode(String.self, forKey: .currentVersion)
        pinned = try container.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
    }
}

public struct BrewOutdatedResponse: Decodable, Sendable {
    public let formulae: [BrewPackage]
    public let casks: [BrewCask]
}

public struct BrewCask: Identifiable, Decodable, Sendable {
    public var id: String { name }
    public let name: String
    public let installedVersions: [String]   // fixed: brew returns an array, not a plain string
    public let currentVersion: String

    enum CodingKeys: String, CodingKey {
        case name
        case installedVersions = "installed_versions"
        case currentVersion = "current_version"
    }
}

public protocol BrewPackageProtocol {
    var name: String { get }
    var installedVersions: [String] { get }
    var currentVersion: String { get }
    var kind: PackageKind { get }
    var isPinned: Bool { get }
}

extension BrewPackage: BrewPackageProtocol {
    public var kind: PackageKind { .formula }
    public var isPinned: Bool { pinned }
}

extension BrewCask: BrewPackageProtocol {
    public var kind: PackageKind { .cask }
    public var isPinned: Bool { false }
}

/// Carried as NSMenuItem.representedObject so the upgrade popup knows what to upgrade.
public final class PackageMenuInfo: NSObject {
    public let name: String
    public let installed: String
    public let current: String
    public let kind: PackageKind

    public init(name: String, installed: String, current: String, kind: PackageKind) {
        self.name = name
        self.installed = installed
        self.current = current
        self.kind = kind
    }
}
