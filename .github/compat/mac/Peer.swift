import Foundation
import LittleHeartsCore


// Copied into each release: keep this limited to APIs present since v1.0.2.
@main
struct Peer {
    static func main() async throws {
        try await Peer().run()
    }

    func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let root = try required(env["LH_MIX_DIR"])
        let side = try required(env["LH_MIX_SIDE"])
        let other = side == "a" ? "b" : "a"
        let phase = try required(env["LH_MIX_PHASE"])
        let folder = URL(fileURLWithPath: root, isDirectory: true)
        let state = folder.appendingPathComponent("state-" + side, isDirectory: true)
        let url = try required(env["COUPLE_RELAY_TEST"].flatMap(URL.init(string:)))
        let client = try Client(configuration: ClientConfiguration(relayURL: url),
                                secrets: FileSecretStore(profile: "default", directory: state),
                                stateStore: FileClientStateStore(profile: "default", directory: state),
                                transport: URLSessionWebSocketTransport())
        await client.start()
        try await waitFor("relay") { await client.state.serverOnline }
        if phase != "resume" {
            if env["LH_MIX_CREATOR"] == side {
                try await client.createPairing()
                try await waitFor("code") { await client.state.pairingCode != nil }
                let code = await client.state.pairingCode
                try write(try required(code), folder, "code")
            } else {
                try await client.joinPairing(code: read(folder, "code"))
            }
            try await waitFor("comparison") { await !client.state.pairingEmojis.isEmpty }
            let emoji = await client.state.pairingEmojis.joined(separator: " ")
            try write(emoji, folder, "emoji-" + side)
            let otherEmoji = try await read(folder, "emoji-" + other)
            guard emoji == otherEmoji else { throw failure("emoji mismatch") }
            try await client.confirmPairing()
            try await waitFor("pairing") { await client.state.isPaired }
            try await client.completeOwnProfile(name: side == "a" ? "Alice" : "Bob", avatar: side == "a" ? "🐱" : "🐰")
        } else {
            let paired = await client.state.isPaired
            guard paired else { throw failure("not paired after restart") }
        }
        try await waitFor("partner profile") {
            let state = await client.state
            return state.partnerName == (side == "a" ? "Bob" : "Alice") && state.avatar == (side == "a" ? "🐰" : "🐱")
        }
        try await client.send(phase + " from " + side)
        try await waitFor("message") { await client.state.message?.text == phase + " from " + other }
        try await waitFor("delivery") { await !client.state.hasPendingSend }
        try write("done", folder, phase + "-done-" + side)
        _ = try await read(folder, phase + "-done-" + other)
        if phase != "prepare" {
            if env["LH_MIX_UNLINK"] == side { try await client.unlink() }
            try await waitFor("unlink") { await !client.state.isPaired }
        }
        await client.stop()
    }

    private func failure(_ message: String) -> NSError {
        NSError(domain: "Compatibility peer: " + message, code: 1)
    }

    private func required<T>(_ value: T?) throws -> T {
        guard let value else { throw failure("missing value") }
        return value
    }

    private func write(_ text: String, _ folder: URL, _ name: String) throws {
        try text.write(to: folder.appendingPathComponent(name), atomically: true, encoding: .utf8)
    }

    private func read(_ folder: URL, _ name: String) async throws -> String {
        let file = folder.appendingPathComponent(name)
        try await waitFor(name) { FileManager.default.fileExists(atPath: file.path) }
        return try String(contentsOf: file, encoding: .utf8)
    }

    private func waitFor(_ what: String, _ condition: () async -> Bool) async throws {
        for _ in 0..<1_200 {
            if await condition() { return }
            try await Task.sleep(for: .milliseconds(50))
        }
        throw NSError(domain: "Compatibility peer: " + what, code: 1)
    }
}
