import Foundation

/// Un fichier de grilles préparées à l'avance (`tools/coach/niveaux`), lu tel quel par iOS et Android.
///
/// Format 1, entiers en gros-boutiste :
/// - 4 octets `SKNB`, puis 1 octet chacun : format, édition, `PuzzleRating.version` de la fabrication, nombre de sections ;
/// - par section : 1 octet de niveau (1 à 6 ; 0 = niveaux mélangés), 2 octets de nombre de grilles ;
/// - toutes les grilles, section après section : 1 octet de note (en dixièmes), puis les mêmes bits qu'un code `SKN1-C-…`
///   (81 bits de présence, 4 bits par chiffre donné), complétés par des zéros jusqu'à l'octet ;
/// - 4 octets : somme FNV-1a 32 bits de tout ce qui précède.
///
/// La solution n'y est pas : elle se recalcule. Les grilles ne sont décodées qu'à la demande.
public struct PuzzleFile: Sendable {
    public struct Section: Sendable {
        public let level: Int
        /// Place de chaque grille dans `bytes`.
        public let starts: [Int]
    }

    static let magic: [UInt8] = Array("SKNB".utf8)
    static let format: UInt8 = 1

    let bytes: [UInt8]
    public let edition: Int
    public let ratingVersion: Int
    public let sections: [Section]

    /// `nil` : fichier abîmé, ou d'un format inconnu.
    public init?(_ bytes: [UInt8]) {
        guard bytes.count >= 12, Array(bytes[0..<4]) == Self.magic, bytes[4] == Self.format else { return nil }
        let end = bytes.count - 4
        let sum = bytes[end...].reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
        guard Self.checksum(bytes[0..<end]) == sum else { return nil }
        var pos = 8 + 3 * Int(bytes[7])
        guard pos <= end else { return nil }
        var sections: [Section] = []
        for k in 0..<Int(bytes[7]) {
            let h = 8 + 3 * k
            var starts: [Int] = []
            for _ in 0..<(Int(bytes[h + 1]) << 8 | Int(bytes[h + 2])) {
                guard pos + 12 <= end else { return nil }
                starts.append(pos)
                // Les 81 premiers bits disent combien de chiffres suivent.
                let clues = bytes[(pos + 1)..<(pos + 11)].reduce(0) { $0 + $1.nonzeroBitCount } + Int(bytes[pos + 11] >> 7)
                pos += 1 + (81 + 4 * clues + 7) / 8
            }
            sections.append(Section(level: Int(bytes[h]), starts: starts))
        }
        guard pos == end else { return nil }
        self.bytes = bytes
        edition = Int(bytes[5])
        ratingVersion = Int(bytes[6])
        self.sections = sections
    }

    public func puzzle(at start: Int) -> (givens: Grid, tenths: Int) {
        func bit(_ k: Int) -> UInt8 { bytes[start + 1 + k / 8] >> UInt8(7 - k % 8) & 1 }
        var grid = Grid(), pos = 81
        for c in 0..<81 where bit(c) == 1 {
            grid[c] = (bit(pos) << 3 | bit(pos + 1) << 2 | bit(pos + 2) << 1 | bit(pos + 3)) + 1
            pos += 4
        }
        return (grid, Int(bytes[start]))
    }

    /// Écriture, pour l'outil de fabrication et les tests.
    public static func encode(edition: Int, sections: [(level: Int, puzzles: [(givens: Grid, tenths: Int)])]) -> [UInt8] {
        var out = magic + [format, UInt8(edition), UInt8(PuzzleRating.version), UInt8(sections.count)]
        for s in sections { out += [UInt8(s.level), UInt8(s.puzzles.count >> 8), UInt8(s.puzzles.count & 255)] }
        for p in sections.flatMap(\.puzzles) {
            out.append(UInt8(p.tenths))
            let bits = PuzzleCode.bits(of: p.givens)
            for i in stride(from: 0, to: bits.count, by: 8) {
                out.append((0..<8).reduce(UInt8(0)) { $0 << 1 | (i + $1 < bits.count && bits[i + $1] ? 1 : 0) })
            }
        }
        let sum = checksum(out[...])
        return out + [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: sum >> UInt32($0)) }
    }

    static func checksum(_ bytes: ArraySlice<UInt8>) -> UInt32 {
        bytes.reduce(0x811C_9DC5) { ($0 ^ UInt32($1)) &* 0x0100_0193 }
    }

    /// Un fichier livré dans le paquet. Son absence est une erreur de fabrication de l'app, pas un cas à gérer.
    static func bundled(_ name: String) -> PuzzleFile {
        guard let url = Bundle.module.url(forResource: name, withExtension: "bin"), let data = try? Data(contentsOf: url),
              let file = PuzzleFile([UInt8](data))
        else { fatalError("Ressource \(name).bin absente ou abîmée") }
        return file
    }
}

