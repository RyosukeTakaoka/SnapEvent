//
//  CameraView.swift
//  EventSnap
//
//  カメラ撮影画面
//

import SwiftUI
import AVFoundation

struct CameraView: View {
    @StateObject private var viewModel = CameraViewModel()
    @State private var showFilterPicker = false

    var body: some View {
        ZStack {
            // カメラプレビュー
            CameraPreview(session: viewModel.captureSession)
                .ignoresSafeArea()

            // UI オーバーレイ
            VStack {
                // トップバー
                HStack {
                    Spacer()

                    // フィルター選択ボタン
                    Button {
                        showFilterPicker.toggle()
                    } label: {
                        HStack {
                            Image(systemName: viewModel.selectedFilter.icon)
                            Text(viewModel.selectedFilter.rawValue)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.6))
                        .foregroundColor(.white)
                        .cornerRadius(20)
                    }
                    .padding()
                }

                Spacer()

                // ボトムコントロール
                VStack(spacing: 20) {
                    // 処理中インジケーター
                    if viewModel.isProcessing {
                        HStack {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            Text("処理中...")
                                .foregroundColor(.white)
                        }
                        .padding()
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(12)
                    }

                    // シャッターボタン
                    Button {
                        viewModel.capturePhoto()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 70, height: 70)

                            Circle()
                                .stroke(Color.white, lineWidth: 3)
                                .frame(width: 80, height: 80)
                        }
                    }
                    .disabled(viewModel.isProcessing)
                }
                .padding(.bottom, 40)
            }

            // フィルターピッカー
            if showFilterPicker {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        showFilterPicker = false
                    }

                FilterPickerView(
                    selectedFilter: $viewModel.selectedFilter,
                    onDismiss: { showFilterPicker = false }
                )
                .transition(.move(edge: .bottom))
            }
        }
        .task {
            await viewModel.checkCameraPermission()
        }
        .onAppear {
            viewModel.startSession()
        }
        .onDisappear {
            viewModel.stopSession()
        }
    }
}

// MARK: - カメラプレビュー

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)

        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        previewLayer.frame = view.bounds
        view.layer.addSublayer(previewLayer)

        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        DispatchQueue.main.async {
            if let layer = uiView.layer.sublayers?.first as? AVCaptureVideoPreviewLayer {
                layer.frame = uiView.bounds
            }
        }
    }
}

#Preview {
    CameraView()
}
