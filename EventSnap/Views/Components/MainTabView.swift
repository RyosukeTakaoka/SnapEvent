//
//  MainTabView.swift
//  EventSnap
//
//  メインタブビュー（イベント参加後）
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 1 // デフォルトでカメラタブ

    var body: some View {
        TabView(selection: $selectedTab) {
            // QRコード表示タブ
            QRCodeView()
                .tabItem {
                    Label("QRコード", systemImage: "qrcode")
                }
                .tag(0)

            // カメラタブ
            CameraView()
                .tabItem {
                    Label("カメラ", systemImage: "camera.fill")
                }
                .tag(1)

            // アルバムタブ
            AlbumView()
                .tabItem {
                    Label("アルバム", systemImage: "photo.on.rectangle")
                }
                .tag(2)

            // イベント設定タブ
            EventSettingsView()
                .tabItem {
                    Label("設定", systemImage: "gear")
                }
                .tag(3)
        }
        .accentColor(.blue)
    }
}

// MARK: - イベント設定ビュー

struct EventSettingsView: View {
    @StateObject private var eventViewModel = EventViewModel()
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationView {
            List {
                Section("イベント情報") {
                    HStack {
                        Text("イベント名")
                        Spacer()
                        Text(eventViewModel.currentEvent?.name ?? "")
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        Text("参加者")
                        Spacer()
                        Text("\(eventViewModel.participants.count)人")
                            .foregroundColor(.secondary)
                    }

                    HStack {
                        Text("作成日時")
                        Spacer()
                        if let createdAt = eventViewModel.currentEvent?.createdAt {
                            Text(createdAt.formatted(date: .abbreviated, time: .shortened))
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Section("アクション") {
                    Button {
                        Task {
                            await eventViewModel.refreshEvent()
                        }
                    } label: {
                        HStack {
                            Image(systemName: "arrow.clockwise")
                            Text("更新")
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        Task {
                            await eventViewModel.endEvent()
                            dismiss()
                        }
                    } label: {
                        HStack {
                            Image(systemName: "xmark.circle")
                            Text("イベントを終了")
                        }
                    }
                } header: {
                    Text("危険な操作")
                } footer: {
                    Text("イベントを終了すると、新しい写真の追加ができなくなります。")
                }
            }
            .navigationTitle("設定")
        }
    }
}

#Preview {
    MainTabView()
}
