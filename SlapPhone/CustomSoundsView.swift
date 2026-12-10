import SwiftUI
import UniformTypeIdentifiers

/// Record, import, preview, rename and delete the user's own slap sounds.
struct CustomSoundsView: View {
    @EnvironmentObject private var c: SlapController
    @ObservedObject var store: CustomSoundStore
    @State private var importing = false
    @State private var renaming: CustomSound?
    @State private var newName = ""

    var body: some View {
        List {
            Section {
                Button { c.toggleRecording() } label: {
                    Label(
                        store.isRecording
                            ? String(format: "Stop recording   %.1f s", store.recordingTime)
                            : "Record a sound",
                        systemImage: store.isRecording ? "stop.circle.fill" : "mic.circle.fill"
                    )
                }
                .foregroundStyle(store.isRecording ? Color.red : Color.accentColor)

                Button { importing = true } label: {
                    Label("Import MP3 or audio file", systemImage: "square.and.arrow.down")
                }
                .disabled(store.isRecording)
            } footer: {
                Text("Import MP3, M4A, WAV, AIFF or CAF files from the Files app. Long tracks play their first \(Int(CustomSoundStore.maxPlaySeconds)) seconds. Recordings stop after \(Int(CustomSoundStore.maxRecordingSeconds)) seconds, and slap detection pauses while you record.")
            }

            Section("My sounds") {
                if store.sounds.isEmpty {
                    Text("No sounds yet.").foregroundStyle(.secondary)
                }
                ForEach(store.sounds) { sound in
                    HStack(spacing: 12) {
                        Button { store.play(sound) } label: {
                            Image(systemName: "play.circle").font(.title2)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Play \(sound.name)")
                        Text(sound.name).lineLimit(1)
                        Spacer()
                    }
                    .swipeActions {
                        Button(role: .destructive) { store.delete(sound) } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        Button { newName = sound.name; renaming = sound } label: {
                            Label("Rename", systemImage: "pencil")
                        }
                        .tint(.orange)
                    }
                }
            }

            if !store.sounds.isEmpty {
                Section {
                    if c.packID == VoicePack.custom.id {
                        Label("In use: every slap plays one at random", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Button("Use my sounds for slaps") { c.packID = VoicePack.custom.id }
                    }
                }
            }
        }
        .navigationTitle("My sounds")
        .fileImporter(isPresented: $importing, allowedContentTypes: [.mp3, .mpeg4Audio, .wav, .aiff, .audio], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { store.importFiles(urls) }
        }
        .alert("Rename sound", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $newName)
            Button("Save") { if let r = renaming { store.rename(r, to: newName) } }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Sound problem", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
        .onDisappear { if store.isRecording { store.stopRecording() } }
    }
}
