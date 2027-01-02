import SwiftUI
import SudokuKit

/// Toutes les techniques du Coach, par famille et de la plus simple à la plus difficile, avec une recherche par nom.
/// La liste vient de `Tactic` : une technique ajoutée au moteur avec sa fiche y apparaît toute seule.
struct TechniquesView: View {
    @State private var search = ""
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let sections = sections
        List {
            ForEach(sections, id: \.family) { section in
                Section {
                    ForEach(section.tactics, id: \.self) { row($0) }
                } header: {
                    Text(section.family.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .textCase(nil)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .overlay {
            if sections.isEmpty {
                ContentUnavailableView(L("Aucune technique trouvée"), systemImage: "magnifyingglass", description: Text(L("Essaie une partie de son nom, ou le nom d'une famille.")))
            }
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(L("Techniques"))
        .searchable(text: $search, prompt: Text(L("Chercher une technique")))
        .autocorrectionDisabled()
        .accessibilityIdentifier("techniqueList")
    }

    private func row(_ t: Tactic) -> some View {
        NavigationLink(value: Route.technique(t)) {
            CardRow(accessibility: typeSize.isAccessibilitySize, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(t.name).font(.body.weight(.semibold))
                    if let guide = t.guide {
                        Text(CoachText.text(guide.idea))
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                LevelPill(level: t.gridLevel).fixedSize()
            }
            .padding(.vertical, 2)
        }
        .listRowBackground(Palette.card)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("technique-\(t.rawValue)")
    }

    /// Familles dans l'ordre d'apprentissage. La recherche ignore les accents et la casse ; un nom de famille la montre entière.
    private var sections: [(family: Tactic.Family, tactics: [Tactic])] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return Tactic.Family.allCases.compactMap { family in
            let whole = query.isEmpty || family.name.localizedStandardContains(query)
            let found = Tactic.allCases.filter { $0.family == family && (whole || $0.name.localizedStandardContains(query)) }
            return found.isEmpty ? nil : (family, found)
        }
    }

    /// Le même ordre, à plat : c'est celui des boutons « suivante » et « précédente » des fiches.
    static let order: [Tactic] = Tactic.Family.allCases.flatMap { f in Tactic.allCases.filter { $0.family == f } }
}
