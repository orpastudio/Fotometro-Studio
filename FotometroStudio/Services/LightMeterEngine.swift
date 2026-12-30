import AVFoundation
import CoreImage
import CoreMedia
import CoreVideo
import Foundation
import ImageIO
import UIKit

struct MeterLensOption: Identifiable, Hashable {
    let id: String
    let label: String
    let position: AVCaptureDevice.Position
}

struct LiveMeterReading: Equatable {
    var ev100: Double = 10.0
    var spotEV100: Double = 10.0
    var frameEV100: Double = 10.0
    var kelvin: Double = 5500
    var tint: Double = 0
    var histogram: [Double] = Array(repeating: 0.0, count: 32)
    var highlightClipPercent: Double = 0
    var shadowClipPercent: Double = 0
    var isClippingLikely: Bool = false
    var cameraShutter: Double = 1.0 / 60.0
    var cameraISO: Double = 100
    var cameraAperture: Double = 1.8
}

final class LightMeterEngine: NSObject, ObservableObject {
    @Published var reading: LiveMeterReading = LiveMeterReading()
    @Published var authorizationStatus: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @Published var availableLenses: [MeterLensOption] = []
    @Published var activeLensID: String = ""
    @Published var isSessionRunning: Bool = false
    @Published var cameraUnavailableReason: String?
    @Published var isFrontCameraActive: Bool = false

    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "com.personal.fotometrostudio.session", qos: .userInitiated)
    private let outputQueue = DispatchQueue(label: "com.personal.fotometrostudio.frames", qos: .userInteractive)
    private let videoOutput = AVCaptureVideoDataOutput()

    private var currentInput: AVCaptureDeviceInput?
    private var currentDevice: AVCaptureDevice?
    private var configured = false

    // Thread-safe sampling parameters updated from MainActor
    private let stateLock = NSLock()
    private var _meteringMode: MeteringMode = .centerWeighted
    private var _spotPoint: CGPoint = CGPoint(x: 0.5, y: 0.5)
    private var _spotFraction: Double = 0.20
    private var _isPausedForHold: Bool = false

    // Smoothing state (accessed only on outputQueue)
    private var smoothedEV: Double?
    private var smoothedSpotEV: Double?
    private var smoothedFrameEV: Double?
    private var smoothedKelvin: Double?
    private var smoothedTint: Double?
    private var lastPublishTime: CFAbsoluteTime = 0

    override init() {
        super.init()
        discoverLenses()
    }

    func updateSamplingParameters(
        mode: MeteringMode,
        spotPoint: CGPoint,
        spotAngle: SpotAngle,
        isHoldActive: Bool
    ) {
        stateLock.lock()
        _meteringMode = mode
        _spotPoint = CGPoint(
            x: min(max(spotPoint.x, 0.05), 0.95),
            y: min(max(spotPoint.y, 0.05), 0.95)
        )
        _spotFraction = spotAngle.reticleFraction
        _isPausedForHold = isHoldActive
        stateLock.unlock()
    }

    func start() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        DispatchQueue.main.async {
            self.authorizationStatus = status
        }

        switch status {
        case .authorized:
            configureAndStart()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard let self else { return }
                DispatchQueue.main.async {
                    self.authorizationStatus = granted ? .authorized : .denied
                }
                if granted {
                    self.configureAndStart()
                }
            }
        case .denied, .restricted:
            DispatchQueue.main.async {
                self.cameraUnavailableReason = "Activa el permiso de cámara en Ajustes para medir luz en vivo. También puedes usar el control manual de EV."
            }
        @unknown default:
            break
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning {
                self.session.stopRunning()
                DispatchQueue.main.async {
                    self.isSessionRunning = false
                }
            }
        }
    }

    func switchLens(to lensID: String) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard let device = AVCaptureDevice(uniqueID: lensID) else { return }
            self.session.beginConfiguration()
            defer { self.session.commitConfiguration() }

            if let existing = self.currentInput {
                self.session.removeInput(existing)
            }
            do {
                let input = try AVCaptureDeviceInput(device: device)
                if self.session.canAddInput(input) {
                    self.session.addInput(input)
                    self.currentInput = input
                    self.currentDevice = device
                    self.configureDeviceDefaults(device)
                    self.configureVideoConnection(isFront: device.position == .front)
                    DispatchQueue.main.async {
                        self.activeLensID = device.uniqueID
                        self.isFrontCameraActive = (device.position == .front)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    self.cameraUnavailableReason = "No se pudo cambiar de lente: \(error.localizedDescription)"
                }
            }
        }
    }

    func focusAndExpose(at normalizedPoint: CGPoint) {
        let clamped = CGPoint(
            x: min(max(normalizedPoint.x, 0.05), 0.95),
            y: min(max(normalizedPoint.y, 0.05), 0.95)
        )
        sessionQueue.async { [weak self] in
            guard let device = self?.currentDevice else { return }
            do {
                try device.lockForConfiguration()
                if device.isExposurePointOfInterestSupported {
                    device.exposurePointOfInterest = clamped
                    if device.isExposureModeSupported(.continuousAutoExposure) {
                        device.exposureMode = .continuousAutoExposure
                    }
                }
                if device.isFocusPointOfInterestSupported {
                    device.focusPointOfInterest = clamped
                    if device.isFocusModeSupported(.continuousAutoFocus) {
                        device.focusMode = .continuousAutoFocus
                    }
                }
                device.unlockForConfiguration()
            } catch {
                // Non-fatal: device may be busy
            }
        }
    }

    private func discoverLenses() {
        var options: [MeterLensOption] = []

        if let ultra = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) {
            options.append(MeterLensOption(id: ultra.uniqueID, label: "0.5×", position: .back))
        }
        if let wide = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) {
            options.append(MeterLensOption(id: wide.uniqueID, label: "1×", position: .back))
        }
        if let tele = AVCaptureDevice.default(.builtInTelephotoCamera, for: .video, position: .back) {
            options.append(MeterLensOption(id: tele.uniqueID, label: "Tele", position: .back))
        }
        if let front = AVCaptureDevice.default(.builtInTrueDepthCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) {
            options.append(MeterLensOption(id: front.uniqueID, label: "Frontal", position: .front))
        }

        DispatchQueue.main.async {
            self.availableLenses = options
        }
    }

    private func configureAndStart() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.configured {
                self.session.beginConfiguration()
                self.session.sessionPreset = .high

                let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
                    ?? AVCaptureDevice.default(for: .video)

                guard let device else {
                    self.session.commitConfiguration()
                    DispatchQueue.main.async {
                        self.cameraUnavailableReason = "No se detectó cámara en este dispositivo. Usa el deslizador EV manual."
                    }
                    return
                }

                do {
                    let input = try AVCaptureDeviceInput(device: device)
                    if self.session.canAddInput(input) {
                        self.session.addInput(input)
                        self.currentInput = input
                        self.currentDevice = device
                        self.configureDeviceDefaults(device)
                        DispatchQueue.main.async {
                            self.activeLensID = device.uniqueID
                            self.isFrontCameraActive = (device.position == .front)
                        }
                    }

                    self.videoOutput.alwaysDiscardsLateVideoFrames = true
                    self.videoOutput.videoSettings = [
                        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
                    ]
                    self.videoOutput.setSampleBufferDelegate(self, queue: self.outputQueue)
                    if self.session.canAddOutput(self.videoOutput) {
                        self.session.addOutput(self.videoOutput)
                    }

                    self.configureVideoConnection(isFront: device.position == .front)
                    self.configured = true
                } catch {
                    self.session.commitConfiguration()
                    DispatchQueue.main.async {
                        self.cameraUnavailableReason = "Error iniciando cámara: \(error.localizedDescription)"
                    }
                    return
                }
                self.session.commitConfiguration()
            }

            if !self.session.isRunning {
                self.session.startRunning()
                DispatchQueue.main.async {
                    self.isSessionRunning = self.session.isRunning
                    self.cameraUnavailableReason = nil
                }
            }
        }
    }

    private func configureDeviceDefaults(_ device: AVCaptureDevice) {
        do {
            try device.lockForConfiguration()
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            }
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isSmoothAutoFocusSupported {
                device.isSmoothAutoFocusEnabled = true
            }
            device.unlockForConfiguration()
        } catch {
            // Non-fatal
        }
    }

    private func configureVideoConnection(isFront: Bool) {
        guard let connection = videoOutput.connection(with: .video) else { return }
        if connection.isVideoRotationAngleSupported(90) {
            connection.videoRotationAngle = 90
        }
        if connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = isFront
        }
    }
}

