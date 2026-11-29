import SwiftUI
import WorklogCore

struct DecimalField: View {
    private let title: String
    private let prompt: String
    @Binding private var value: Decimal?
    // El texto se guarda aparte para no reformatearlo mientras se escribe.
    @State private var text: String

    init(_ title: String, prompt: String, value: Binding<Decimal?>) {
        self.title = title
        self.prompt = prompt
        _value = value
        _text = State(initialValue: value.wrappedValue?.formatted(.number.grouping(.never)) ?? "")
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            TextField(title, text: $text, prompt: Text(prompt))
                .onChange(of: text) { _, newText in
                    value = DecimalInput.parse(newText)
                }
            if !text.isEmpty && DecimalInput.parse(text) == nil {
                Text("Escribe un número, como 30 o 32,50.")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }
}
