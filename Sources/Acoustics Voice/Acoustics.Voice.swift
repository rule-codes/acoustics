#if Fourier
    public import Acoustics
    import Numeric

    extension Acoustics {
        /// A voice: air from the lungs or air sacs driven through a source that opens and closes, into a vocal tract
        /// that shapes it, making one call.
        ///
        /// The source is vocal folds (`Folds`) for a mammal and the syringeal labia (`Syrinx`) for a bird. Both are
        /// opened by the air they let through and close by their own elasticity, and both feel the pressure the tract
        /// sends back. The tract is a tube of varying area (`Tract`), stepped as a Kelly–Lochbaum waveguide.
        public struct Voice: Hashable, Sendable {
            public var tract: Tract
            public var source: Source
            public var call: Call

            public init(tract: Tract, source: Source, call: Call) {
                self.tract = tract
                self.source = source
                self.call = call
            }
        }
    }

    extension Acoustics.Voice {
        /// The call as heard at `distance` in front of the mouth, in pascals, `rate` samples a second.
        ///
        /// The tract is stepped at the rate its sections set, at least twice `rate`, the source with it; the mouth
        /// radiates as a simple source, p = (ρ / 4πr) dU/dt (Flanagan 1972, §3.2), and the result is taken to `rate`
        /// through a windowed-sinc low-pass at 0.45 `rate`. The call is followed by 50 ms for the tract to fall quiet.
        public func render(
            rate: Frequency.Value<Double>,
            air: Acoustics.Air = .room,
            distance: Space::Space.Measure<1, Space.Physical>.Value<Double> = Space.Physical.metres(1)
        ) -> [Pressure.Value<Double>] {
            let output = rate.underlying
            let length = tract.length.underlying
            let minimum = Swift.max(32, Int((2 * output * length / air.speed.underlying).rounded(.up)))
            let sections = tract.sections(atLeast: minimum)
            var guide = Waveguide(tract: self.tract, air: air, sections: sections, mouth: .radiating)
            let inner = guide.rate
            let interval = 1 / inner
            let total = Int(((call.duration.underlying + 0.05) * inner).rounded(.up))
            var areas = Waveguide.areas(of: tract, sections: sections)
            let mouthStart = sections - sections / Swift.max(tract.areas.count, 1)
            let scale = air.density.underlying / (4 * Double.pi * distance.underlying) * inner
            var oscillator = Oscillator()
            var radiated = [Double](repeating: 0, count: total)
            var previous = 0.0
            var mouth = -1.0
            for t in radiated.indices {
                let state = call.state(at: Double(t) * interval)
                if t % 16 == 0, state.mouth != mouth, state.mouth > 0 {
                    mouth = state.mouth
                    areas.replaceSubrange(mouthStart..., with: repeatElement(mouth, count: sections - mouthStart))
                    guide.shape(areas)
                }
                let flow = oscillator.step(
                    source,
                    pressure: state.pressure,
                    tension: state.tension,
                    guide: guide,
                    interval: interval
                )
                guide.step(flow: flow)
                radiated[t] = scale * (guide.radiation.flow - previous)
                previous = guide.radiation.flow
            }
            return Self.resample(radiated, from: inner, to: output).map { Pressure.pascals($0) }
        }

        /// Band-limited resampling: each output sample is the input weighted by a sinc at 0.45 of the lower rate,
        /// under a Blackman window 24 output samples either side.
        static func resample(_ input: [Double], from source: Double, to target: Double) -> [Double] {
            let cutoff = 0.45 * Swift.min(source, target)
            let half = 24 / target
            let count = Int((Double(input.count) * target / source).rounded(.down))
            return (0..<count).map { m in
                let time = Double(m) / target
                let first = Swift.max(0, Int(((time - half) * source).rounded(.up)))
                let last = Swift.min(input.endIndex - 1, Int(((time + half) * source).rounded(.down)))
                guard first <= last else { return 0 }
                var sum = 0.0
                for n in input[first...last].indices {
                    let offset = time - Double(n) / source
                    let phase = 2 * Double.pi * cutoff * offset
                    let sinc = offset == 0 ? 2 * cutoff : Double.sin(phase) / (Double.pi * offset)
                    let w = 0.5 + 0.5 * offset / half
                    let window = 0.42 - 0.5 * Double.cos(2 * Double.pi * w) + 0.08 * Double.cos(4 * Double.pi * w)
                    sum += input[n] * sinc * window
                }
                return sum / source
            }
        }
    }