extension LightMeterEngine: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        let now = CFAbsoluteTimeGetCurrent()
        if now - lastPublishTime < 0.08 { return } // ~12 Hz telemetry refresh

        stateLock.lock()
        let mode = _meteringMode
        let spotPt = _spotPoint
        let spotFrac = _spotFraction
        let isHeld = _isPausedForHold
        stateLock.unlock()

        if isHeld { return }

        guard let device = currentDevice,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }

        // 1) Read real exposure metadata (EXIF preferred, device properties fallback)
        var shutter = device.exposureDuration.seconds
        var aperture = Double(device.lensAperture)
        var iso = Double(device.iso)

        if let exif = CMGetAttachment(
            sampleBuffer,
            key: kCGImagePropertyExifDictionary,
            attachmentModeOut: nil
        ) as? [String: Any] {
            if let t = exif[kCGImagePropertyExifExposureTime as String] as? Double, t > 0 {
                shutter = t
            }
            if let f = exif[kCGImagePropertyExifFNumber as String] as? Double, f > 0 {
                aperture = f
            }
            if let isoArr = exif[kCGImagePropertyExifISOSpeedRatings as String] as? [NSNumber],
               let firstISO = isoArr.first?.doubleValue, firstISO > 0 {
                iso = firstISO
            } else if let sens = exif[kCGImagePropertyExifPhotographicSensitivity as String] as? Double, sens > 0 {
                iso = sens
            }
        }

        guard shutter.isFinite, shutter > 0, aperture > 0, iso > 0 else { return }
        let frameEV100 = ExposureMath.ev100(aperture: aperture, shutterSeconds: shutter, iso: iso)

        // 2) Read live white balance Kelvin & Tint safely
        let maxGain = max(device.maxWhiteBalanceGain, 1.0)
        var gains = device.deviceWhiteBalanceGains
        gains.redGain = min(max(gains.redGain, 1.0), maxGain)
        gains.greenGain = min(max(gains.greenGain, 1.0), maxGain)
        gains.blueGain = min(max(gains.blueGain, 1.0), maxGain)
        let tempTint = device.temperatureAndTintValues(for: gains)
        let rawKelvin = tempTint.temperature.isFinite ? min(max(Double(tempTint.temperature), 1800), 12000) : 5500
        let rawTint = tempTint.tint.isFinite ? min(max(Double(tempTint.tint), -150), 150) : 0

        // 3) Sample Y plane (luma 0..255) for Spot / Center / Matrix + Histogram
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        guard let baseAddr = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0) else { return }
        let width = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let height = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let bytesPerRow = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
        guard width > 0, height > 0 else { return }

        let ptr = baseAddr.assumingMemoryBound(to: UInt8.self)

        let gridCols = 48
        let gridRows = 64
        let stepX = max(width / gridCols, 1)
        let stepY = max(height / gridRows, 1)

        var bins = [Double](repeating: 0.0, count: 32)
        var allLinear: [Double] = []
        allLinear.reserveCapacity(gridCols * gridRows)

        var totalSamples = 0
        var overClip = 0
        var underClip = 0

        var centerSum = 0.0
        var centerWeight = 0.0
        var spotSum = 0.0
        var spotCount = 0

        let minDim = Double(min(width, height))
        let spotRadius = max(minDim * (spotFrac * 0.5), 10.0)
        let spotCenterX = Double(spotPt.x) * Double(width)
        let spotCenterY = Double(spotPt.y) * Double(height)
        let spotRadiusSq = spotRadius * spotRadius

        let frameCenterX = Double(width) * 0.5
        let frameCenterY = Double(height) * 0.5
        let centerSigmaSq = pow(minDim * 0.28, 2.0)

        var y = stepY / 2
        while y < height {
            let rowPtr = ptr.advanced(by: y * bytesPerRow)
            var x = stepX / 2
            while x < width {
                let rawY = rowPtr[x]
                let normalized = Double(rawY) / 255.0
                let linear = pow(normalized, 2.2)

                allLinear.append(linear)
                totalSamples += 1
                if rawY >= 248 { overClip += 1 }
                if rawY <= 6 { underClip += 1 }

                let binIndex = min(Int(normalized * 32.0), 31)
                bins[binIndex] += 1.0

                // Center-weighted Gaussian
                let dxC = Double(x) - frameCenterX
                let dyC = Double(y) - frameCenterY
                let wC = exp(-(dxC * dxC + dyC * dyC) / (2.0 * centerSigmaSq))
                centerSum += linear * wC
                centerWeight += wC

                // Spot reticle circle
                let dxS = Double(x) - spotCenterX
                let dyS = Double(y) - spotCenterY
                if (dxS * dxS + dyS * dyS) <= spotRadiusSq {
                    spotSum += linear
                    spotCount += 1
                }

                x += stepX
            }
            y += stepY
        }

        guard totalSamples > 0 else { return }

        // Frame mean linear luminance (middle-gray reference for AE frame)
        let frameMeanLinear = max(allLinear.reduce(0.0, +) / Double(totalSamples), 0.0005)
        let spotLinear = spotCount > 0 ? max(spotSum / Double(spotCount), 0.0005) : frameMeanLinear
        let centerLinear = centerWeight > 0 ? max(centerSum / centerWeight, 0.0005) : frameMeanLinear

        // Matrix: trim top 3% specular outliers so tiny glints don't underexpose
        let sorted = allLinear.sorted()
        let trimEnd = max(Int(Double(sorted.count) * 0.97), 1)
        let trimmedSlice = sorted.prefix(trimEnd)
        let matrixLinear = max(trimmedSlice.reduce(0.0, +) / Double(trimmedSlice.count), 0.0005)

        let rawSpotDelta = min(max(log2(spotLinear / frameMeanLinear), -4.5), 4.5)
        let rawCenterDelta = min(max(log2(centerLinear / frameMeanLinear), -3.5), 3.5)
        let rawMatrixDelta = min(max(log2(matrixLinear / frameMeanLinear), -2.5), 2.5)

        let spotEV = frameEV100 + rawSpotDelta
        let selectedEV: Double
        switch mode {
        case .spot:
            selectedEV = spotEV
        case .centerWeighted:
            selectedEV = frameEV100 + rawCenterDelta
        case .matrix:
            selectedEV = frameEV100 + rawMatrixDelta
        }

        // Normalize histogram
        let maxBin = max(bins.max() ?? 1.0, 1.0)
        let normalizedBins = bins.map { $0 / maxBin }
        let overPct = (Double(overClip) / Double(totalSamples)) * 100.0
        let underPct = (Double(underClip) / Double(totalSamples)) * 100.0

        // Exponential smoothing
        let alpha = 0.24
        let nextEV = smoothedEV.map { $0 * (1 - alpha) + selectedEV * alpha } ?? selectedEV
        let nextSpotEV = smoothedSpotEV.map { $0 * (1 - alpha) + spotEV * alpha } ?? spotEV
        let nextFrameEV = smoothedFrameEV.map { $0 * (1 - alpha) + frameEV100 * alpha } ?? frameEV100
        let nextK = smoothedKelvin.map { $0 * (1 - alpha) + rawKelvin * alpha } ?? rawKelvin
        let nextT = smoothedTint.map { $0 * (1 - alpha) + rawTint * alpha } ?? rawTint

        smoothedEV = nextEV
        smoothedSpotEV = nextSpotEV
        smoothedFrameEV = nextFrameEV
        smoothedKelvin = nextK
        smoothedTint = nextT
        lastPublishTime = now

        let snapshot = LiveMeterReading(
            ev100: nextEV,
            spotEV100: nextSpotEV,
            frameEV100: nextFrameEV,
            kelvin: nextK,
            tint: nextT,
            histogram: normalizedBins,
            highlightClipPercent: overPct,
            shadowClipPercent: underPct,
            isClippingLikely: overPct > 8.0 || underPct > 12.0,
            cameraShutter: shutter,
            cameraISO: iso,
            cameraAperture: aperture
        )

        DispatchQueue.main.async {
            self.reading = snapshot
        }
    }
}
