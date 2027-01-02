import SudokuKit
import SwiftUI

/// L'entrée de la campagne sur l'accueil : où on en est, en une ligne.
struct CampaignCard: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let p = model.campaign, total = Campaign.main.reduce(0) { $0 + $1.tactics.count }
        Button { router.path.append(.campaign) } label: {
            CardRow(accessibility: typeSize.isAccessibilitySize, spacing: 14) {
                Image(systemName: "map.fill")
                    .font(.title3)
                    .frame(width: 44, height: 44)
                    .background(Palette.accent.opacity(0.16), in: .rect(cornerRadius: 12))
                    .foregroundStyle(Palette.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Campagne")).font(.headline)
                    Text(L("Apprends les techniques une par une"))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                    Text(progress(p, total))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.accent)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
                if !typeSize.isAccessibilitySize { Image(systemName: "chevron.right").foregroundStyle(.tertiary) }
            }
            .card()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("campaignCard")
    }

    private func progress(_ p: CampaignProgress, _ total: Int) -> String {
        let count = L("Techniques : %1$@ sur %2$@", "\(p.acquiredInMain)", "\(total)")
        guard let c = p.current else { return L("Parcours fini") + " · " + count }
        return c.place + " · " + count
    }
}

/// Le parcours : neuf chapitres qui s'ouvrent un par un, puis les chapitres Maître, à part.
struct CampaignView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let p = model.campaign
        // La raison et le moyen d'ouvrir sont écrits en entier une fois, sur le prochain chapitre à ouvrir.
        let firstClosed = Campaign.main.first { !p.isOpen($0) }
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L("Neuf chapitres, dans l'ordre : une leçon, des exercices sur de vraies grilles, puis une grille entière.")
                         + " " + L("Rien ici ne change ton score, ta série ni tes statistiques."))
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                        .padding(.horizontal, 4)
                    ForEach(Campaign.main, id: \.self) { c in
                        ChapterRow(chapter: c, state: CampaignText.state(c, p, reason: c == firstClosed)).id(c)
                    }
                    Text(L("Maître"))
                        .font(.title3.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 4)
                        .padding(.top, 12)
                    Text(L("Facultatif, et ouvert dès le début : les techniques rares ou très difficiles. Une leçon et trois exercices chacune."))
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                        .padding(.horizontal, 4)
                    ForEach(Campaign.master, id: \.self) { ChapterRow(chapter: $0, state: CampaignText.state($0, p)) }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            // Loin dans le parcours, on arrive sur son chapitre.
            .onAppear { if let c = p.current, let n = c.number, n > 4 { scroll.scrollTo(c, anchor: .center) } }
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(L("Campagne"))
        .accessibilityIdentifier("campaignList")
    }
}

private struct ChapterRow: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    let chapter: Campaign.Chapter
    let state: String

    var body: some View {
        let p = model.campaign, open = p.isOpen(chapter), finished = p.isFinished(chapter)
        Button { router.path.append(.campaignChapter(chapter)) } label: {
            CardRow(accessibility: typeSize.isAccessibilitySize, spacing: 14) {
                badge(open: open, finished: finished)
                VStack(alignment: .leading, spacing: 3) {
                    Text(chapter.name).font(.headline).foregroundStyle(open ? .primary : Palette.secondaryText)
                    Text(state)
                        .font(.caption)
                        .foregroundStyle(finished ? Palette.success : Palette.secondaryText)
                        .monospacedDigit()
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if !typeSize.isAccessibilitySize { Image(systemName: "chevron.right").foregroundStyle(.tertiary) }
            }
            .card()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([chapter.isMaster ? nil : chapter.place, chapter.name, state].compactMap { $0 }.joined(separator: ". "))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("chapter-\(chapter.rawValue)")
    }

    private func badge(open: Bool, finished: Bool) -> some View {
        let tint = finished ? Palette.success : open ? Palette.accent : Palette.secondaryText
        return Group {
            if finished { Image(systemName: "checkmark") }
            else if !open { Image(systemName: "lock.fill") }
            else if let n = chapter.number { Text("\(n)").monospacedDigit() }
            else { Image(systemName: "star") }
        }
        .font(.title3.weight(.semibold))
        .frame(width: 44, height: 44)
        .background(tint.opacity(0.16), in: .rect(cornerRadius: 12))
        .foregroundStyle(tint)
    }
}
