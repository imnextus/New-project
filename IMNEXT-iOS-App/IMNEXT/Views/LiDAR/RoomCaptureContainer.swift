import RoomPlan
import SwiftUI

enum LiDARDeviceSupport {
    static var isRoomCaptureSupported: Bool {
        RoomCaptureSession.isSupported
    }
}

struct RoomCaptureContainer: UIViewRepresentable {
    @Binding var isScanning: Bool

    let onRoomUpdated: (CapturedRoom) -> Void
    let onCaptureFinished: (CapturedRoom) -> Void
    let onError: (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> RoomCaptureView {
        let captureView = RoomCaptureView(frame: .zero)
        captureView.delegate = context.coordinator
        captureView.captureSession.delegate = context.coordinator
        captureView.isModelEnabled = true
        return captureView
    }

    func updateUIView(_ captureView: RoomCaptureView, context: Context) {
        context.coordinator.parent = self

        if isScanning && !context.coordinator.isRunning {
            var configuration = RoomCaptureSession.Configuration()
            configuration.isCoachingEnabled = true
            captureView.captureSession.run(configuration: configuration)
            context.coordinator.isRunning = true
        } else if !isScanning && context.coordinator.isRunning {
            captureView.captureSession.stop()
            context.coordinator.isRunning = false
        }
    }

    static func dismantleUIView(_ captureView: RoomCaptureView, coordinator: Coordinator) {
        captureView.captureSession.stop()
        coordinator.isRunning = false
    }

    @objc(IMNEXTRoomCaptureCoordinator)
    final class Coordinator: NSObject, RoomCaptureViewDelegate, RoomCaptureSessionDelegate {
        var parent: RoomCaptureContainer
        var isRunning = false

        init(parent: RoomCaptureContainer) {
            self.parent = parent
            super.init()
        }

        required init?(coder: NSCoder) {
            return nil
        }

        func encode(with coder: NSCoder) {}

        func captureView(shouldPresent roomDataForProcessing: CapturedRoomData, error: (any Error)?) -> Bool {
            if let error {
                parent.onError(error.localizedDescription)
            }

            return true
        }

        func captureView(didPresent processedResult: CapturedRoom, error: (any Error)?) {
            if let error {
                parent.onError(error.localizedDescription)
                return
            }

            parent.onCaptureFinished(processedResult)
        }

        func captureSession(_ session: RoomCaptureSession, didUpdate room: CapturedRoom) {
            parent.onRoomUpdated(room)
        }

        func captureSession(_ session: RoomCaptureSession, didEndWith data: CapturedRoomData, error: (any Error)?) {
            isRunning = false

            if let error {
                parent.onError(error.localizedDescription)
            }
        }
    }
}
