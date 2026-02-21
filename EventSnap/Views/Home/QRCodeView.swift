//
//  QRCodeView.swift
//  EventSnap
//
//  QRコード表示画面
//

import SwiftUI

struct QRCodeView: View {
    @StateObject private var eventViewModel = EventViewModel()
    @State private var qrCodeImage: UIImage?

    var body: some View {
        VStack(spacing: 30) {
            Text("友達を招待")
                .font(.title)
                .fontWeight(.bold)

            Text("このQRコードを読み取ってもらおう！")
                .font(.headline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            // QRコード表示
            if let image = qrCodeImage {
                Image(uiImage: image)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 280, height: 280)
                    .background(Color.white)
                    .cornerRadius(20)
                    .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
            } else {
                ProgressView()
                    .frame(width: 280, height: 280)
            }

            // イベント情報
            VStack(spacing: 12) {
                Text(eventViewModel.currentEvent?.name ?? "イベント")
                    .font(.title2)
                    .fontWeight(.bold)

                HStack(spacing: 20) {
                    Label("\(eventViewModel.participants.count)人", systemImage: "person.2.fill")
                    Label("\(eventViewModel.currentEvent?.photoCount ?? 0)枚", systemImage: "photo.fill")
                }
                .font(.subheadline)
                .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(16)

            Spacer()
        }
        .padding()
        .onAppear {
            generateQRCode()
        }
    }

    private func generateQRCode() {
        if let eventID = eventViewModel.currentEvent?.id.uuidString {
            qrCodeImage = QRCodeService.generateQRCode(from: eventID)
        }
    }
}

#Preview {
    QRCodeView()
}
