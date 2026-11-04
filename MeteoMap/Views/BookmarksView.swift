//
//  BookmarksView.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import SwiftUI

struct BookmarksView: View {

    @ObservedObject var viewModel: MapViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var bookmarkToRename: Bookmark?
    @State private var newName = ""

    private var store: BookmarksStore { viewModel.bookmarks }

    var body: some View {
        NavigationStack {
            Group {
                if store.bookmarks.isEmpty {
                    emptyState
                } else {
                    bookmarksList
                }
            }
            .navigationTitle("Обрані локації")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if !store.bookmarks.isEmpty {
                        EditButton()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
            .alert("Перейменувати локацію", isPresented: isRenaming) {
                TextField("Назва", text: $newName)
                Button("Зберегти") {
                    if let bookmark = bookmarkToRename {
                        store.rename(bookmark, to: newName)
                    }
                }
                Button("Скасувати", role: .cancel) {}
            }
        }
    }

    private var bookmarksList: some View {
        List {
            Section {
                ForEach(store.bookmarks) { bookmark in
                    Button {
                        viewModel.select(bookmark)
                    } label: {
                        row(for: bookmark)
                    }
                    .contextMenu {
                        Button {
                            startRenaming(bookmark)
                        } label: {
                            Label("Перейменувати", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            store.remove(bookmark)
                        } label: {
                            Label("Видалити", systemImage: "trash")
                        }
                    }
                }
                .onDelete(perform: store.remove(atOffsets:))
                .onMove(perform: store.move(fromOffsets:toOffset:))
            }

            Section {
                addCurrentLocationButton
            }
        }
    }

    private func row(for bookmark: Bookmark) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "mappin.circle.fill")
                .font(.title2)
                .foregroundColor(.yellow)
            VStack(alignment: .leading, spacing: 2) {
                Text(bookmark.name)
                    .foregroundColor(.primary)
                Text(bookmark.formattedCoordinates)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "star.slash")
                .font(.system(size: 44))
                .foregroundColor(.secondary)
            Text("Список обраних локацій порожній")
                .font(.headline)
            Text("Збережіть поточну локацію, щоб швидко повертатися до неї.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            addCurrentLocationButton
                .buttonStyle(.borderedProminent)
        }
        .padding(32)
    }

    private var addCurrentLocationButton: some View {
        Button {
            viewModel.toggleBookmarkForCurrentLocation()
        } label: {
            Label(
                viewModel.isCurrentLocationBookmarked
                    ? "Поточну локацію вже збережено"
                    : "Зберегти поточну локацію",
                systemImage: "star"
            )
        }
        .disabled(viewModel.currentCoordinate == nil || viewModel.isCurrentLocationBookmarked)
    }

    private var isRenaming: Binding<Bool> {
        Binding(
            get: { bookmarkToRename != nil },
            set: { if !$0 { bookmarkToRename = nil } }
        )
    }

    private func startRenaming(_ bookmark: Bookmark) {
        newName = bookmark.name
        bookmarkToRename = bookmark
    }
}
