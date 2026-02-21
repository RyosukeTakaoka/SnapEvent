//
//  EventViewModel.swift
//  EventSnap
//
//  イベント管理ViewModel
//

import Foundation
import SwiftUI

@MainActor
class EventViewModel: ObservableObject {
    @Published var currentEvent: Event?
    @Published var participants: [Participant] = []
    @Published var isLoading = false
    @Published var error: String?
    @Published var hasJoinedEvent = false

    private let eventRepository = EventRepository.shared

    init() {
        // EventRepositoryの状態を監視
        observeRepository()
    }

    // MARK: - イベント作成

    func createEvent(name: String = "新しいイベント") async {
        isLoading = true
        error = nil

        do {
            let event = try await eventRepository.createEvent(name: name)
            self.currentEvent = event
            self.hasJoinedEvent = true
            print("✅ イベント作成成功: \(event.name)")
        } catch {
            self.error = "イベントの作成に失敗しました"
            print("❌ イベント作成エラー: \(error)")
        }

        isLoading = false
    }

    // MARK: - イベント参加

    func joinEvent(eventID: String) async {
        isLoading = true
        error = nil

        do {
            try await eventRepository.joinEvent(eventID: eventID)
            self.hasJoinedEvent = true
            print("✅ イベント参加成功")
        } catch {
            self.error = "イベントへの参加に失敗しました"
            print("❌ イベント参加エラー: \(error)")
        }

        isLoading = false
    }

    // MARK: - イベント更新

    func refreshEvent() async {
        do {
            try await eventRepository.refreshEvent()
        } catch {
            print("❌ イベント更新エラー: \(error)")
        }
    }

    // MARK: - イベント終了

    func endEvent() async {
        do {
            try await eventRepository.endEvent()
            self.hasJoinedEvent = false
            print("✅ イベント終了")
        } catch {
            self.error = "イベントの終了に失敗しました"
            print("❌ イベント終了エラー: \(error)")
        }
    }

    // MARK: - Repository監視

    private func observeRepository() {
        // EventRepositoryの変更を監視
        eventRepository.$currentEvent
            .assign(to: &$currentEvent)

        eventRepository.$participants
            .assign(to: &$participants)
    }
}
