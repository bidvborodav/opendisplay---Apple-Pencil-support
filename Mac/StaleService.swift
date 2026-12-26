import Foundation
import Network
import dnssd

/// macOS keeps the announcement of a receiver for 75 minutes, also when its computer is
/// gone. This has it checked again: without an answer it leaves the list within seconds.
enum StaleService {
    static func recheck(_ result: NWBrowser.Result) {
        guard case .service(let name, let type, let domain, _) = result.endpoint,
              let target = record(name: name, type: type, domain: domain) else { return }
        Log.info("checking whether \(name) is still there")
        let service = [type, domain].map { $0.trimmingCharacters(in: ["."]) }.joined(separator: ".") + "."
        for interface in result.interfaces {
            _ = target.withUnsafeBytes {
                DNSServiceReconfirmRecord(0, UInt32(interface.index), service, UInt16(kDNSServiceType_PTR),
                                          UInt16(kDNSServiceClass_IN), UInt16($0.count), $0.baseAddress!)
            }
        }
    }

    /// The name of a service as DNS stores it: each label with its length in front.
    /// The first label can contain dots. Nil when one is too long.
    static func record(name: String, type: String, domain: String) -> [UInt8]? {
        let labels = [name] + [type, domain].flatMap { $0.split(separator: ".").map(String.init) }
        guard labels.allSatisfy({ (1...63).contains($0.utf8.count) }) else { return nil }
        return labels.flatMap { [UInt8($0.utf8.count)] + Array($0.utf8) } + [0]
    }
}
