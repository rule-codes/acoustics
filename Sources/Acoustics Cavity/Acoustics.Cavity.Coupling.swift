#if Cavity
    public import Acoustics
    public import Complex
    public import Galerkin
    public import Index
    internal import Eigen
    internal import Numeric

    extension Acoustics.Cavity {
        /// A cavity's air coupled to the walls that move and the openings it breathes through: the modes of a whole
        /// body, such as a guitar's or a lute's, computed once from the modes of its parts and kept as a value.
        ///
        /// The air's modes and each wall's modes in vacuo are the basis. Pressure on a wall drives its modes, and a
        /// wall's motion drives the air's: mode j's amplitude a, the pressure a × shape, obeys
        /// ä + ωⱼ² a = −(ρc² / Λⱼ) ∫ shape ü dS. The cavity's zero mode, a pressure the same everywhere, is a spring
        /// against the volume the walls and the openings push out, (ρc² / V)(Σ swept volume)²; each other mode adds the
        /// air's mass to the walls and its own resonance. The coupled problem is symmetric: K x = ω² M x with
        ///
        ///     K = [Kʷ + K⁰   0 ]     M = [Mʷ + D Dᵀ   D]
        ///         [0         Ω²]         [Dᵀ          I]
        ///
        /// over the walls' and openings' amplitudes and the other air modes' scaled amplitudes, where
        /// Dₖⱼ = ∫ φₖ ψⱼ dS √(ρc² / Λⱼ) / ωⱼ.
        public struct Coupling {
            /// The air's modes the coupling is built on.
            public let air: Acoustics.Cavity.Modes
            /// The walls that move.
            public let walls: [Wall]
            /// The openings.
            public let openings: [Opening]
            /// The coupled modes, lowest first.
            public let elements: [Mode]

            /// The `count` lowest modes of `air` coupled to `walls` and `openings`.
            ///
            /// The more air and wall modes go in, the closer the low coupled modes come to the body's; the highest
            /// coupled modes are only as good as the basis allows.
            public init(
                _ air: Acoustics.Cavity.Modes,
                walls: [Wall],
                openings: [Opening] = [],
                count: Cardinal
            ) throws(Acoustics.Cavity.Error) {
                let system = try System(air, walls: walls, openings: openings)
                guard Int(clamping: count) <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(count)
                } catch {
                    throw .eigen(error)
                }
                self.air = air
                self.walls = walls
                self.openings = openings
                self.elements = pairs.map { system.mode($0) }
            }
        }
    }

    extension Acoustics.Cavity.Coupling {
        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: Coupling.init($0, walls: $1, count: Cardinal(UInt($2)))")
        public init(_ air: Acoustics.Cavity.Modes, walls: [Acoustics.Cavity.Wall], count: Int) throws(Acoustics.Cavity.Error) {
            guard count >= 0 else { throw .count }
            try self.init(air, walls: walls, count: Cardinal(UInt(count)))
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: Coupling.init($0, walls: $1, openings: $2, count: Cardinal(UInt($3)))")
        public init(
            _ air: Acoustics.Cavity.Modes,
            walls: [Acoustics.Cavity.Wall],
            openings: [Acoustics.Cavity.Opening],
            count: Int
        ) throws(Acoustics.Cavity.Error) {
            guard count >= 0 else { throw .count }
            try self.init(air, walls: walls, openings: openings, count: Cardinal(UInt(count)))
        }
    }

    extension Acoustics.Cavity.Coupling: Hashable {}
    extension Acoustics.Cavity.Coupling: Sendable {}

    extension Acoustics.Cavity.Coupling: RandomAccessCollection {
        public typealias Index = Index::Index<Acoustics.Cavity.Coupling.Mode>

        public var startIndex: Index { Index(_unchecked: .zero) }
        public var endIndex: Index { Index(_unchecked: Ordinal(UInt(elements.count))) }
        public var count: Int { elements.count }

        public func index(after position: Index) -> Index {
            Index(_unchecked: Ordinal(UInt(Int(bitPattern: position.underlying) + 1)))
        }

        public func index(before position: Index) -> Index {
            Index(_unchecked: Ordinal(UInt(Int(bitPattern: position.underlying) - 1)))
        }

        public subscript(position: Index) -> Acoustics.Cavity.Coupling.Mode { elements[Int(bitPattern: position.underlying)] }
    }

    extension Acoustics.Cavity.Coupling {
        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: [Index(_unchecked: Ordinal(UInt($0)))]")
        public subscript(position: Int) -> Acoustics.Cavity.Coupling.Mode { elements[position] }
    }

    extension Acoustics.Cavity.Coupling {
        /// How far each mode moves `vertex` along `direction`, a unit vector, per unit of its amplitude: the sum of its
        /// walls' modes' motions there, weighted by their shares. A vertex no wall covers does not move.
        ///
        /// Struck there along `direction`, each mode is a resonator of mass `mass / r²`.
        public func reach(at vertex: Index::Index<Point<3, Double>>, along direction: Vector<3, Double>) -> [Double] {
            let vertex = Int(bitPattern: vertex.underlying)
            return elements.map { mode in
                var sum = 0.0
                for (wall, shares) in zip(walls, mode.walls) {
                    for (share, wallMode) in zip(shares, wall.modes) where vertex < wallMode.displacement.count {
                        sum += share * wallMode.displacement[vertex].dot(direction)
                    }
                }
                return sum
            }
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: reach(at: Index(_unchecked: Ordinal(UInt($0))), along: $1)")
        public func reach(at vertex: Int, along direction: Vector<3, Double>) -> [Double] {
            reach(at: Index::Index(_unchecked: Ordinal(UInt(vertex))), along: direction)
        }
    }

    extension Acoustics.Cavity.Coupling {
        /// What each mode sends far away toward `direction`, a unit vector in the cavity's frame, as a volume: the
        /// volume a simple source at the origin would push out to send the same.
        ///
        /// Every part of the walls is a simple source of its own outward motion, and each opening's plug one at its
        /// centre, each phased by where it is: V(û) = Σ ∫ (u · n) e^{−ik û·y} dS + Σ S x e^{−ik û·c}, with
        /// k = ω / c at the mode's own frequency and time going as e^{−iωt}. Moving with acceleration ä per unit of
        /// its amplitude, the mode sends ρ V(û) ä / (4π r) at a distance r far away, less the delay r / c.
        ///
        /// At low frequency V(û) is the mode's `volume`, the simple source the coupling's radiation loss is taken from.
        /// The pressure the air puts back on the walls, which a boundary-element solve adds, is left out: a large flat
        /// part well above its coincidence sends twice as much as it gives here (Rayleigh's baffled board).
        public func radiated(
            toward direction: Vector<3, Double>
        ) -> [Space::Space.Volume<Space.Physical>.Value<Complex.Number<Double>>] {
            let points = air.cavity.vertices
            let speed = air.air.speed.underlying
            let square = Galerkin.Reference.Quadrilateral.quadrature(degree: 5, Double.self)
            let triangle = Galerkin.Reference.Triangle.quadrature(degree: 4, Double.self)
            let squareShapes = square.points.map { Galerkin.Reference.Quadrilateral.shape(at: $0) }
            let triangleShapes = triangle.points.map { Galerkin.Reference.Triangle.shape(at: $0) }
            typealias Sample = (along: Double, area: Vector<3, Double>, values: [Double])
            let samples: [[[Sample]]] = walls.map { wall in
                wall.faces.map { face in
                    let shapes = face.count == 4 ? squareShapes : triangleShapes
                    let weights = face.count == 4 ? square.weights : triangle.weights
                    let corners = face.map { points[$0] }
                    return zip(shapes, weights).map { shape, weight in
                        var place = Vector<3, Double>.zero
                        for (value, corner) in zip(shape.values, corners) { place += corner.coordinates.scaled(by: value) }
                        let area = Galerkin.Jacobian.Surface(shape, corners: corners).normal.scaled(by: weight)
                        return (place.dot(direction), area, shape.values)
                    }
                }
            }
            return elements.map { mode in
                let k = 2 * Double.pi * mode.frequency.underlying / speed
                var real = 0.0
                var imaginary = 0.0
                for (index, wall) in walls.enumerated() {
                    var motion: [Int: Vector<3, Double>] = [:]
                    for face in wall.faces {
                        for vertex in face where motion[vertex] == nil {
                            var sum = Vector<3, Double>.zero
                            for (share, wallMode) in zip(mode.walls[index], wall.modes) where share != 0 {
                                sum += wallMode.displacement[vertex].scaled(by: share)
                            }
                            motion[vertex] = sum
                        }
                    }
                    for (face, points) in zip(wall.faces, samples[index]) {
                        for sample in points {
                            var moved = Vector<3, Double>.zero
                            for (value, vertex) in zip(sample.values, face) {
                                moved += (motion[vertex] ?? .zero).scaled(by: value)
                            }
                            let pushed = moved.dot(sample.area)
                            let phase = -k * sample.along
                            real += pushed * Double.math.cos(phase)
                            imaginary += pushed * Double.math.sin(phase)
                        }
                    }
                }
                for (opening, plug) in zip(openings, mode.openings) {
                    let pushed = opening.area.underlying * plug
                    let phase = -k * opening.centre.coordinates.dot(direction)
                    real += pushed * Double.math.cos(phase)
                    imaginary += pushed * Double.math.sin(phase)
                }
                return Space::Space.Volume<Space.Physical>.amount(Complex.Number(real, imaginary))
            }
        }
    }
#endif