/// Les grilles des niveaux 1 à 5, préparées et vérifiées à l'avance. Légende n'y est pas : voir `Legends`.
/// Rien ici n'appelle le générateur figé. Kotlin : mêmes tirages, vérifiés par `tools/puzzle-bank-corpus.txt`.
public struct PuzzleBank: Sendable {
    /// Lue au premier usage. À appeler hors du thread principal.
    public static let shared = PuzzleBank(file: .bundled("puzzle-bank"))

    let file: PuzzleFile

    /// Une nouvelle partie.
    public struct Draw: Sendable {
        /// À ajouter aux identifiants déjà donnés, dès que la partie commence.
        public let id: Int
        public let puzzle: Puzzle
        /// Toutes les grilles du niveau avaient été données : on recommence. Retirer d'abord les identifiants de ce niveau
        /// (`PuzzleBank.level(of:)`), puis ajouter `id`.
        public let restarted: Bool
    }

    public func count(_ level: Level) -> Int { section(level)?.starts.count ?? 0 }

    /// Tire une grille du niveau parmi celles qui ne sont pas dans `given`, et la présente autrement (`PuzzleVariant`).
    /// Même graine et même ensemble : même grille. `nil` : Légende.
    public func draw(_ level: Level, given: Set<Int>, seed: UInt64) -> Draw? {
        guard let section = section(level), !section.starts.isEmpty else { return nil }
        let all = section.starts.indices
        let free = all.filter { !given.contains(id(level, $0)) }
        var rng = SeededRandom(seed: seed)
        let rank = free.isEmpty ? rng.next(below: all.count) : free[rng.next(below: free.count)]
        let base = file.puzzle(at: section.starts[rank])
        let givens = PuzzleVariant(rng: &rng).apply(base.givens)
        let puzzle = Puzzle(code: .bank(givens, tenths: base.tenths), level: level, givens: givens, solution: Solver.solve(givens)!)
        return Draw(id: id(level, rank), puzzle: puzzle, restarted: free.isEmpty)
    }

    /// Le niveau d'un identifiant, toutes éditions confondues. `nil` : identifiant inconnu.
    public static func level(of id: Int) -> Level? { id < 0 ? nil : Level(rawValue: id / 10_000 % 10 - 1) }

    /// Édition, niveau, rang. Une grille garde son identifiant tant que l'édition du fichier ne change pas.
    func id(_ level: Level, _ rank: Int) -> Int { file.edition * 100_000 + (level.rawValue + 1) * 10_000 + rank }

    private func section(_ level: Level) -> PuzzleFile.Section? { file.sections.first { $0.level == level.rawValue + 1 } }
}

/// La grille du jour, à partir d'une date de bascule : une liste FIGÉE de 216 semaines, du lundi au dimanche, aux niveaux de
/// `DailySchedule`, dont aucune grille n'est dans `PuzzleBank`. Ne jamais modifier `daily-puzzles.bin` une fois la date passée.
public enum DailyList {
    /// Premier jour de la liste. `nil` : pas encore décidé, tout passe par le chemin d'origine (`DailySchedule.seed`).
    /// Même valeur sur iOS et Android. Une fois publiée, ne plus jamais la changer.
    public static let firstDay: DayStamp? = nil

    static let file = PuzzleFile.bundled("daily-puzzles")

    /// La grille de ce jour, ou `nil` avant la bascule.
    ///
    /// La liste commence au lundi de la semaine de bascule : au moins 1 506 jours sans répétition, quel que soit le jour choisi.
    /// Ensuite, elle recommence au début, chaque grille présentée autrement selon le jour (`PuzzleVariant`) : même note, même
    /// niveau pour ce jour de la semaine, et la règle ne s'arrête jamais.
    static func puzzle(for day: DayStamp, firstDay: DayStamp? = DailyList.firstDay) -> (givens: Grid, tenths: Int)? {
        guard let firstDay, day >= firstDay else { return nil }
        let starts = file.sections[0].starts
        let offset = day.dayNumber - (firstDay.dayNumber - firstDay.weekday)
        let base = file.puzzle(at: starts[offset % starts.count])
        guard offset >= starts.count else { return base }
        var rng = SeededRandom(seed: DailySchedule.seed(for: day))
        return (PuzzleVariant(rng: &rng).apply(base.givens), base.tenths)
    }
}
