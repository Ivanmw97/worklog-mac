import SwiftUI

/// Tipos de trabajo a un clic, o uno escrito a mano.
struct EntryActivityField: View {
    let activities: [String]
    @Binding var activity: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 108), spacing: 6)], spacing: 6) {
                ForEach(activities, id: \.self) { name in
                    ChipButton(title: name, isSelected: activity == name) {
                        activity = activity == name ? "" : name
                    }
                }
            }
            TextField("Tipo de trabajo", text: $activity, prompt: Text("O escribe otro"))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
        }
    }
}
