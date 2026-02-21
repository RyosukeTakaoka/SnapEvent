//
//  CameraViewModel.swift
//  EventSnap
//
//  カメラ撮影ViewModel
//

import Foundation
import AVFoundation
import SwiftUI
import Combine

@MainActor
class CameraViewModel: ObservableObject {
    @Published var capturedImage: UIImage?
    @Published var isProcessing = false
    @Published var selectedFilter: FilterType = .none
    @Published var isCameraAuthorized = false
    @Published var showFilterPreview = false

    let captureSession = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private let aiFilterService = AIFilterService()
    private let photoRepository = PhotoRepository.shared
    private let eventRepository = EventRepository.shared

    enum FilterType: String, CaseIterable, Identifiable {
        case none = "なし"
        case beauty = "美肌"
        case bright = "明るく"
        case vintage = "レトロ"

        var id: String { rawValue }

        var icon: String {
            switch self {
            case .none: return "camera"
            case .beauty: return "sparkles"
            case .bright: return "sun.max"
            case .vintage: return "photo.on.rectangle"
            }
        }
    }

    // MARK: - カメラ権限確認

    func checkCameraPermission() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            isCameraAuthorized = true
            setupCamera()

        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            isCameraAuthorized = granted
            if granted {
                setupCamera()
            }

        case .denied, .restricted:
            isCameraAuthorized = false

        @unknown default:
            isCameraAuthorized = false
        }
    }

    // MARK: - カメラセッション設定

    func setupCamera() {
        captureSession.sessionPreset = .photo

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: camera) else {
            print("❌ カメラデバイスが見つかりません")
            return
        }

        if captureSession.canAddInput(input) {
            captureSession.addInput(input)
        }

        if captureSession.canAddOutput(photoOutput) {
            captureSession.addOutput(photoOutput)
        }

        Task {
            captureSession.startRunning()
            print("✅ カメラセッション開始")
        }
    }

    // MARK: - 撮影

    func capturePhoto() {
        guard !isProcessing else { return }

        isProcessing = true

        let settings = AVCapturePhotoSettings()
        settings.flashMode = .auto

        photoOutput.capturePhoto(with: settings, delegate: PhotoCaptureDelegate { [weak self] image in
            guard let self = self, let image = image else {
                Task { @MainActor in
                    self?.isProcessing = false
                }
                return
            }

            Task { @MainActor in
                // フィルター適用
                let processedImage = await self.applySelectedFilter(to: image)
                self.capturedImage = processedImage

                // 自動アップロード
                await self.uploadPhoto(processedImage)

                self.isProcessing = false
            }
        })
    }

    // MARK: - フィルター適用

    private func applySelectedFilter(to image: UIImage) async -> UIImage {
        switch selectedFilter {
        case .none:
            return image

        case .beauty:
            return await aiFilterService.applyBeautyFilter(to: image)

        case .bright:
            return aiFilterService.applyBrightnessFilter(to: image)

        case .vintage:
            return aiFilterService.applyVintageFilter(to: image)
        }
    }

    // MARK: - 写真アップロード

    private func uploadPhoto(_ image: UIImage) async {
        guard let eventID = eventRepository.currentEvent?.id else {
            print("❌ アップロード失敗: イベントが見つかりません")
            return
        }

        do {
            try await photoRepository.uploadPhoto(
                image,
                eventID: eventID,
                filterName: selectedFilter != .none ? selectedFilter.rawValue : nil
            )
            print("✅ 写真を自動共有しました")
        } catch {
            print("❌ アップロード失敗: \(error)")
        }
    }

    // MARK: - カメラ制御

    func startSession() {
        if !captureSession.isRunning {
            Task {
                captureSession.startRunning()
            }
        }
    }

    func stopSession() {
        if captureSession.isRunning {
            Task {
                captureSession.stopRunning()
            }
        }
    }
}

// MARK: - 撮影デリゲート

class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (UIImage?) -> Void

    init(completion: @escaping (UIImage?) -> Void) {
        self.completion = completion
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        if let error = error {
            print("❌ 撮影エラー: \(error)")
            completion(nil)
            return
        }

        guard let imageData = photo.fileDataRepresentation(),
              let image = UIImage(data: imageData) else {
            completion(nil)
            return
        }

        completion(image)
    }
}
