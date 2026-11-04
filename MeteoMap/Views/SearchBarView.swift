//
//  SearchBarView.swift
//  MeteoMap
//
//  Created by Artem Mandych on 10.04.2026.
//

import SwiftUI

struct SearchBarView: View {

    @ObservedObject var viewModel: MapViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {

                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)

                TextField("Введіть назву міста...", text: $viewModel.searchText)
                    .autocorrectionDisabled()
                    .onSubmit {
                        // Пошук по натисканню Enter
                        Task { await viewModel.searchCity() }
                    }

                // Кнопка очищення
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                }

                // Кнопка пошуку — FR-4: неактивна при < 3 символах
                Button {
                    Task { await viewModel.searchCity() }
                } label: {
                    Text("Знайти")
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            viewModel.searchText.count >= 3
                            ? Color.blue
                            : Color.gray
                        )
                        .cornerRadius(8)
                }
                .disabled(viewModel.searchText.count < 3)
            }
            .padding(12)
            .background(.ultraThinMaterial)
            .cornerRadius(12)
            .shadow(radius: 4)
        }
        .padding(.horizontal, 16)
    }
}
