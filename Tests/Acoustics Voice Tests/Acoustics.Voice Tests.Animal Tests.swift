#if Fourier
    import Acoustics_Voice
    import Testing

    extension `Acoustics.Voice Tests` {
        @Suite struct Animal {}
    }

    extension `Acoustics.Voice Tests`.Animal {
        typealias Base = `Acoustics.Voice Tests`
        static let rate = 48000.0

        static func render(_ voice: Acoustics.Voice) -> [Double] {
            voice.render(rate: Frequency.hertz(rate)).map { $0.underlying }
        }

        static func stretch(_ samples: [Double], _ start: Double, _ end: Double) -> [Double] {
            Array(samples[Int(start * rate)..<Int(end * rate)])
        }

        static func dispersion(_ formants: [Frequency.Value<Double>]) -> Double {
            var sum = 0.0
            var squares = 0.0
            for (i, formant) in formants.enumerated() {
                let x = Double(2 * i + 1) / 2
                sum += x * formant.underlying
                squares += x * x
            }
            return sum / squares
        }

        @Test
        func `The dog's formant dispersion is a growl's and a bark's`() {
            let dispersion = Self.dispersion(Acoustics.Voice.dog.tract.formants(count: Cardinal(4)))
            #expect(Swift.abs(dispersion - 795) < 170.7, "\(dispersion) Hz")
            #expect(Base.error(dispersion, 744) < 0.1, "\(dispersion) Hz")
        }

        @Test
        func `The dog barks within a measured bark's pitch`() {
            let bark = Self.stretch(Self.render(.dog), 0.06, 0.17)
            let f0 = Base.fundamental(bark, rate: Self.rate, low: 60, high: 1500)
            #expect(Swift.abs(f0 - 415.7) < 95.1, "\(f0) Hz")
        }

        @Test
        func `The cat meows at a measured meow's pitch and brightness`() {
            let meow = Self.render(.cat)
            let middle = Base.fundamental(Self.stretch(meow, 0.2, 0.32), rate: Self.rate, low: 150, high: 1500)
            #expect(Base.error(middle, 698) < 0.15, "\(middle) Hz")
            for (start, end) in [(0.08, 0.2), (0.2, 0.32), (0.4, 0.52)] {
                let f0 = Base.fundamental(Self.stretch(meow, start, end), rate: Self.rate, low: 150, high: 1500)
                #expect(f0 > 221 && f0 < 1185, "\(f0) Hz at \(start) s")
            }
            let centroid = Base.centroid(Self.stretch(meow, 0.06, 0.56), rate: Self.rate)
            #expect(centroid > 530 && centroid < 3680, "\(centroid) Hz")
        }

        @Test
        func `The donkey's formants are near a horse's`() {
            let formants = Acoustics.Voice.donkey.tract.formants(count: Cardinal(4)).map(\.underlying)
            for (formant, (mean, deviation)) in zip(formants, [(238.0, 53.0), (541, 72), (1005, 85), (1332, 125)]) {
                #expect(Swift.abs(formant - mean) < 2 * deviation, "\(formant) Hz, measured \(mean)")
            }
        }

        @Test
        func `The donkey's hee is a horse whinny's pitch and its haw far below`() {
            let bray = Self.render(.donkey)
            let hee = Base.fundamental(Self.stretch(bray, 0.15, 0.45), rate: Self.rate, low: 60, high: 1500)
            let haw = Base.fundamental(Self.stretch(bray, 0.7, 1.0), rate: Self.rate, low: 60, high: 1500)
            #expect(Swift.abs(hee - 385) < 87, "\(hee) Hz")
            #expect(haw < hee / 2, "\(haw) Hz")
        }

        @Test
        func `The rooster's trachea rings as a tube closed at the syrinx`() {
            let formants = Acoustics.Voice.rooster.tract.formants(count: Cardinal(3))
            let length = 0.171 + 8 * 2.9e-3 / (3 * Double.pi)
            for (n, formant) in formants.enumerated() {
                let exact = Double(2 * n + 1) * Base.c / (4 * length)
                #expect(Base.error(formant.underlying, exact) < 0.01, "\(formant.underlying) Hz, exact \(exact)")
            }
        }

        @Test
        func `The rooster crows below its trachea's first resonance with a band where crows have theirs`() {
            let crow = Self.render(.rooster)
            let resonance = Acoustics.Voice.rooster.tract.formants(count: .one)[0].underlying
            let last = Self.stretch(crow, 0.66, 1.47)
            let f0 = Base.fundamental(last, rate: Self.rate, low: 150, high: 1500)
            #expect(f0 > 300 && f0 < resonance, "\(f0) Hz, resonance \(resonance) Hz")
            let band =
                Base.spectrum(last, rate: Self.rate)
                .filter { $0.frequency > 1000 && $0.frequency < 4000 }
                .max { $0.power < $1.power }?.frequency ?? 0
            #expect(band > 1500 && band < 2500, "\(band) Hz")
        }
    }
#endif
