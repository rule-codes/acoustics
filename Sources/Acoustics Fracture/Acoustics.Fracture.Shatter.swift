#if Fracture
    internal import Numeric

    extension Acoustics.Fracture {
        public struct Shatter: Hashable, Sendable {
            public var material: Material
            public var thickness: Space::Space.Length<Space.Physical, Double>
            public var floor: Floor
            public var air: Acoustics.Air
            public var fragments: [Fragment]

            @inlinable
            public init(
                material: Material,
                thickness: Space::Space.Length<Space.Physical, Double>,
                floor: Floor = .douglasFir,
                air: Acoustics.Air = .room,
                fragments: [Fragment]
            ) {
                self.material = material
                self.thickness = thickness
                self.floor = floor
                self.air = air
                self.fragments = fragments
            }
        }
    }

    extension Acoustics.Fracture.Shatter {
        public func impact(
            _ bounce: Acoustics.Fracture.Bounce,
            of fragment: Acoustics.Fracture.Fragment,
            modes: [Acoustics.Fracture.Mode]
        ) -> Acoustics.Fracture.Impact {
            Acoustics.Fracture.Impact(
                fragment: fragment.mass,
                corner: bounce.mass,
                speed: bounce.speed,
                tilt: bounce.tilt,
                modes: modes,
                radius: Space.Physical.metres(thickness.underlying / 2),
                between: Contact.Elastic(young: material.young, poisson: material.poisson),
                and: floor.elastic,
                restitution: bounce.restitution
            )
        }

        public func radiation(_ mode: Acoustics.Fracture.Mode) -> Double {
            let omega = 2 * Double.pi * mode.frequency.underlying
            let rho = material.density.underlying * thickness.underlying
            return 2 * air.density.underlying * air.speed.underlying * mode.efficiency / (omega * rho)
        }

        public func gain(
            _ mode: Acoustics.Fracture.Mode,
            of fragment: Acoustics.Fracture.Fragment,
            at distance: Double
        ) -> Double {
            let rc = air.density.underlying * air.speed.underlying
            return rc * (mode.efficiency * fragment.area.underlying / (2 * Double.pi)).squareRoot() / distance
        }

        func dipole(_ bounce: Acoustics.Fracture.Bounce, of fragment: Acoustics.Fracture.Fragment) -> Double {
            let rho = air.density.underlying
            let radius = (fragment.area.underlying / Double.pi).squareRoot()
            let entrained = 8 * rho * radius * radius * radius / 3
            let displaced = rho * fragment.area.underlying * thickness.underlying
            let c = Double.math.cos(bounce.tilt)
            let normal = entrained * c + displaced * c
            let along = displaced * Double.math.sin(bounce.tilt)
            return (normal * normal + along * along).squareRoot() / fragment.mass.underlying
        }

        public func pressures(
            count: Cardinal,
            interval: Time.Duration.Value<Double>,
            distance: Space::Space.Length<Space.Physical, Double>
        ) -> [Pressure.Value<Double>] {
            let count = Swift.max(Int(clamping: count), 0)
            let dt = interval.underlying
            let r = distance.underlying
            let eta = material.loss.underlying
            let c = air.speed.underlying
            var out = [Double](repeating: 0, count: count)
            for fragment in fragments {
                let heard = fragment.modes.filter { $0.frequency.underlying * dt < 0.5 && $0.frequency.underlying > 0 }
                let impacts = fragment.bounces.map { impact($0, of: fragment, modes: heard) }
                for (index, mode) in heard.enumerated() {
                    let f = mode.frequency.underlying
                    let omega = 2 * Double.pi * f
                    let sigma = Double.pi * f * (eta + radiation(mode))
                    let g = gain(mode, of: fragment, at: r)
                    var strikes: [(time: Double, re: Double, im: Double)] = [
                        (fragment.released.underlying, 0, mode.release.underlying)
                    ]
                    for (bounce, impact) in zip(fragment.bounces, impacts) where index >= 0 && index < impact.rings.count {
                        strikes.append((bounce.time.underlying, impact.rings[index].re, impact.rings[index].im))
                    }
                    for strike in strikes {
                        Self.ring(
                            into: &out,
                            from: strike.time,
                            amplitude: (g * strike.re, g * strike.im),
                            omega: omega,
                            sigma: sigma,
                            step: dt
                        )
                    }
                }
                for (bounce, impact) in zip(fragment.bounces, impacts) {
                    let scale = dipole(bounce, of: fragment) / (4 * Double.pi * c * r * 3.0.squareRoot()) / dt
                    let t0 = bounce.time.underlying
                    let end = t0 + impact.duration.underlying
                    let landing = (t0 / dt).rounded(.down)
                    guard landing < Double(count), var j = Int(exactly: Swift.max(landing, 0)), j >= 0 else { continue }
                    while j < out.count, Double(j) * dt <= end {
                        let before = impact.force(at: Double(j) * dt - t0)
                        let after = impact.force(at: Double(j + 1) * dt - t0)
                        out[j] += scale * (after - before)
                        j += 1
                    }
                }
            }
            return out.map { Pressure.pascals($0) }
        }

        static func ring(
            into out: inout [Double],
            from time: Double,
            amplitude: (re: Double, im: Double),
            omega: Double,
            sigma: Double,
            step dt: Double
        ) {
            let first = (time / dt).rounded(.up)
            guard first < Double(out.count), let start = Int(exactly: Swift.max(first, 0)), start >= 0 else { return }
            let offset = Double(start) * dt - time
            var left = out.count
            if let whole = Int(exactly: ((120 / 8.686 / sigma) / dt).rounded(.down)), whole >= 0, whole < left {
                left = whole + 1
            }
            let decay = Double.math.exp(-sigma * offset)
            let c0 = Double.math.cos(omega * offset)
            let s0 = Double.math.sin(omega * offset)
            var zr = decay * (amplitude.re * c0 - amplitude.im * s0)
            var zi = decay * (amplitude.re * s0 + amplitude.im * c0)
            let fade = Double.math.exp(-sigma * dt)
            let tr = fade * Double.math.cos(omega * dt)
            let ti = fade * Double.math.sin(omega * dt)
            var j = start
            while j < out.count, left > 0 {
                out[j] += zr
                (zr, zi) = (zr * tr - zi * ti, zr * ti + zi * tr)
                j += 1
                left -= 1
            }
        }
    }
#endif
