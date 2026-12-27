#if Fracture
    public import Acoustics_Plate
    internal import Numeric
    internal import Standard_Library_Extensions
    internal import Threefry

    extension Acoustics.Fracture {
        public struct Pane: Hashable, Sendable {
            public var material: Material
            public var width: Space::Space.Length<Space.Physical, Double>
            public var height: Space::Space.Length<Space.Physical, Double>
            public var thickness: Space::Space.Length<Space.Physical, Double>
            public var elevation: Space::Space.Length<Space.Physical, Double>

            @inlinable
            public init(
                material: Material = .glass,
                width: Space::Space.Length<Space.Physical, Double>,
                height: Space::Space.Length<Space.Physical, Double>,
                thickness: Space::Space.Length<Space.Physical, Double>,
                elevation: Space::Space.Length<Space.Physical, Double>
            ) {
                self.material = material
                self.width = width
                self.height = height
                self.thickness = thickness
                self.elevation = elevation
            }
        }
    }

    extension Acoustics.Fracture.Pane {
        public func shatter(
            x: Space::Space.Length<Space.Physical, Double>,
            y: Space::Space.Length<Space.Physical, Double>,
            rate: Double,
            floor: Acoustics.Fracture.Floor = .douglasFir,
            air: Acoustics.Air = .room,
            seed: UInt64 = 0
        ) throws(Acoustics.Fracture.Error) -> Acoustics.Fracture.Shatter {
            let total = width.underlying * height.underlying
            let size = material.fragment(rate: rate).underlying
            let mean = size * size
            guard mean > 0 else { throw .rate }
            guard total != .infinity else { throw .size }
            let draws = Threefry.Draws(key: Threefry.Key(seed: seed), item: 0, stream: 0x7368_6172)
            var areas: [Double] = []
            var filled = 0.0
            var index: UInt64 = 0
            while filled < total {
                let u = draws.unit(at: index, as: Double.self)
                index += 1
                let area = Swift.min(-mean * Double.math.log(1 - u), total - filled)
                if area > 0 {
                    areas.append(area)
                    filled += area
                }
            }
            let h = thickness.underlying
            let table: [Acoustics.Fracture.Square]
            do throws(Acoustics.Plate.Error) {
                table = try Self.squares(
                    sides: areas.map { $0.squareRoot() },
                    thickness: h,
                    material: material,
                    air: air
                )
            } catch {
                throw .plate(error)
            }
            let place = Threefry.Draws(key: Threefry.Key(seed: seed), item: 1, stream: 0x706C_6163)
            let turn = Threefry.Draws(key: Threefry.Key(seed: seed), item: 3, stream: 0x7469_6C74)
            let fragments = areas.enumerated().map { k, area in
                let number = UInt64(truncatingIfNeeded: k)
                let at = place.pair(at: number, as: Double.self)
                let fx = width.underlying * at.first
                let fy = height.underlying * at.second
                let dx = fx - x.underlying
                let dy = fy - y.underlying
                let released = (dx * dx + dy * dy).squareRoot() / material.crack.underlying
                let side = area.squareRoot()
                let mass = material.density.underlying * h * area
                let direction = Double.math.atan2(dy, dx)
                let bend = curvatures(at: Space.Physical.metres((dx * dx + dy * dy).squareRoot()))
                let modes = Self.interpolate(table, side: side).map { mode in
                    let omega = 2 * Double.pi * mode.frequency
                    let displaced =
                        side * side
                        * (bend.radial * mode.bending(along: direction)
                            + bend.hoop * mode.bending(along: direction + Double.pi / 2))
                    return Acoustics.Fracture.Mode(
                        frequency: Frequency.hertz(mode.frequency),
                        efficiency: mode.efficiency,
                        corner: mode.corner,
                        release: Velocity.amount(omega * displaced)
                    )
                }
                let tilt = Double.pi / 2 * turn.unit(at: number, as: Double.self)
                let bounces = Acoustics.Fracture.Bounce.tumble(
                    side: side,
                    mass: mass,
                    height: elevation.underlying + fy,
                    tilt: tilt,
                    radius: h / 2,
                    body: Contact.Elastic(young: material.young, poisson: material.poisson),
                    floor: floor,
                    from: released
                )
                return Acoustics.Fracture.Fragment(
                    x: Space.Physical.metres(fx),
                    y: Space.Physical.metres(fy),
                    area: Space::Space.Area<Space.Physical>.amount(area),
                    mass: Mass.kilograms(mass),
                    released: Time.Duration.amount(released),
                    modes: modes,
                    bounces: bounces
                )
            }
            return Acoustics.Fracture.Shatter(
                material: material,
                thickness: thickness,
                floor: floor,
                air: air,
                fragments: fragments
            )
        }
    }

    extension Acoustics.Fracture.Pane {
        public func curvatures(at distance: Space::Space.Length<Space.Physical, Double>) -> (radial: Double, hoop: Double) {
            let h = thickness.underlying
            let nu = material.poisson.underlying
            let e = material.young.underlying
            let reach = (width.underlying * height.underlying / Double.pi).squareRoot()
            let point = 0.325 * h
            let load = material.rupture.underlying * h * h / 6 / ((1 + nu) * Double.math.log(reach / point) + 1 - nu)
            let l = Swift.max(Double.math.log(reach / Swift.max(distance.underlying, point)), 0)
            let mr = load * (1 + nu) * l
            let mt = load * ((1 + nu) * l + 1 - nu)
            return (12 * (mr - nu * mt) / (e * h * h * h), 12 * (mt - nu * mr) / (e * h * h * h))
        }
    }

    extension Acoustics.Fracture.Pane {
        static func squares(
            sides: [Double],
            thickness h: Double,
            material: Acoustics.Fracture.Material,
            air: Acoustics.Air
        ) throws(Acoustics.Plate.Error) -> [Acoustics.Fracture.Square] {
            guard let smallest = sides.min(), let largest = sides.max() else { return [] }
            let nu = material.poisson.underlying
            let flexural = (material.young.underlying * h * h / (12 * (1 - nu * nu) * material.density.underlying))
                .squareRoot()
            let audible = (13.47 * flexural / (2 * Double.pi * 24_000)).squareRoot()
            let low = Swift.min(Swift.max(smallest, audible), largest)
            var out: [Acoustics.Fracture.Square] = []
            var side = low
            while true {
                out.append(try Acoustics.Fracture.Square(side: side, thickness: h, material: material, air: air))
                if side >= largest { break }
                side = Swift.min(side * 2.0.squareRoot(), largest)
            }
            return out
        }

        static func interpolate(_ table: [Acoustics.Fracture.Square], side: Double) -> [Acoustics.Fracture.Square.Mode] {
            guard let first = table.first, let last = table.last else { return [] }
            if side <= first.side { return first.modes.map { scaled($0, from: first.side, to: side) } }
            guard side < last.side, let (a, b) = zip(table, table.dropFirst()).first(where: { !($0.1.side < side) }) else {
                return last.modes.map { scaled($0, from: last.side, to: side) }
            }
            let t = Double.math.log(side / a.side) / Double.math.log(b.side / a.side)
            return zip(a.modes, b.modes).map { p, q in
                let fa = (p.frequency * a.side * a.side).interpolated(to: q.frequency * b.side * b.side, at: t)
                let floor = 1e-12
                let efficiency = Double.math.exp(
                    Double.math.log(Swift.max(p.efficiency, floor)).interpolated(to: Double.math.log(Swift.max(q.efficiency, floor)), at: t)
                )
                return Acoustics.Fracture.Square.Mode(
                    frequency: fa / (side * side),
                    efficiency: efficiency,
                    corner: p.corner.interpolated(to: q.corner, at: t),
                    bend: (
                        p.bend.xx.interpolated(to: q.bend.xx, at: t),
                        p.bend.yy.interpolated(to: q.bend.yy, at: t),
                        p.bend.xy.interpolated(to: q.bend.xy, at: t)
                    )
                )
            }
        }

        static func scaled(
            _ mode: Acoustics.Fracture.Square.Mode,
            from: Double,
            to side: Double
        ) -> Acoustics.Fracture.Square.Mode {
            Acoustics.Fracture.Square.Mode(
                frequency: mode.frequency * from * from / (side * side),
                efficiency: mode.efficiency,
                corner: mode.corner,
                bend: mode.bend
            )
        }
    }
#endif
