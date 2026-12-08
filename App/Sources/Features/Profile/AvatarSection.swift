import PhotosUI
import SwiftUI

struct AvatarSection: View {
    @Environment(AppModel.self) private var model
    @State private var image: UIImage?
    @State private var selection: PhotosPickerItem?
    @State private var showsCamera = false
    @State private var action = ActionRunner()

    var body: some View {
        Section("Photo") {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 80, height: 80)
                    .clipShape(Circle())
                    .accessibilityLabel(Text("Profile photo"))
            }
            PhotosPicker("Choose photo", selection: $selection, matching: .images)
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("Take photo") { showsCamera = true }
            }
        }
        .actionState(action)
        .task(id: model.user?.id) {
            guard let user = model.user else { return }
            image = (try? await model.services.profiles.avatar(for: user)).flatMap { UIImage(data: $0) }
        }
        .onChange(of: selection) { _, item in
            guard let item else { return }
            selection = nil
            action.run {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let picked = UIImage(data: data) else { throw CocoaError(.fileReadCorruptFile) }
                try await save(picked)
            }
        }
        .fullScreenCover(isPresented: $showsCamera) {
            CameraPicker { picked in
                action.run { try await save(picked) }
            }
            .ignoresSafeArea()
        }
    }

    private func save(_ picked: UIImage) async throws {
        guard let user = model.user, let jpeg = picked.resizedJPEG() else { return }
        try await model.services.profiles.setAvatar(jpeg, for: user)
        image = UIImage(data: jpeg)
    }
}
