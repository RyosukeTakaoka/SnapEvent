//
//  AIFilterService.swift
//  EventSnap
//
//  AI顔加工・フィルターサービス
//

import Foundation
import Vision
import CoreImage
import UIKit

class AIFilterService {

    private let context = CIContext()

    // MARK: - 美肌フィルター

    /// 美肌フィルターを適用
    func applyBeautyFilter(to image: UIImage) async -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        // 顔検出
        let faces = await detectFaces(in: ciImage)

        guard !faces.isEmpty else {
            // 顔が検出されない場合は全体に軽い処理
            return applySoftFilter(to: image)
        }

        // 顔領域に美肌効果適用
        return applyBeautyToFaces(image: image, ciImage: ciImage, faces: faces)
    }

    /// Vision で顔検出
    private func detectFaces(in image: CIImage) async -> [VNFaceObservation] {
        return await withCheckedContinuation { continuation in
            let request = VNDetectFaceRectanglesRequest { request, error in
                if let error = error {
                    print("❌ 顔検出エラー: \(error)")
                    continuation.resume(returning: [])
                    return
                }

                guard let results = request.results as? [VNFaceObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                print("✅ 顔検出成功: \(results.count)人")
                continuation.resume(returning: results)
            }

            let handler = VNImageRequestHandler(ciImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                print("❌ 顔検出リクエスト失敗: \(error)")
                continuation.resume(returning: [])
            }
        }
    }

    /// 顔領域に美肌処理を適用
    private func applyBeautyToFaces(image: UIImage, ciImage: CIImage, faces: [VNFaceObservation]) -> UIImage {
        var outputImage = ciImage

        for face in faces {
            // 正規化された座標から実際の座標に変換
            let faceRect = VNImageRectForNormalizedRect(
                face.boundingBox,
                Int(ciImage.extent.width),
                Int(ciImage.extent.height)
            )

            // 顔領域を拡張（より自然な効果）
            let expandedRect = faceRect.insetBy(dx: -faceRect.width * 0.1, dy: -faceRect.height * 0.1)

            // 顔領域にブラー適用（美肌効果）
            if let faceImage = outputImage.cropped(to: expandedRect).applyingGaussianBlur(sigma: 3.0) {
                // 元画像とブレンド（透明度で調整）
                let blendFilter = CIFilter(name: "CISourceOverCompositing")
                blendFilter?.setValue(faceImage, forKey: kCIInputImageKey)
                blendFilter?.setValue(outputImage, forKey: kCIInputBackgroundImageKey)

                if let blendedImage = blendFilter?.outputImage {
                    outputImage = blendedImage
                }
            }
        }

        // 全体的に明るさとコントラストを調整
        let colorFilter = CIFilter(name: "CIColorControls")
        colorFilter?.setValue(outputImage, forKey: kCIInputImageKey)
        colorFilter?.setValue(1.05, forKey: kCIInputSaturationKey) // 彩度
        colorFilter?.setValue(0.05, forKey: kCIInputBrightnessKey) // 明るさ

        if let finalImage = colorFilter?.outputImage,
           let cgImage = context.createCGImage(finalImage, from: finalImage.extent) {
            return UIImage(cgImage: cgImage)
        }

        return image
    }

    /// 全体ソフトフィルター
    private func applySoftFilter(to image: UIImage) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        let filter = CIFilter(name: "CIColorControls")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)
        filter?.setValue(1.1, forKey: kCIInputSaturationKey)
        filter?.setValue(0.1, forKey: kCIInputBrightnessKey)

        if let outputImage = filter?.outputImage,
           let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
            return UIImage(cgImage: cgImage)
        }

        return image
    }

    // MARK: - 基本フィルター

    /// 明るさ調整フィルター
    func applyBrightnessFilter(to image: UIImage, intensity: Double = 0.3) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        let filter = CIFilter(name: "CIColorControls")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)
        filter?.setValue(intensity, forKey: kCIInputBrightnessKey)

        if let outputImage = filter?.outputImage,
           let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
            return UIImage(cgImage: cgImage)
        }

        return image
    }

    /// ビンテージフィルター
    func applyVintageFilter(to image: UIImage) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        let filter = CIFilter(name: "CIPhotoEffectTransfer")
        filter?.setValue(ciImage, forKey: kCIInputImageKey)

        if let outputImage = filter?.outputImage,
           let cgImage = context.createCGImage(outputImage, from: outputImage.extent) {
            return UIImage(cgImage: cgImage)
        }

        return image
    }

    // MARK: - 笑顔検出（オプション機能）

    /// 複数画像からベストスマイルを選出
    func detectBestSmile(in images: [UIImage]) async -> UIImage? {
        var bestImage: UIImage?
        var maxSmileScore: Float = 0

        for image in images {
            guard let ciImage = CIImage(image: image) else { continue }

            let smileScore = await detectSmileScore(in: ciImage)
            if smileScore > maxSmileScore {
                maxSmileScore = smileScore
                bestImage = image
            }
        }

        print("✅ ベストスマイル検出完了（スコア: \(maxSmileScore)）")
        return bestImage
    }

    /// 笑顔スコアを検出
    private func detectSmileScore(in image: CIImage) async -> Float {
        return await withCheckedContinuation { continuation in
            let request = VNDetectFaceLandmarksRequest { request, error in
                if let error = error {
                    print("❌ 笑顔検出エラー: \(error)")
                    continuation.resume(returning: 0)
                    return
                }

                guard let results = request.results as? [VNFaceObservation],
                      let face = results.first,
                      let landmarks = face.landmarks,
                      let mouth = landmarks.outerLips else {
                    continuation.resume(returning: 0)
                    return
                }

                // 口の開き具合から笑顔スコアを計算
                let score = self.calculateSmileScore(from: mouth.normalizedPoints)
                continuation.resume(returning: score)
            }

            let handler = VNImageRequestHandler(ciImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: 0)
            }
        }
    }

    /// 笑顔スコア計算
    private func calculateSmileScore(from points: [CGPoint]) -> Float {
        guard points.count > 4 else { return 0 }

        // 口の縦幅と横幅の比率から笑顔を判定
        let width = abs(points[0].x - points[points.count/2].x)
        let height = abs(points[points.count/4].y - points[3*points.count/4].y)

        return Float(height / max(width, 0.001)) // ゼロ除算回避
    }
}
