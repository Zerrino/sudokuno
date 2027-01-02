import SudokuKit
import SwiftUI

/// Un chapitre : ses techniques et leur étape, les exercices mélangés, la grille entière, et un bouton qui mène à la suite.
struct ChapterView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    let chapter: Campaign.Chapter

    var body: some View {
        let p = model.campaign, open = p.isOpen(chapter)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header(p, open: open)
                card {
                    ForEach(Array(chapter.tactics.enumerated()), id: \.element) { i, t in
                        if i > 0 { Divider() }
                        row(t.name, CampaignText.stage(t, p), done: p.isAcquired(t), open: open, id: "tactic-\(t.rawValue)") { router.path.append(.campaignLesson(t)) }
                    }
                }
                if !chapter.isMaster {
                    Text(L("Fin du chapitre")).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader).padding(.horizontal, 4)
                    card {
                        row(L("Exercices mélangés"), L("Sans le nom de la technique : %1$@ sur %2$@", "\(p.mixedDone(chapter))", "\(chapter.mixedCount)"),
                            done: p.mixedDone(chapter) >= chapter.mixedCount, open: open, id: "chapterMixed") { router.path.append(.campaignExercise(.mixed(chapter))) }
                        Divider()
                        row(L("Grille entière"), gridState(p), done: p.gridsDone(chapter) >= chapter.gridCount, open: open, id: "chapterGrid") { router.path.append(.campaignGrid(chapter)) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .safeAreaBar(edge: .bottom) { mainAction(p, open: open) }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(chapter.place)
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Haut de page

    @ViewBuilder
    private func header(_ p: CampaignProgress, open: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(chapter.name).font(.title2.weight(.bold)).foregroundStyle(Color.primary).accessibilityAddTraits(.isHeader).accessibilityIdentifier("chapterName")
            if !open {
                Label(CampaignText.closed(chapter), systemImage: "lock.fill").accessibilityIdentifier("chapterClosed")
            } else if p.isFinished(chapter) {
                Label(L("Fini"), systemImage: "checkmark.circle.fill").foregroundStyle(Palette.success)
            } else if chapter.isMaster {
                Text(L("Facultatif. Pour chaque technique : la leçon, puis %@ exercices seul.", "\(chapter.soloCount)"))
            } else {
                Text(L("Pour chaque technique : la leçon, %1$@ exercices guidés, puis %2$@ seul.", "\(chapter.guidedCount)", "\(chapter.soloCount)"))
            }
        }
        .font(.subheadline)
        .foregroundStyle(Palette.secondaryText)
        .padding(.horizontal, 4)
        if open, !chapter.isMaster, p.mixedDone(chapter) < chapter.mixedCount, p.acquired(in: chapter) < chapter.tactics.count { known }
    }

    /// Sauter les leçons : les mélangés réussis ouvrent la suite.
    private var known: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(chapter.following == nil ? L("Tu connais ces techniques ? Essaie tout de suite les %@ exercices mélangés.", "\(chapter.mixedCount)")
                 : L("Tu connais ces techniques ? Réussis les %@ exercices mélangés : le chapitre suivant s'ouvre, sans passer par les leçons.", "\(chapter.mixedCount)"))
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            Button { router.path.append(.campaignExercise(.mixed(chapter))) } label: {
                Text(L("Je connais déjà")).font(.subheadline.weight(.semibold)).frame(minHeight: 32).padding(.horizontal, 6)
            }
            .buttonStyle(.glass)
            .accessibilityIdentifier("chapterKnown")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: - Lignes

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) { content() }.frame(maxWidth: .infinity, alignment: .leading).card()
    }

    private func row(_ title: String, _ state: String, done: Bool, open: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: done ? "checkmark.circle.fill" : open ? "circle" : "lock.fill")
                    .foregroundStyle(done ? Palette.success : Palette.secondaryText)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                    Text(state).font(.footnote).foregroundStyle(Palette.secondaryText).monospacedDigit().multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                if open { Image(systemName: "chevron.right").foregroundStyle(.tertiary).accessibilityHidden(true) }
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(!open)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }

    private func gridState(_ p: CampaignProgress) -> String {
        if let g = model.campaignGrid(chapter) { return L("En cours : %@ cases sur 81", "\(g.filled)") }
        return p.gridsDone(chapter) >= chapter.gridCount ? L("Finie") : L("Une vraie grille, avec les techniques vues jusqu'ici")
    }

    // MARK: - La suite

    private func mainAction(_ p: CampaignProgress, open: Bool) -> some View {
        Group {
            if !open, let c = p.current {
                // Le chapitre à finir pour avancer, même s'il y en a plusieurs avant celui-ci.
                BottomAction(L("Aller au chapitre %@", "\(c.number ?? 1)"), symbol: "chevron.right", id: "chapterNext") { router.replaceTop(.campaignChapter(c)) }
            } else {
                let next = p.next(in: chapter)
                if let route = next.route {
                    BottomAction(CampaignText.button(next), symbol: "chevron.right", id: "chapterNext") { router.path.append(route) }
                } else if case .open(let c) = p.after(in: chapter) {
                    BottomAction(CampaignText.button(.open(c)), symbol: "chevron.right", id: "chapterNext") { router.replaceTop(.campaignChapter(c)) }
                }
            }
        }
    }
}

/// La leçon : la fiche de la technique, et un bouton vers les exercices.
struct LessonView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    let tactic: Tactic

    var body: some View {
        let p = model.campaign
        TechniqueView(tactic: tactic, practice: (p.isAcquired(tactic) ? L("S'entraîner encore") : L("Passer aux exercices"), {
            model.updateCampaign { $0.readLesson(tactic) }
            router.replaceTop(.campaignExercise(.tactic(tactic)))
        }))
    }
}
