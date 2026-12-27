#if Bessel
    internal import Bessel
    internal import Numeric

    extension Acoustics {
        public struct Membrane: Hashable, Sendable {
            public var radius: Space::Space.Length<Space.Physical, Double>
            public var tension: Tension.Surface.Value<Double>
            public var density: Density.Surface.Value<Double>
            public var load: Double

            public init(
                radius: Space::Space.Length<Space.Physical, Double>,
                tension: Tension.Surface.Value<Double>,
                density: Density.Surface.Value<Double>,
                load: Double = 0
            ) {
                self.radius = radius
                self.tension = tension
                self.density = density
                self.load = load
            }
        }
    }

    extension Acoustics.Membrane {
        public func modes(below frequency: Frequency.Value<Double>, in air: Acoustics.Air = .room) -> [Mode] {
            var modes: [Mode] = []
            var diameters: UInt = 0
            while true {
                var found = false
                var checked = 0
                var rising = true
                for doubling in 3..<63 where rising {
                    let zeros = Bessel.First<Double>(order: Cardinal(diameters)).zeros(Cardinal(UInt(1) << doubling))
                    while checked < zeros.count, rising {
                        let mode = Mode(
                            diameters: Cardinal(diameters),
                            circles: Cardinal(UInt(checked + 1)),
                            zero: zeros[checked]
                        )
                        let sounding = self.frequency(of: mode, in: air)
                        if sounding > .zero, sounding < frequency {
                            modes.append(mode)
                            found = true
                            checked += 1
                        } else {
                            rising = false
                        }
                    }
                }
                guard found else { break }
                diameters += 1
            }
            return modes
        }

        public func wavenumber(of mode: Mode) -> Wavenumber.Value<Double> {
            Wavenumber.amount(mode.zero / radius.underlying)
        }

        public func moved(by mode: Mode, in air: Acoustics.Air = .room) -> Density.Surface.Value<Double> {
            Density.Surface.amount(density.underlying + load * air.density.underlying / wavenumber(of: mode).underlying)
        }

        public func frequency(of mode: Mode, in air: Acoustics.Air = .room) -> Frequency.Value<Double> {
            let wavenumber = wavenumber(of: mode).underlying
            return Frequency.hertz(
                wavenumber * (tension.underlying / moved(by: mode, in: air).underlying).squareRoot() / (2 * Double.pi)
            )
        }

        public func shape(of mode: Mode, at distance: Space::Space.Length<Space.Physical, Double>) -> Double {
            let distance = distance.underlying
            let radius = radius.underlying
            return distance.magnitude > radius
                ? 0 : Bessel.First<Double>(order: mode.diameters).value(at: mode.zero * distance / radius)
        }

        public func patch(of mode: Mode, across width: Space::Space.Length<Space.Physical, Double>) -> Double {
            let reach = wavenumber(of: mode).underlying * width.underlying
            return reach.magnitude < 1e-9 ? 1 : 2 * Bessel.First<Double>(order: 1).value(at: reach) / reach
        }

        func edge(of mode: Mode) -> Double {
            Bessel.First<Double>(order: Cardinal(Int(clamping: mode.diameters).magnitude &+ 1)).value(at: mode.zero)
        }

        func square(of mode: Mode) -> Double {
            let radius = radius.underlying
            let edge = edge(of: mode)
            return Double.pi * radius * radius * edge * edge
                * (Int(clamping: mode.diameters) == 0 ? 1 : 0.5)
        }

        public func mass(of mode: Mode, in air: Acoustics.Air = .room) -> Mass.Value<Double> {
            Mass.kilograms(moved(by: mode, in: air).underlying * square(of: mode))
        }

        public func stretch(of mode: Mode) -> Double {
            let wavenumber = wavenumber(of: mode).underlying
            return wavenumber * wavenumber * square(of: mode)
        }

        public func area(
            of mode: Mode,
            at frequency: Frequency.Value<Double>,
            tilted angle: Angle.Radian.Value<Double>,
            in air: Acoustics.Air = .room
        ) -> Space::Space.Area<Space.Physical>.Value<Double> {
            let radius = radius.underlying
            let across = 2 * Double.pi * frequency.underlying / air.speed.underlying * Double.math.sin(angle.underlying)
            let along = wavenumber(of: mode).underlying
            let apart = along * along - across * across
            let edge = edge(of: mode)
            if apart.magnitude < 1e-9 * along * along {
                return Space::Space.Area<Space.Physical>.amount(Double.pi * radius * radius * edge * edge)
            }
            return Space::Space.Area<Space.Physical>.amount(
                2 * Double.pi * radius * along * edge * Bessel.First<Double>(order: mode.diameters).value(at: across * radius)
                    / apart
            )
        }

        public func radiated(
            by mode: Mode,
            at frequency: Frequency.Value<Double>,
            in air: Acoustics.Air = .room
        ) -> Decay.Value<Double> {
            let slices = 200
            var sum = 0.0
            var index = 0
            while index <= slices {
                let angle = Double.pi / 2 * Double(index) / Double(slices)
                let beam =
                    area(of: mode, at: frequency, tilted: Angle.Radian.amount(angle), in: air).underlying / (2 * Double.pi)
                let edge = index == 0 || index == slices ? 0.5 : 1.0
                sum += edge * beam * beam * Double.math.sin(angle)
                index += 1
            }
            let around = Int(clamping: mode.diameters) == 0 ? 2 * Double.pi : Double.pi
            let angular = 2 * Double.pi * frequency.underlying
            let density = air.density.underlying
            return Decay.amount(
                density * angular * angular * sum * (Double.pi / 2 / Double(slices)) * around
                    / (2 * air.speed.underlying * mass(of: mode, in: air).underlying)
            )
        }
    }
#endif
