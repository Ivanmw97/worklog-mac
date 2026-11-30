import Foundation

public struct EntryBook: Sendable, Equatable {
    public private(set) var entries: [StoredEntry]

    public init(entries: [StoredEntry] = []) {
        self.entries = entries
    }

    /// Guarda una corrección de `original` o, si es `nil`, unas horas añadidas a mano.
    @discardableResult
    public mutating func save(
        _ original: DraftEntry?,
        project: String,
        start: Date,
        end: Date,
        activity: String = "",
        note: String,
        now: Date = Date()
    ) -> UUID {
        // Si no cambia de fila se conserva la referencia, para que desagrupar la devuelva a su repo.
        let reference = original.flatMap { $0.project == project ? $0.reference : nil } ?? project
        return upsert(
            StoredEntry(
                id: original?.storedID ?? UUID(),
                project: reference,
                start: start,
                end: end,
                activity: activity.isEmpty ? nil : activity,
                note: note,
                commitKeys: original?.commitKeys ?? [],
                isHidden: false,
                isUntouched: false,
                modifiedAt: now,
                isTimed: original?.isTimed == true ? true : nil
            ))
    }

    /// Convierte un cronómetro parado en horas guardadas.
    @discardableResult
    public mutating func record(_ timer: RunningTimer, end: Date, now: Date = Date()) -> UUID {
        upsert(
            StoredEntry(
                id: timer.id,
                project: timer.project,
                start: timer.start,
                end: end,
                activity: timer.activity,
                note: timer.note,
                commitKeys: [],
                isHidden: false,
                isUntouched: false,
                modifiedAt: now,
                isTimed: true
            ))
    }

    /// Tipos de trabajo ya usados, sin los descartados.
    public var usedActivities: Set<String> {
        Set(entries.filter { $0.discardedAt == nil }.compactMap(\.activity))
    }

    public mutating func hide(_ entry: DraftEntry, now: Date = Date()) {
        upsert(
            StoredEntry(
                id: entry.storedID ?? UUID(),
                project: entry.reference,
                start: entry.start,
                end: entry.end,
                activity: entry.activity.isEmpty ? nil : entry.activity,
                note: entry.note,
                commitKeys: entry.commitKeys,
                isHidden: true,
                isUntouched: entry.origin == .estimated,
                modifiedAt: now,
                isTimed: entry.isTimed ? true : nil
            ))
    }

    public mutating func reassign(from reference: String, to newReference: String, now: Date = Date()) {
        for index in entries.indices where entries[index].project == reference {
            entries[index].project = newReference
            entries[index].modifiedAt = now
        }
    }

    public mutating func discard(references: Set<String>, now: Date = Date()) {
        for entry in entries where references.contains(entry.project) && entry.discardedAt == nil {
            revertToEstimate(entry.id, now: now)
        }
    }

    public mutating func restore(_ id: UUID, now: Date = Date()) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        if entries[index].isUntouched {
            revertToEstimate(id, now: now)
        } else {
            entries[index].isHidden = false
            entries[index].modifiedAt = now
        }
    }

    public mutating func revertToEstimate(_ id: UUID, now: Date = Date()) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[index].discardedAt = now
        entries[index].modifiedAt = now
    }

    @discardableResult
    private mutating func upsert(_ entry: StoredEntry) -> UUID {
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }
        return entry.id
    }
}
