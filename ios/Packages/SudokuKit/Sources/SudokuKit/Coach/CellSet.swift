/// Ensemble de cases (0…80) sur deux mots de 64 bits : les intersections de zones deviennent immédiates.
public struct CellSet: Hashable, Sendable {
    public var lo: UInt64
    public var hi: UInt64

    @inline(__always) public init(lo: UInt64 = 0, hi: UInt64 = 0) { self.lo = lo; self.hi = hi }

    public init(_ cells: [Int]) {
        self.init()
        for c in cells { insert(c) }
    }

    @inline(__always) public mutating func insert(_ c: Int) {
        if c < 64 { lo |= 1 << UInt64(c) } else { hi |= 1 << UInt64(c - 64) }
    }

    @inline(__always) public func contains(_ c: Int) -> Bool {
        c < 64 ? lo & (1 << UInt64(c)) != 0 : hi & (1 << UInt64(c - 64)) != 0
    }

    @inline(__always) public var isEmpty: Bool { lo | hi == 0 }
    @inline(__always) public var count: Int { lo.nonzeroBitCount + hi.nonzeroBitCount }
    /// Plus petite case de l'ensemble (qui ne doit pas être vide).
    @inline(__always) public var first: Int { lo != 0 ? lo.trailingZeroBitCount : 64 + hi.trailingZeroBitCount }

    @inline(__always) public static func & (a: CellSet, b: CellSet) -> CellSet { CellSet(lo: a.lo & b.lo, hi: a.hi & b.hi) }
    @inline(__always) public static func | (a: CellSet, b: CellSet) -> CellSet { CellSet(lo: a.lo | b.lo, hi: a.hi | b.hi) }
    @inline(__always) public static func - (a: CellSet, b: CellSet) -> CellSet { CellSet(lo: a.lo & ~b.lo, hi: a.hi & ~b.hi) }
    @inline(__always) public func isSubset(of b: CellSet) -> Bool { (self - b).isEmpty }

    /// Les cases, dans l'ordre croissant.
    public var cells: [Int] {
        var out: [Int] = []
        out.reserveCapacity(count)
        var m = lo
        while m != 0 { out.append(m.trailingZeroBitCount); m &= m - 1 }
        m = hi
        while m != 0 { out.append(64 + m.trailingZeroBitCount); m &= m - 1 }
        return out
    }

    public static let all = CellSet(lo: .max, hi: (1 << 17) - 1)
    /// Les 27 unités, comme `Sudoku.units`.
    public static let units: [CellSet] = Sudoku.units.map { CellSet($0) }
    /// Les 20 cases vues par chaque case.
    public static let peers: [CellSet] = Sudoku.peers.map { CellSet($0) }

    /// Les cases qui voient toutes celles de l'ensemble.
    public var seenByAll: CellSet {
        var out = CellSet.all
        for c in cells { out = out & CellSet.peers[c] }
        return out
    }

    /// Les unités qui contiennent tout l'ensemble.
    public var commonUnits: [Int] {
        guard !isEmpty else { return [] }
        return Sudoku.unitsOfCell[first].filter { isSubset(of: CellSet.units[$0]) }
    }
}
