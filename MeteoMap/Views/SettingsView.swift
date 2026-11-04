//
//  SettingsView.swift
//  MeteoMap
//
//  Created by Artem Mandych.
//

import SwiftUI

struct SettingsView: View {

    @ObservedObject var settings: SettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Температура") {
                    Picker("Одиниці", selection: $settings.temperatureUnit) {
                        ForEach(TemperatureUnit.allCases) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                }

                Section("Швидкість вітру") {
                    Picker("Одиниці", selection: $settings.windSpeedUnit) {
                        ForEach(WindSpeedUnit.allCases) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                }

                Section {
                    HStack {
                        Text("Температура 20 °C")
                        Spacer()
                        Text(settings.temperatureUnit.format(celsius: 20))
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Вітер 10 м/с")
                        Spacer()
                        Text(settings.windSpeedUnit.format(metersPerSecond: 10))
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Попередній перегляд")
                } footer: {
                    Text("Налаштування зберігаються на пристрої та діють після перезапуску застосунку.")
                }

                Section {
                    Button("Скинути до стандартних", role: .destructive) {
                        settings.resetToDefaults()
                    }
                }
            }
            .navigationTitle("Налаштування")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}
