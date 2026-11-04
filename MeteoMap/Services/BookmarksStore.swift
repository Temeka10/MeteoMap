//
//  BookmarksStore.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import Foundation
import Combine
import CoreLocation
import SwiftUI

final class BookmarksStore: ObservableObject {

    private static let storageKey = "bookmarks_v1"

    // Points closer than this distance are treated as the same location
    static let duplicateRadius: CLLocationDistance = 1_000

    @Published private(set) var bookmarks: [Bookmark] = []

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        bookmarks = Self.load(from: defaults)
    }

    func bookmark(near coordinate: CLLocationCoordinate2D) -> Bookmark? {
        let target = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return bookmarks.first {
            CLLocation(latitude: $0.latitude, longitude: $0.longitude)
                .distance(from: target) < Self.duplicateRadius
        }
    }

    func add(name: String, coordinate: CLLocationCoordinate2D) {
        guard bookmark(near: coordinate) == nil else { return }
        bookmarks.append(
            Bookmark(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                latitude: coordinate.latitude,
                longitude: coordinate.longitude
            )
        )
        save()
    }

    func remove(_ bookmark: Bookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        save()
    }

    func remove(atOffsets offsets: IndexSet) {
        bookmarks.remove(atOffsets: offsets)
        save()
    }

    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        bookmarks.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func rename(_ bookmark: Bookmark, to newName: String) {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty,
              let index = bookmarks.firstIndex(where: { $0.id == bookmark.id }) else { return }
        bookmarks[index].name = name
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(bookmarks) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }

    private static func load(from defaults: UserDefaults) -> [Bookmark] {
        guard let data = defaults.data(forKey: storageKey) else { return [] }
        // Corrupted data must not break launch — start with an empty list
        return (try? JSONDecoder().decode([Bookmark].self, from: data)) ?? []
    }
}
