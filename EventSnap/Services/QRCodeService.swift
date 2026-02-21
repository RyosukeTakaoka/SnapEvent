//
//  QRCodeService.swift
//  EventSnap
//
//  QRコード生成・読み取りサービス
//

import CoreImage
import UIKit

class QRCodeService {

    /// QRコードを生成
    /// - Parameter eventID: イベントID
    /// - Returns: QRコード画像
    static func generateQRCode(from eventID: String) -> UIImage? {
        guard let data = eventID.data(using: .ascii) else {
            return nil
        }

        let filter = CIFilter.qrCodeGenerator()
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("H", forKey: "inputCorrectionLevel") // 高エラー訂正

        guard let ciImage = filter.outputImage else {
            return nil
        }

        // 高解像度化（10倍）
        let transform = CGAffineTransform(scaleX: 10, y: 10)
        let scaledImage = ciImage.transformed(by: transform)

        let context = CIContext()
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }

    /// QRコードにロゴを重ねる（オプション）
    /// - Parameters:
    ///   - qrImage: QRコード画像
    ///   - logo: 中央に配置するロゴ画像
    /// - Returns: ロゴ付きQRコード
    static func addLogo(to qrImage: UIImage, logo: UIImage) -> UIImage? {
        let size = qrImage.size

        UIGraphicsBeginImageContextWithOptions(size, false, qrImage.scale)
        defer { UIGraphicsEndImageContext() }

        // QRコードを描画
        qrImage.draw(in: CGRect(origin: .zero, size: size))

        // ロゴを中央に描画（QRコードの20%サイズ）
        let logoSize = CGSize(width: size.width * 0.2, height: size.height * 0.2)
        let logoOrigin = CGPoint(
            x: (size.width - logoSize.width) / 2,
            y: (size.height - logoSize.height) / 2
        )
        logo.draw(in: CGRect(origin: logoOrigin, size: logoSize))

        return UIGraphicsGetImageFromCurrentImageContext()
    }
}
