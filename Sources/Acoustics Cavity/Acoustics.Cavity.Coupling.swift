#if Galerkin
    public import Acoustics
    internal import Eigen
    internal import Galerkin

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
                count: Int
            ) throws(Acoustics.Cavity.Error) {
                let system = try System(air, walls: walls, openings: openings)
                guard count >= 0, count <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(Cardinal(UInt(count)))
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

    extension Acoustics.Cavity.Coupling: Hashable {}
    extension Acoustics.Cavity.Coupling: Sendable {}

    extension Acoustics.Cavity.Coupling: RandomAccessCollection {
        public var startIndex: Int { elements.startIndex }
        public var endIndex: Int { elements.endIndex }
        public subscript(position: Int) -> Mode { elements[position] }
    }

    extension Acoustics.Cavity.Coupling {
        /// How far each mode moves `vertex` along `direction`, a unit vector, per unit of its amplitude: the sum of its
        /// walls' modes' motions there, weighted by their shares. A vertex no wall covers does not move.
        ///
        /// Struck there along `direction`, each mode is a resonator of mass `mass / r²`.
        public func reach(at vertex: Int, along direction: Vector<3, Double>) -> [Double] {
            elements.map { mode in
                var sum = 0.0
                for (wall, shares) in zip(walls, mode.walls) {
                    for (share, wallMode) in zip(shares, wall.modes) where vertex < wallMode.displacement.count {
                        sum += share * wallMode.displacement[vertex].dot(direction)
                    }
                }
                return sum
            }
        }
    }
#endif
