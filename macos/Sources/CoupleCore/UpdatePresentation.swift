import Foundation

public enum UpdatePresentation: Equatable, Sendable {
    case checking
    case available(String)
    case downloading
    case installing
    case upToDate(String)
    case failed(String)

    public var message: String {
        switch self {
        case .checking: return "Checking for updates…"
        case .available(let version): return "Version \(version) is available."
        case .downloading: return "Downloading update…"
        case .installing: return "Installing update…"
        case .upToDate(let name): return "\(name) is up to date."
        case .failed(let message): return message
        }
    }

    public var offersUpdate: Bool {
        if case .available = self { return true }
        return false
    }
    public var offersCancel: Bool {
        if case .downloading = self { return true }
        return false
    }
    public var offersReleaseLink: Bool {
        if case .failed = self { return true }
        return false
    }
    public var showsProgress: Bool {
        if case .checking = self { return true }
        if case .downloading = self { return true }
        if case .installing = self { return true }
        return false
    }
}