#endif

#if Fourier
    extension Acoustics.Voice {
        /// A cat's meow: the mouth opening and closing, "mi-a-ow", the pitch rising and falling.
        ///
        /// - Tract: 8 cm from glottis to lips (Weissengruber et al. 2002, J. Anat. 201, 195, Table 2; read from a
        ///   search excerpt of the table, not the paper), as one tube of 1.5 cm², the area not from a measurement.
        /// - Folds: membranous folds 7.5 mm long (Herbst et al. 2023, Curr. Biol. 33, 4727; from a secondary report),
        ///   so the human folds scaled to 7.5 mm.
        /// - Pressure: 1 kPa, assumed: no measurement for the cat was reachable.
        /// - Tension: set so the meow's middle sounds near 700 Hz, the mean of 698 Hz over three cats (Schötz 2012, as
        ///   tabulated by Tavernier et al. 2020, J. Vet. Sci. 21, e18, Table 2; range 221–1185 Hz).
        /// - Mouth: 0.3 cm² at the start, 2.5 cm² open, back to 0.4 cm²; not from a measurement.
        public static var cat: Self {
            let tension = 2.7
            func moment(_ time: Double, _ pressure: Double, _ q: Double, _ mouth: Double) -> Moment {
                Moment(
                    time: Time.Duration.amount(time),
                    pressure: Pressure.pascals(pressure),
                    tension: q * tension,
                    mouth: Space::Space.Area<Space.Physical>.amount(mouth)
                )
            }
            return Self(
                tract: .uniform(length: Space.Physical.metres(0.08), area: Space::Space.Area<Space.Physical>.amount(1.5e-4)),
                source: .folds(.human.scaled(by: 7.5 / 14.0)),
                call: Call(points: [
                    moment(0, 0, 0.85, 0.3e-4),
                    moment(0.06, 1000, 0.9, 0.5e-4),
                    moment(0.25, 1000, 1.08, 2.5e-4),
                    moment(0.45, 1000, 0.95, 1.2e-4),
                    moment(0.56, 600, 0.8, 0.4e-4),
                    moment(0.62, 0, 0.75, 0.4e-4),
                ])
            )
        }
    }
#endif

#if Fourier
    extension Acoustics.Voice {
        /// A dog's bark.
        ///
        /// - Tract: 20.6 cm, the vocal tract of a dog of about 40 kg (Taylor, Reby and McComb 2011, PLoS ONE 6,
        ///   e17069, Methods, after Riede and Fitch 1999, J. Exp. Biol. 202, 2859), as one tube of 7 cm²; the area is
        ///   not from a measurement, and a uniform tube's resonances do not depend on it beyond the mouth's end
        ///   correction.
        /// - Folds: the canine larynx is the usual model of the human one, its folds "on the order of 10 mm" long (Tao,
        ///   Regner, Zhang and Jiang 2011, Acta Acust. 97, 669, Discussion), so the human folds scaled to 10 mm.
        /// - Pressure: 2 kPa (20 cmH₂O), between the excised canine larynx's phonation threshold, 7.25 ± 2.91 cmH₂O
        ///   (Tao et al. 2011), and its instability pressure, 33.4 ± 17.5 cmH₂O (Hoffman et al. 2012, J. Voice 26,
        ///   280, Table 1).
        /// - Tension: set so the bark sounds within a Malinois's bark, 415.7 ± 95.1 Hz (Li et al. 2026, Vet. Sci. 13,
        ///   519, Table 1), at about 367 Hz: below the tube's first resonance, 392 Hz, above which these folds break
        ///   up. It is the one value set to the call.
        /// - Mouth: opening from 3 to 14 cm² through the bark, falling to 6 cm²; not from a measurement.
        public static var dog: Self {
            let tension = 2.25
            return Self(
                tract: .uniform(length: Space.Physical.metres(0.206), area: Space::Space.Area<Space.Physical>.amount(7e-4)),
                source: .folds(.human.scaled(by: 10.0 / 14.0)),
                call: .phrases(
                    [
                        (
                            start: 0.02, end: 0.2, pressure: 1961, tension: (tension, 0.85 * tension),
                            mouth: (3e-4, 14e-4)
                        )
                    ],
                    ramp: 0.03
                )
            )
        }

    }
#endif

