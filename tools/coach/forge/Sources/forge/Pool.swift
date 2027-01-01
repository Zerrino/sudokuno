import Foundation
import SudokuKit

/// Un exercice trouvé, avec ce qui sert à choisir les plus variés.
struct Found {
    let exercise: PracticeExercise
    /// h : tirage au hasard, c : construction dédiée, v : voisine d'une autre grille, g : graine publiée.
    let origin: String
    /// La grille de départ du travail : deux voisines de la même graine ont la même famille.
    let family: String
    /// Solution à transformation près.
    let solution: String
    /// Forme du motif : phrases et taille, sans les places.
    let form: String
    /// Blocs touchés (9 bits).
    let boxes: Int

    var weight: Int { exercise.candidates.reduce(0) { $0 + $1.nonzeroBitCount } }
    /// 0 : le Coach la joue ici (ou rien de plus simple ne reste) ; 1 : elle existe seulement ; 2 : plus simple disponible.
    var tier: Int { exercise.usage != .present ? 0 : exercise.simpler == nil ? 1 : 2 }

    /// Pour garder les meilleurs : le rang, puis, si un coup plus simple est disponible, le plus avancé dans l'ordre du Coach.
    var flaw: Int { Self.flaw(tier, exercise.simpler) }
    static func flaw(_ tier: Int, _ simpler: Tactic?) -> Int { tier < 2 ? tier : 2 + Tactic.searchOrder.count - (simpler?.searchRank ?? 0) }

    var text: String { [exercise.line(origin: origin), family, solution, form, "\(boxes)"].joined(separator: "|") }

    init?(tactic: Tactic, text: String) {
        let p = text.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        guard p.count == 5, let e = PracticeExercise(tactic: tactic, line: p[0]), let b = Int(p[4]) else { return nil }
        exercise = e
        origin = String(p[0].split(separator: ";", omittingEmptySubsequences: false)[2])
        family = p[1]; solution = p[2]; form = p[3]; boxes = b
    }

    init(_ e: PracticeExercise, _ step: CoachStep, origin: String, family: String, solution: String) {
        exercise = e
        self.origin = origin
        self.family = family
        self.solution = solution
        let o = step.overview
        let words = step.beats.filter { $0.role == .look }.flatMap { $0.lines.map(\.key) }.joined(separator: "/")
        let size = [o.cells.count, o.otherCells.count, step.links.count, step.branches.count, step.isRing ? 1 : 0, step.placements.count]
        form = Canon.hash("\(words)\(size)".utf8)
        let cells = o.cells + o.otherCells + (o.on + o.off).map(\.cell) + step.placements.map(\.cell)
        boxes = cells.reduce(0) { $0 | 1 << Sudoku.box($1) }
    }
}

/// Tout ce qui a été trouvé, un fichier par technique. Relancer l'outil reprend ce dossier.
struct Pool {
    static let cap = 200
    /// Exercices d'une même solution.
    static let perSolution = 3
    let folder: URL
    private(set) var items: [Tactic: [Found]] = [:]
    private var dirty = Set<Tactic>()

    init(_ path: String) {
        folder = URL(fileURLWithPath: path)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for t in Tactic.allCases {
            let text = (try? String(contentsOf: folder.appending(path: t.rawValue + ".txt"), encoding: .utf8)) ?? ""
            items[t] = text.split(separator: "\n").map { line in
                guard let f = Found(tactic: t, text: String(line)) else { fatalError("ligne illisible : \(t) \(line)") }
                return f
            }
        }
    }

    mutating func save() {
        for t in Tactic.allCases where dirty.contains(t) {
            try! (items[t]!.map(\.text).joined(separator: "\n") + "\n").write(to: folder.appending(path: t.rawValue + ".txt"), atomically: true, encoding: .utf8)
        }
        dirty = []
    }

    /// Inutile de calculer la suite : la réserve est pleine de coups au moins aussi bons.
    func wants(_ t: Tactic, flaw: Int) -> Bool {
        let list = items[t]!
        return list.count < Self.cap || list.contains { $0.flaw > flaw }
    }

    @discardableResult mutating func offer(_ f: Found) -> Bool {
        let t = f.exercise.tactic
        var list = items[t]!
        if list.contains(where: { $0.exercise.givens == f.exercise.givens }) { return false }
        let same = list.indices.filter { list[$0].solution == f.solution }
        if same.count >= Self.perSolution {
            guard let worst = same.max(by: { list[$0].flaw < list[$1].flaw }), list[worst].flaw > f.flaw else { return false }
            list[worst] = f
        } else if list.count >= Self.cap {
            guard let worst = list.indices.max(by: { list[$0].flaw < list[$1].flaw }), list[worst].flaw > f.flaw else { return false }
            list[worst] = f
        } else { list.append(f) }
        items[t] = list
        dirty.insert(t)
        return true
    }

    /// Solutions différentes dont le coup est au moins de ce rang.
    func solutions(_ t: Tactic, tier: Int) -> Int { Set(items[t]!.filter { $0.tier <= tier }.map(\.solution)).count }
}
