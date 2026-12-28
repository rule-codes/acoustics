#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Voice
    import Benchmark
    import Testing

    extension Allocations {
        static let voiceArea = Space::Space.Area<Space.Physical>.amount(1.5e-4)
        static let voiceLength = Space.Physical.metres(0.08)
        static let voiceMoments = [
            Acoustics.Voice.Moment(
                time: Time.Duration.amount(0),
                pressure: Pressure.pascals(0),
                tension: 2,
                mouth: Space::Space.Area<Space.Physical>.amount(1e-4)
            ),
            Acoustics.Voice.Moment(
                time: Time.Duration.amount(0.005),
                pressure: Pressure.pascals(800),
                tension: 2,
                mouth: Space::Space.Area<Space.Physical>.amount(1e-4)
            ),
        ]
        static let voiceCall = Acoustics.Voice.Call(points: voiceMoments)
        static let voiceSegment = Acoustics.Voice.Segment(
            mass: Mass.kilograms(0.125e-3),
            stiffness: Stiffness.amount(80),
            loss: Loss.amount(0.2),
            thickness: Space.Physical.metres(2.5e-3),
            rest: Space::Space.Area<Space.Physical>.amount(0.05e-4)
        )
        static let voiceFolds = Acoustics.Voice.Folds.human
        static let voiceTract = Acoustics.Voice.Tract.uniform(length: voiceLength, area: voiceArea)
        static let voiceShort = Acoustics.Voice(tract: voiceTract, source: .folds(voiceFolds), call: voiceCall)

        @Test
        func `a call's duration is its last moment`() {
            Self.record("Acoustics.Voice.Call.duration", expected: 0) {
                Benchmark.consume(Self.voiceCall.duration)
            }
        }

        @Test
        func `a call is made from its moments`() {
            Self.record("Acoustics.Voice.Call.init(points:)", expected: 0) {
                Benchmark.consume(Acoustics.Voice.Call(points: Self.voiceMoments))
            }
        }

        @Test
        func `a call stretched lasts longer in one new list of moments`() {
            Self.record("Acoustics.Voice.Call.stretched(by:)", expected: 1) {
                Benchmark.consume(Self.voiceCall.stretched(by: 1.1))
            }
        }

        @Test
        func `a call tensed is tenser in one new list of moments`() {
            Self.record("Acoustics.Voice.Call.tensed(by:)", expected: 1) {
                Benchmark.consume(Self.voiceCall.tensed(by: 1.1))
            }
        }

        @Test
        func `the human folds`() {
            Self.record("Acoustics.Voice.Folds.human", expected: 0) {
                Benchmark.consume(Acoustics.Voice.Folds.human)
            }
        }

        @Test
        func `folds are made from two segments`() {
            Self.record("Acoustics.Voice.Folds.init(lower:upper:coupling:length:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Voice.Folds(
                        lower: Self.voiceSegment,
                        upper: Self.voiceSegment,
                        coupling: Stiffness.amount(25),
                        length: Self.voiceLength
                    )
                )
            }
        }

        @Test
        func `folds scale by a factor`() {
            Self.record("Acoustics.Voice.Folds.scaled(by:)", expected: 0) {
                Benchmark.consume(Self.voiceFolds.scaled(by: 0.5))
            }
        }

        @Test
        func `a moment is made from its values`() {
            Self.record("Acoustics.Voice.Moment.init(time:pressure:tension:mouth:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Voice.Moment(
                        time: Time.Duration.amount(0.01),
                        pressure: Pressure.pascals(800),
                        tension: 2,
                        mouth: Self.voiceArea
                    )
                )
            }
        }

        @Test
        func `a segment is made from its values`() {
            Self.record("Acoustics.Voice.Segment.init(mass:stiffness:loss:thickness:rest:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Voice.Segment(
                        mass: Mass.kilograms(0.025e-3),
                        stiffness: Stiffness.amount(8),
                        loss: Loss.amount(0.2),
                        thickness: Self.voiceLength,
                        rest: Self.voiceArea
                    )
                )
            }
        }

        @Test
        func `the fowl's syrinx`() {
            Self.record("Acoustics.Voice.Syrinx.fowl", expected: 0) {
                Benchmark.consume(Acoustics.Voice.Syrinx.fowl)
            }
        }

        @Test
        func `a syrinx is made from its values`() {
            Self.record("Acoustics.Voice.Syrinx.init(mass:stiffness:loss:saturation:length:thickness:entry:exit:delay:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Voice.Syrinx(
                        mass: Mass.kilograms(9e-6),
                        stiffness: Stiffness.amount(90),
                        loss: Loss.amount(0.2),
                        saturation: 2e3,
                        length: Space.Physical.metres(5.8e-3),
                        thickness: Space.Physical.metres(1.5e-3),
                        entry: Space::Space.Area<Space.Physical>.amount(0.6e-6),
                        exit: Space::Space.Area<Space.Physical>.amount(0.3e-6),
                        delay: Time.Duration.amount(0.1e-3)
                    )
                )
            }
        }

        @Test
        func `a tract has formants`() {
            Self.record("Acoustics.Voice.Tract.formants(count:air:mouth:)", expected: 20) {
                do throws(Acoustics.Voice.Error) {
                    Benchmark.consume(try Self.voiceTract.formants(count: Cardinal(2), air: .room, mouth: .open))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `a tract is made from a length and areas`() {
            Self.record("Acoustics.Voice.Tract.init(length:areas:)", expected: 0) {
                Benchmark.consume(Acoustics.Voice.Tract(length: Self.voiceLength, areas: [Self.voiceArea, Self.voiceArea]))
            }
        }

        @Test
        func `a uniform tract has one area`() {
            Self.record("Acoustics.Voice.Tract.uniform(length:area:)", expected: 1) {
                Benchmark.consume(Acoustics.Voice.Tract.uniform(length: Self.voiceLength, area: Self.voiceArea))
            }
        }

        @Test
        func `the cat's voice`() {
            Self.record("Acoustics.Voice.cat", expected: 0) {
                Benchmark.consume(Acoustics.Voice.cat)
            }
        }

        @Test
        func `the dog's voice`() {
            Self.record("Acoustics.Voice.dog", expected: 4) {
                Benchmark.consume(Acoustics.Voice.dog)
            }
        }

        @Test
        func `the donkey's voice`() {
            Self.record("Acoustics.Voice.donkey", expected: 6) {
                Benchmark.consume(Acoustics.Voice.donkey)
            }
        }

        @Test
        func `a voice is made from a tract, a source and a call`() {
            Self.record("Acoustics.Voice.init(tract:source:call:)", expected: 0) {
                Benchmark.consume(Acoustics.Voice(tract: Self.voiceTract, source: .folds(Self.voiceFolds), call: Self.voiceCall))
            }
        }

        @Test
        func `a voice renders its call`() {
            Self.record("Acoustics.Voice.render(rate:air:distance:)", expected: 10) {
                do throws(Acoustics.Voice.Error) {
                    Benchmark.consume(try Self.voiceShort.render(rate: Frequency.hertz(8_000), air: .room, distance: Self.voiceLength))
                } catch {
                    Issue.record(error)
                }
            }
        }

        @Test
        func `the rooster's voice`() {
            Self.record("Acoustics.Voice.rooster", expected: 2) {
                Benchmark.consume(Acoustics.Voice.rooster)
            }
        }
    }
#endif
