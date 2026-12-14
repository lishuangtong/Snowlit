import Cocoa
import ScreenCaptureKit
import AVFoundation

// Use backing pixels, not the logical desktop size reported by SCDisplay.
enum RecordingSize {
    static func fit(_ width: Int, _ height: Int) -> (Int, Int) {
        let scale = min(1.0, 3840.0 / Double(max(width, height)), 2160.0 / Double(min(width, height)))
        return (max(2, Int(Double(width) * scale / 2) * 2),
                max(2, Int(Double(height) * scale / 2) * 2))
    }
}

// Both tracks use the stream's presentation clock and one serial writer queue.
final class MovieSink: NSObject, SCStreamOutput, SCStreamDelegate {
    let queue = DispatchQueue(label: "Snowlit.movie")
    let writer: AVAssetWriter
    let video: AVAssetWriterInput
    let audio: AVAssetWriterInput
    var interrupted: ((Error) -> Void)?
    private var first: CMTime?
    private var closed = false

    init(url: URL, width: Int, height: Int) throws {
        writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        video = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: min(50_000_000, max(6_000_000, width * height * 6)),
                AVVideoExpectedSourceFrameRateKey: 30,
                AVVideoMaxKeyFrameIntervalKey: 60,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel
            ]])
        audio = AVAssetWriterInput(mediaType: .audio, outputSettings: [
            AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 48000,
            AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 192000])
        super.init()
        for track in [video, audio] {
            track.expectsMediaDataInRealTime = true
            guard writer.canAdd(track) else { throw CocoaError(.fileWriteUnknown) }
            writer.add(track)
        }
        guard writer.startWriting() else { throw writer.error ?? CocoaError(.fileWriteUnknown) }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) { interrupted?(error) }

    func stream(_ stream: SCStream, didOutputSampleBuffer sample: CMSampleBuffer, of type: SCStreamOutputType) {
        guard !closed, sample.isValid, sample.dataReadiness == .ready else { return }
        let time = sample.presentationTimeStamp
        guard time.isNumeric else { return }
        if type == .screen {
            guard sample.imageBuffer != nil,
                  let info = (CMSampleBufferGetSampleAttachmentsArray(sample, createIfNecessary: false)
                    as? [[SCStreamFrameInfo: Any]])?.first,
                  info[.status] as? Int == SCFrameStatus.complete.rawValue else { return }
            if first == nil { first = time; writer.startSession(atSourceTime: time) }
        } else if type != .audio { return }
        guard let first, time >= first else { return }
        let track = type == .screen ? video : audio
        if writer.status == .failed || (track.isReadyForMoreMediaData && !track.append(sample)) {
            closed = true
            interrupted?(writer.error ?? CocoaError(.fileWriteUnknown))
        }
    }

    func finish(_ completion: @escaping (Error?) -> Void) {
        queue.async { [self] in
            closed = true
            guard first != nil, writer.status == .writing else {
                if writer.status == .writing { writer.cancelWriting() }
                completion(writer.error ?? CocoaError(.fileWriteUnknown))
                return
            }
            video.markAsFinished()
            audio.markAsFinished()
            writer.finishWriting { [self] in completion(writer.error) }
        }
    }
}

@MainActor final class DesktopRecording {
    let id: CGDirectDisplayID
    private var stream: SCStream?
    private var sink: MovieSink?
    private var stopping = false
    private var starting = true
    private var cancelled = false
    private let done: (URL?, Error?) -> Void
    private var url: URL?

    init(id: CGDirectDisplayID, done: @escaping (URL?, Error?) -> Void) {
        self.id = id
        self.done = done
    }

    func start() async {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            if cancelled { done(nil, nil); return }
            guard let display = content.displays.first(where: { $0.displayID == id }) else {
                throw CocoaError(.featureUnsupported)
            }
            let folder = try FileManager.default.url(for: .moviesDirectory, in: .userDomainMask,
                                                     appropriateFor: nil, create: true).appendingPathComponent("Snowlit")
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let stamp = DateFormatter()
            stamp.dateFormat = "yyyyMMdd-HHmmss"
            let file = folder.appendingPathComponent("Snowlit-\(stamp.string(from: Date()))-\(UUID().uuidString.prefix(5)).mp4")
            let config = SCStreamConfiguration()
            let mode = CGDisplayCopyDisplayMode(id)
            let pixels = RecordingSize.fit(mode?.pixelWidth ?? display.width,
                                           mode?.pixelHeight ?? display.height)
            config.width = pixels.0
            config.height = pixels.1
            config.minimumFrameInterval = CMTime(value: 1, timescale: 30)
            config.capturesAudio = true
            config.excludesCurrentProcessAudio = false
            config.sampleRate = 48000
            config.channelCount = 2
            let output = try MovieSink(url: file, width: config.width, height: config.height)
            url = file
            sink = output
            output.interrupted = { [weak self] error in Task { @MainActor in self?.stop(error) } }
            let filter = SCContentFilter(display: display, excludingWindows: [])
            let capture = SCStream(filter: filter, configuration: config, delegate: output)
            try capture.addStreamOutput(output, type: .screen, sampleHandlerQueue: output.queue)
            try capture.addStreamOutput(output, type: .audio, sampleHandlerQueue: output.queue)
            stream = capture
            try await capture.startCapture()
            starting = false
            if cancelled { stop() }
        } catch {
            starting = false
            if let sink {
                sink.finish { [self] _ in DispatchQueue.main.async { self.complete(error, error) } }
            } else { done(nil, error) }
        }
    }

    func stop(_ error: Error? = nil) {
        if starting { cancelled = true; return }
        guard !stopping, let sink else { return }
        stopping = true
        Task {
            try? await stream?.stopCapture()
            sink.finish { [self] failure in DispatchQueue.main.async { self.complete(failure, error) } }
        }
    }

    private func complete(_ failure: Error?, _ interruption: Error?) {
        if failure != nil, let url { try? FileManager.default.removeItem(at: url) }
        done(failure == nil ? url : nil, interruption ?? failure)
    }
}

extension AppDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let recorder else { return .terminateNow }
        finishBeforeQuit = true
        recorder.stop()
        return .terminateLater
    }

    @objc func toggleRecording() {
        if let recorder { recorder.stop(); return }
        guard let screen = DisplayTarget.selected else { return }
        closeSettings()
        let session = DesktopRecording(id: DisplayTarget.id(screen)) { [weak self] url, error in
            guard let self else { return }
            self.recorder = nil
            self.recordingIndicator(false)
            if self.finishBeforeQuit { NSApp.reply(toApplicationShouldTerminate: true); return }
            if let url { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            if let error {
                let alert = NSAlert()
                alert.messageText = url == nil ? "录屏未完成" : "录屏已中断，已保存录制内容"
                alert.informativeText = error.localizedDescription + "\n请检查系统设置 → 隐私与安全性 → 屏幕与系统音频录制，授权后重新打开 Snowlit。"
                alert.runModal()
            }
        }
        recorder = session
        recordingIndicator(true)
        Task { await session.start() }
    }

    func recordingIndicator(_ active: Bool) {
        recordButton?.setTitle(active ? "停止录屏" : "录屏")
        recordButton?.isSelectedState = active
        statusItem.length = active ? 35 : 26
        statusIconView?.setRecording(active)
        let hint = active ? "录屏中 · 左键打开面板，右键打开菜单，选择「停止录屏」保存" : "Snowlit 3"
        statusItem.button?.toolTip = hint
        statusItem.button?.setAccessibilityLabel(hint)
    }
}
