import Combine
import Foundation

extension ReceiverController {
    /// Publishes and logs only what changed.
    func note(_ change: (inout ReceiverFacts) -> Void) {
        var next = facts
        change(&next)
        guard next != facts else { return }
        facts = next
        Log.info("receiver facts: \(next)")
    }

    /// What `StreamReceiver` reports by itself. The controller notes the connection, the picture and the window.
    func observeFacts(of receiver: StreamReceiver) -> [AnyCancellable] {
        [
            receiver.$listenerFailed
                .receive(on: DispatchQueue.main)
                .sink { [weak self] failed in self?.note { $0.listenerFailed = failed } },
            receiver.$hasPicture
                .receive(on: DispatchQueue.main)
                .sink { [weak self] has in self?.note { $0.hasPicture = has } },
            receiver.$ending
                .receive(on: DispatchQueue.main)
                .sink { [weak self] ending in self?.note { $0.ending = ending } },
            receiver.$onDirectCable
                .receive(on: DispatchQueue.main)
                .sink { [weak self] direct in self?.note { $0.onCable = direct } },
            receiver.$peerSignal
                .receive(on: DispatchQueue.main)
                .sink { [weak self] signal in
                    self?.note {
                        switch signal {
                        case .updateReceiver: $0.outdated = .thisMac
                        case .updateMac: $0.outdated = .otherMac
                        case nil: $0.outdated = nil
                        }
                    }
                },
            receiver.$videoSize.combineLatest(receiver.$announcedFrameRate)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] size, rate in
                    self?.note {
                        $0.pictureWidth = Int(size.width)
                        $0.pictureHeight = Int(size.height)
                        $0.frameRate = rate
                    }
                },
        ]
    }
}
