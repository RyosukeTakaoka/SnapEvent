//
//  AlbumView.swift
//  EventSnap
//
//  アルバム画面
//

import SwiftUI

struct AlbumView: View {
    @StateObject private var viewModel = AlbumViewModel()
    @StateObject private var eventViewModel = EventViewModel()

    let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    var body: some View {
        NavigationView {
            ScrollView {
                if viewModel.photos.isEmpty {
                    // 空の状態
                    VStack(spacing: 20) {
                        Spacer()
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)

                        Text("まだ写真がありません")
                            .font(.headline)
                            .foregroundColor(.secondary)

                        Text("カメラで撮影すると\nここに自動的に表示されます")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)

                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    // 写真グリッド
                    LazyVGrid(columns: columns, spacing: 2) {
                        ForEach(viewModel.photos) { photo in
                            NavigationLink(destination: PhotoDetailView(photo: photo)) {
                                PhotoCell(photo: photo)
                            }
                        }
                    }
                }
            }
            .navigationTitle("アルバム")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack {
                        Label("\(viewModel.photos.count)枚", systemImage: "photo.fill")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .refreshable {
                await viewModel.fetchPhotos()
            }
        }
        .task {
            await viewModel.fetchPhotos()
            await viewModel.setupRealtimeSync()
        }
    }
}

// MARK: - 写真セル

struct PhotoCell: View {
    let photo: Photo

    var body: some View {
        Rectangle()
            .fill(Color(.systemGray5))
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                // TODO: 実際の画像をロード
                Image(systemName: "photo")
                    .font(.title)
                    .foregroundColor(.secondary)
            }
    }
}

// MARK: - 写真詳細ビュー

struct PhotoDetailView: View {
    let photo: Photo
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack {
                Spacer()

                // TODO: 実際の画像をロード
                Rectangle()
                    .fill(Color(.systemGray5))
                    .aspectRatio(contentMode: .fit)
                    .overlay {
                        Image(systemName: "photo")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                    }

                Spacer()

                // 写真情報
                VStack(spacing: 8) {
                    Text("撮影日時: \(photo.uploadedAt.formatted())")
                        .font(.caption)
                        .foregroundColor(.white)

                    if let filterName = photo.filterName {
                        Text("フィルター: \(filterName)")
                            .font(.caption)
                            .foregroundColor(.white)
                    }
                }
                .padding()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    // TODO: 保存機能
                } label: {
                    Image(systemName: "square.and.arrow.down")
                }
            }
        }
    }
}

#Preview {
    AlbumView()
}