#if Fourier
    extension Acoustics.Voice {
        /// A donkey's bray: a high "hee" and a low "haw", twice.
        ///
        /// No measurement of the donkey's vocal tract, folds or bray could be read, so the horse stands in for it.
        ///
        /// - Tract: 47 cm, the closed–open tube whose formant spacing is that of a horse's whinny, F1–F4 = 238, 541,
        ///   1005 and 1332 Hz (Briefer et al. 2015, Sci. Rep. 5, 9989, Table S1), as one tube of 20 cm², the area not
        ///   from a measurement.
        /// - Folds: a horse's folds are 24 ± 5 mm long (Lefèvre et al. 2026, Curr. Biol.; from secondary reports), so
        ///   the human folds scaled to 24 mm.
        /// - Pressure: 2 kPa, as for the dog; assumed.
        /// - Tension: the "hee" near 400 Hz, about a horse whinny's lower fundamental, 385 ± 87 Hz (Briefer et al.
        ///   2015, Table S1), and the "haw" near 130 Hz; the haw's pitch is assumed. The hee is drawn in by a real
        ///   donkey (Browning and Scheifele 2001, J. Acoust. Soc. Am. 110, 2654, abstract); here both are blown out.
        public static var donkey: Self {
            let high = 5.0
            let low = 1.82
            let hee = (tension: (high, 1.1 * high), mouth: (6e-4, 12e-4))
            let haw = (tension: (low, 0.8 * low), mouth: (16e-4, 10e-4))
            return Self(
                tract: .uniform(length: Space.Physical.metres(0.47), area: Space::Space.Area<Space.Physical>.amount(20e-4)),
                source: .folds(.human.scaled(by: 24.0 / 14.0)),
                call: .phrases(
                    [
                        (start: 0.05, end: 0.5, pressure: 2000, tension: hee.tension, mouth: hee.mouth),
                        (start: 0.55, end: 1.2, pressure: 2000, tension: haw.tension, mouth: haw.mouth),
                        (start: 1.3, end: 1.75, pressure: 2000, tension: hee.tension, mouth: hee.mouth),
                        (start: 1.8, end: 2.45, pressure: 2000, tension: haw.tension, mouth: haw.mouth),
                    ],
                    ramp: 0.05
                )
            )
        }

    }

    extension Acoustics.Voice {
        /// A rooster's crow: four syllables, the last long, "cock-a-doodle-doo".
        ///
        /// - Tract: the trachea, 171 mm long and 5.8 mm across, the values of a fowl of about 2 kg (Sverdlova et al.
        ///   2012, PLoS ONE 7, e45315, Methods, after McLelland 1989). The beak and oropharynx above it are left out.
        /// - Syrinx: the labia span the 5.8 mm airway; their mass, stiffness, thickness, openings and wave delay are
        ///   assumed, since no measurement of the fowl's labia could be read. The labium's own frequency is about
        ///   500 Hz at tension one.
        /// - Pressure: 6 kPa, the air-sac pressure of a crowing cockerel, 60 cmH₂O (Brackenbury 1978, J. Exp. Biol.
        ///   72, 229; from the abstract).
        /// - Tension: rising through the syllables and falling at the end of the last; the pitch is assumed, since no
        ///   crow's fundamental could be read. The labia only sound below the trachea's first resonance, near 494 Hz,
        ///   and are pulled toward it as the tension rises (as Riede, Thomson, Titze and Goller 2019, PLoS Biol. 17,
        ///   e2006507, Fig. 4, found a shorter trachea raises the pitch).
        public static var rooster: Self {
            let q = 1.0
            return Self(
                tract: .uniform(
                    length: Space.Physical.metres(0.171),
                    area: Space::Space.Area<Space.Physical>.amount(Double.pi * 2.9e-3 * 2.9e-3)
                ),
                source: .syrinx(.fowl),
                call: .phrases(
                    [
                        (start: 0.02, end: 0.17, pressure: 6000, tension: (0.85 * q, 0.95 * q), mouth: (26e-6, 26e-6)),
                        (start: 0.22, end: 0.32, pressure: 6000, tension: (0.95 * q, 1.0 * q), mouth: (26e-6, 26e-6)),
                        (start: 0.36, end: 0.58, pressure: 6000, tension: (1.0 * q, 1.1 * q), mouth: (26e-6, 26e-6)),
                        (start: 0.63, end: 1.5, pressure: 6000, tension: (1.2 * q, 0.85 * q), mouth: (26e-6, 26e-6)),
                    ],
                    ramp: 0.02
                )
            )
        }
    }
#endif
