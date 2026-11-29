import SwiftUI

struct Segment<Value: Hashable>: Identifiable {
    let value: Value
    let label: String

    var id: Value { value }

    init(_ label: String, _ value: Value) {
        self.label = label
        self.value = value
    }
}

/// El selector segmentado del sistema no se estira; este ocupa todo el ancho en partes iguales.
struct SegmentedBar<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let segments: [Segment<Value>]

    var body: some View {
        HStack(spacing: 3) {
            ForEach(segments) { segment in
                button(for: segment)
            }
        }
        .padding(3)
        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    private func button(for segment: Segment<Value>) -> some View {
        let isSelected = selection == segment.value

        return Button {
            selection = segment.value
        } label: {
            Text(segment.label)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .background(isSelected ? Color.accentColor : Color.clear, in: RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Fecha que se elige en un calendario; el campo del sistema deja resaltada una parte al abrir la ventana.
struct DateButton: View {
    let title: String
    @Binding var date: Date

    @State private var isOpen = false

    var body: some View {
        Button {
            isOpen = true
        } label: {
            HStack(spacing: 6) {
                Text(title)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                Text(date.formatted(.dateTime.day().month(.abbreviated).year()))
                    .monospacedDigit()
                    .lineLimit(1)
                Image(systemName: "calendar")
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .popover(isPresented: $isOpen, arrowEdge: .bottom) {
            DatePicker(title, selection: $date, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .padding(12)
        }
    }
}
