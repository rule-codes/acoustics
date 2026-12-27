#if String
    internal import Standard_Library_Extensions

    extension Acoustics.String {
        @usableFromInline
        struct Line: Sendable {
            @usableFromInline var now: [Double]
            @usableFromInline var before: [Double]
            @usableFromInline var ahead: [Double]
            @usableFromInline var bend: [Double]
            @usableFromInline var bent: [Double]
            @usableFromInline var kept: [Double]

            @usableFromInline
            init(_ points: Int, memory parts: Int = 0) {
                now = [Double](repeating: 0, count: Swift.max(points, 0))
                before = now
                ahead = now
                bend = now
                bent = now
                let (size, overflow) = now.count.multipliedReportingOverflow(by: Swift.max(parts, 0))
                kept = [Double](repeating: 0, count: overflow ? 0 : Swift.max(size, 0))
            }
        }
    }

    extension Acoustics.String.Line {
        @usableFromInline
        mutating func coast(
            wave: Double,
            stiff: Double,
            rise: Double,
            steady: Double,
            steep: Double,
            pulls: [Double] = []
        ) {
            let points = now.count
            var bending: [Double] = []
            swap(&bending, &self.bend)
            do {
                let now = self.now.span
                var bend = bending.mutableSpan
                var index = 1
                while index + 1 < now.count, index < bend.count {
                    bend[index] = now[index + 1] - 2 * now[index] + now[index - 1]
                    index += 1
                }
            }
            swap(&bending, &self.bend)
            var going: [Double] = []
            swap(&going, &self.ahead)
            defer { swap(&going, &self.ahead) }
            let now = self.now.span
            let before = self.before.span
            let bend = self.bend.span
            let bent = self.bent.span
            var kept = self.kept[...]
            let pulls = pulls.span
            var ahead = going.mutableSpan
            let parts = pulls.count
            let shared = 1 + steady
            let kept0 = 1 - steady
            var index = 1
            while index + 1 < bend.count, index < now.count, index < before.count, index < bent.count, index < ahead.count {
                let curve = bend[index]
                let sharp = bend[index - 1] - 2 * curve + bend[index + 1]
                ahead[index] =
                    (2 * now[index] - kept0 * before[index] + wave * curve - stiff * sharp + rise * (curve - bent[index]))
                    / shared
                index += 1
            }
            var part = 0
            while part < parts {
                let pull = pulls[part]
                let slice = kept.prefix(points)
                kept = kept.dropFirst(slice.count)
                let row = slice.span
                index = 1
                while index + 1 < row.count, index < bend.count, index < ahead.count {
                    let remembered = row[index + 1] - 2 * row[index] + row[index - 1]
                    ahead[index] += pull * (bend[index] - remembered) / shared
                    index += 1
                }
                part += 1
            }
            guard steep != 0 else { return }
            index = 1
            while index + 1 < bend.count, index + 1 < bent.count, index < ahead.count {
                let sharp = bend[index - 1] - 2 * bend[index] + bend[index + 1]
                let sharpened = bent[index - 1] - 2 * bent[index] + bent[index + 1]
                ahead[index] -= steep * (sharp - sharpened) / shared
                index += 1
            }
        }

        @usableFromInline
        mutating func turn(end: Double, follows: [Double] = []) {
            if !ahead.isEmpty { ahead[ahead.endIndex - 1] = end }
            swap(&before, &now)
            swap(&now, &ahead)
            swap(&bent, &bend)
            guard !follows.isEmpty else { return }
            let points = now.count
            var keeping: [Double] = []
            swap(&keeping, &kept)
            defer { swap(&keeping, &kept) }
            let now = self.now.span
            var kept = keeping.mutableSpan
            var slot = 0
            for follow in follows {
                var index = 0
                while index < points, index < now.count, slot < kept.count {
                    kept[slot] = kept[slot].interpolated(to: now[index], at: follow)
                    index += 1
                    slot += 1
                }
            }
        }
    }
#endif
