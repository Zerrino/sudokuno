import SudokuKit

/// Solveur de l'outil, écrit à part de celui de l'app : singletons nus et cachés, puis essais. Compte et rend les solutions.
struct Fast {
    private static let peers = Sudoku.peers, units = Sudoku.units
    private(set) var found: [[UInt8]] = []
    private var limit = 2
    private var nodes = 0
    /// Recherche coupée : on ne sait pas.
    private(set) var gaveUp = false
    private var order: SeededRandom?

    static func solutions(_ cells: [UInt8], limit: Int = 2, shuffled: SeededRandom? = nil) -> Fast {
        var f = Fast()
        f.limit = limit
        f.order = shuffled
        var m = [UInt16](repeating: 0x1FF, count: 81)
        for c in 0..<81 where cells[c] != 0 {
            guard f.place(&m, c, Sudoku.bit(cells[c])) else { return f }
        }
        f.search(m)
        return f
    }

    static func isUnique(_ cells: [UInt8]) -> Bool {
        let f = solutions(cells)
        return f.found.count == 1 && !f.gaveUp
    }

    /// Case fixée : bit 15 levé.
    private func place(_ m: inout [UInt16], _ c: Int, _ b: UInt16) -> Bool {
        if m[c] & 0x8000 != 0 { return m[c] & 0x1FF == b }
        guard m[c] & b != 0 else { return false }
        m[c] = b | 0x8000
        for p in Self.peers[c] {
            if m[p] & 0x8000 != 0 { if m[p] & b != 0 { return false } } else {
                m[p] &= ~b
                if m[p] == 0 { return false }
            }
        }
        return true
    }

    private func settle(_ m: inout [UInt16]) -> Bool {
        var moved = true
        while moved {
            moved = false
            for c in 0..<81 where m[c].nonzeroBitCount == 1 { guard place(&m, c, m[c]) else { return false }; moved = true }
            for u in Self.units {
                var once: UInt16 = 0, twice: UInt16 = 0
                for c in u { let x = m[c] & 0x1FF; twice |= once & x; once |= x }
                guard once == 0x1FF else { return false }
                var hidden = once & ~twice
                if hidden != 0 { for c in u where m[c] & 0x8000 == 0 && m[c] & hidden != 0 {
                    let b = m[c] & hidden
                    guard b.nonzeroBitCount == 1, place(&m, c, b) else { return false }
                    hidden &= ~b
                    moved = true
                } }
            }
        }
        return true
    }

    private mutating func search(_ start: [UInt16]) {
        nodes += 1
        if nodes > 200_000 { gaveUp = true; return }
        var m = start
        guard settle(&m) else { return }
        var best = -1, n = 10
        for c in 0..<81 where m[c] & 0x8000 == 0 { let k = m[c].nonzeroBitCount; if k < n { best = c; n = k; if k == 2 { break } } }
        if best < 0 { found.append(m.map { UInt8(($0 & 0x1FF).trailingZeroBitCount + 1) }); return }
        var digits = Sudoku.digits(m[best])
        if order != nil { order!.shuffle(&digits) }
        for d in digits {
            var next = m
            if place(&next, best, Sudoku.bit(d)) { search(next) }
            if found.count >= limit || gaveUp { return }
        }
    }
}

/// Une solution à transformation près (chiffres, bandes, lignes, colonnes, transposition) : la plus petite de ses écritures, condensée.
/// Deux solutions de même clé se transforment l'une en l'autre.
enum Canon {
    private static let columnOrders: [[Int]] = {
        let p = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
        var out: [[Int]] = []
        for s in p { for a in p { for b in p { for c in p { out.append(a.map { s[0] * 3 + $0 } + b.map { s[1] * 3 + $0 } + c.map { s[2] * 3 + $0 }) } } } }
        return out
    }()

    static func form(_ g: [UInt8]) -> [UInt8] {
        var best: [UInt8] = []
        for turned in [false, true] {
            let v = turned ? (0..<81).map { g[$0 % 9 * 9 + $0 / 9] } : g
            for first in 0..<9 {
                let band = first / 3, others = (0..<3).map { band * 3 + $0 }.filter { $0 != first }
                for cols in columnOrders {
                    var map = [UInt8](repeating: 0, count: 10)
                    for i in 0..<9 { map[Int(v[first * 9 + cols[i]])] = UInt8(i + 1) }
                    func at(_ r: Int, _ i: Int) -> UInt8 { map[Int(v[r * 9 + cols[i]])] }
                    let (a, b) = at(others[0], 0) < at(others[1], 0) ? (others[0], others[1]) : (others[1], others[0])
                    if !best.isEmpty {
                        var k = 0
                        while k < 9, at(a, k) == best[9 + k] { k += 1 }
                        if k < 9, at(a, k) > best[9 + k] { continue }
                    }
                    var bands = (0..<3).filter { $0 != band }.map { x in (0..<3).map { x * 3 + $0 }.sorted { at($0, 0) < at($1, 0) } }
                    bands.sort { at($0[0], 0) < at($1[0], 0) }
                    let whole = ([first, a, b] + bands[0] + bands[1]).flatMap { r in (0..<9).map { at(r, $0) } }
                    if best.isEmpty || whole.lexicographicallyPrecedes(best) { best = whole }
                }
            }
        }
        return best
    }

    static func key(_ g: [UInt8]) -> String { hash(form(g)) }

    static func hash(_ bytes: some Sequence<UInt8>) -> String {
        var h: UInt64 = 0xcbf29ce484222325
        for b in bytes { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return String(h, radix: 16)
    }
}
