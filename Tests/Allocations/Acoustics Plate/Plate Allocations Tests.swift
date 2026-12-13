#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Plate
    import Benchmark
    import Testing

    extension Allocations {
        static let plateMesh: Mesh<Point<2, Double>> = Mesh(columns: Cardinal(UInt(3)), rows: Cardinal(UInt(3))) { column, row in
            Point<2, Double>(
                x: 0.3 * Double(Int(bitPattern: column)) / 3,
                y: 0.2 * Double(Int(bitPattern: row)) / 3
            )
        }
        static let plateDensity = Density.amount(2_700.0)
        static let plateYoung = Modulus.Young.pascals(70e9)
        static let plateShearModulus = Modulus.Shear.pascals(26e9)
        static let platePoisson = Strain.Ratio.amount(0.3)
        static let plateThickness = Space.Physical.metres(0.002)
        static let plateAluminium = Acoustics.Plate.Material.isotropic(
            density: plateDensity,
            young: plateYoung,
            poisson: platePoisson
        )
        static let plateWoodYoung = Acoustics.Plate.Material.Wood.Young(
            longitudinal: plateYoung,
            radial: plateYoung,
            tangential: plateYoung
        )
        static let plateWoodLongitudinal = Acoustics.Plate.Material.Wood.Shear.Longitudinal(
            radial: plateShearModulus,
            tangential: plateShearModulus
        )
        static let plateWoodRadial = Acoustics.Plate.Material.Wood.Shear.Radial(tangential: plateShearModulus)
        static let plateWoodShear = Acoustics.Plate.Material.Wood.Shear(longitudinal: plateWoodLongitudinal, radial: plateWoodRadial)
        static let plateWoodPoisson = Acoustics.Plate.Material.Wood.Poisson(radial: platePoisson, tangential: platePoisson)
        static let plateWood = Acoustics.Plate.Material.Wood.douglasFir
        static let plateSpruce = Acoustics.Plate.Material.Wood.Spruce()
        static let plateYoungXY = Acoustics.Plate.Material.Young(x: plateYoung, y: plateYoung)
        static let plateShear = Acoustics.Plate.Material.Shear(xy: plateShearModulus, xz: plateShearModulus, yz: plateShearModulus)
        static let plateCorners: [Point<2, Double>] = [
            Point(x: 0, y: 0), Point(x: 0.1, y: 0), Point(x: 0.1, y: 0.1), Point(x: 0, y: 0.1),
        ]
        static let plateElement = Acoustics.Plate.Element(plateCorners)
        static let platePlate = Acoustics.Plate(
            mesh: plateMesh,
            thickness: plateThickness,
            material: plateAluminium,
            edge: .clamped
        )
        static let plateModes: Acoustics.Plate.Modes = {
            do throws(Acoustics.Plate.Error) {
                return try Acoustics.Plate.Modes(platePlate, count: 2)
            } catch {
                preconditionFailure("\(error)")
            }
        }()
        static let plateMode: Acoustics.Plate.Mode = plateModes.elements[0]

        @Test
        func `Acoustics.Plate.Element.determinant of a square`() {
            Self.record("Acoustics.Plate.Element.determinant", expected: 34) {
                Benchmark.consume(Self.plateElement.determinant)
            }
        }

        @Test
        func `Acoustics.Plate.Element.init(_:) from four corners`() {
            Self.record("Acoustics.Plate.Element.init(_:)", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Element(Self.plateCorners))
            }
        }

        @Test
        func `Acoustics.Plate.Element.matrices(thickness:material:) of a square`() {
            Self.record("Acoustics.Plate.Element.matrices(thickness:material:)", expected: 74) {
                Benchmark.consume(Self.plateElement.matrices(thickness: Self.plateThickness, material: Self.plateAluminium))
            }
        }

        @Test
        func `Acoustics.Plate.Material.Shear.init(xy:xz:yz:) from three moduli`() {
            Self.record("Acoustics.Plate.Material.Shear.init(xy:xz:yz:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Material.Shear(xy: Self.plateShearModulus, xz: Self.plateShearModulus, yz: Self.plateShearModulus)
                )
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Poisson.init(radial:tangential:) from two ratios`() {
            Self.record("Acoustics.Plate.Material.Wood.Poisson.init(radial:tangential:)", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.Poisson(radial: Self.platePoisson, tangential: Self.platePoisson))
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Shear.Longitudinal.init(radial:tangential:) from two moduli`() {
            Self.record("Acoustics.Plate.Material.Wood.Shear.Longitudinal.init(radial:tangential:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Material.Wood.Shear.Longitudinal(radial: Self.plateShearModulus, tangential: Self.plateShearModulus)
                )
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Shear.Radial.init(tangential:) from one modulus`() {
            Self.record("Acoustics.Plate.Material.Wood.Shear.Radial.init(tangential:)", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.Shear.Radial(tangential: Self.plateShearModulus))
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Shear.init(longitudinal:radial:) from its parts`() {
            Self.record("Acoustics.Plate.Material.Wood.Shear.init(longitudinal:radial:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Material.Wood.Shear(longitudinal: Self.plateWoodLongitudinal, radial: Self.plateWoodRadial)
                )
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Spruce.engelmann of a spruce`() {
            Self.record("Acoustics.Plate.Material.Wood.Spruce.engelmann", expected: 0) {
                Benchmark.consume(Self.plateSpruce.engelmann)
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Spruce.init() makes a spruce`() {
            Self.record("Acoustics.Plate.Material.Wood.Spruce.init()", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.Spruce())
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Spruce.sitka of a spruce`() {
            Self.record("Acoustics.Plate.Material.Wood.Spruce.sitka", expected: 0) {
                Benchmark.consume(Self.plateSpruce.sitka)
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.Young.init(longitudinal:radial:tangential:) from three moduli`() {
            Self.record("Acoustics.Plate.Material.Wood.Young.init(longitudinal:radial:tangential:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Material.Wood.Young(
                        longitudinal: Self.plateYoung,
                        radial: Self.plateYoung,
                        tangential: Self.plateYoung
                    )
                )
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.blackWalnut is a wood`() {
            Self.record("Acoustics.Plate.Material.Wood.blackWalnut", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.blackWalnut)
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.douglasFir is a wood`() {
            Self.record("Acoustics.Plate.Material.Wood.douglasFir", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.douglasFir)
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.init(density:young:shear:poisson:) from its parts`() {
            Self.record("Acoustics.Plate.Material.Wood.init(density:young:shear:poisson:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Material.Wood(
                        density: Self.plateDensity,
                        young: Self.plateWoodYoung,
                        shear: Self.plateWoodShear,
                        poisson: Self.plateWoodPoisson
                    )
                )
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.spruce is a spruce`() {
            Self.record("Acoustics.Plate.Material.Wood.spruce", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.spruce)
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.westernRedcedar is a wood`() {
            Self.record("Acoustics.Plate.Material.Wood.westernRedcedar", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.westernRedcedar)
            }
        }

        @Test
        func `Acoustics.Plate.Material.Wood.yellowPoplar is a wood`() {
            Self.record("Acoustics.Plate.Material.Wood.yellowPoplar", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Wood.yellowPoplar)
            }
        }

        @Test
        func `Acoustics.Plate.Material.Young.init(x:y:) from two moduli`() {
            Self.record("Acoustics.Plate.Material.Young.init(x:y:)", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material.Young(x: Self.plateYoung, y: Self.plateYoung))
            }
        }

        @Test
        func `Acoustics.Plate.Material.init(_:cut:) from a quartersawn wood`() {
            Self.record("Acoustics.Plate.Material.init(_:cut:)", expected: 0) {
                Benchmark.consume(Acoustics.Plate.Material(Self.plateWood, cut: .quarter))
            }
        }

        @Test
        func `Acoustics.Plate.Material.init(density:young:shear:poisson:) from its parts`() {
            Self.record("Acoustics.Plate.Material.init(density:young:shear:poisson:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Material(
                        density: Self.plateDensity,
                        young: Self.plateYoungXY,
                        shear: Self.plateShear,
                        poisson: Self.platePoisson
                    )
                )
            }
        }

        @Test
        func `Acoustics.Plate.Material.isotropic(density:young:poisson:) of aluminium`() {
            Self.record("Acoustics.Plate.Material.isotropic(density:young:poisson:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Material.isotropic(density: Self.plateDensity, young: Self.plateYoung, poisson: Self.platePoisson)
                )
            }
        }

        @Test
        func `Acoustics.Plate.Mode.init(frequency:shape:mass:area:efficiency:) from a solved mode`() {
            Self.record("Acoustics.Plate.Mode.init(frequency:shape:mass:area:efficiency:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate.Mode(
                        frequency: Self.plateMode.frequency,
                        shape: Self.plateMode.shape,
                        mass: Self.plateMode.mass,
                        area: Self.plateMode.area,
                        efficiency: Self.plateMode.efficiency
                    )
                )
            }
        }

        @Test
        func `Acoustics.Plate.Modes.count of two modes`() {
            Self.record("Acoustics.Plate.Modes.count", expected: 0) {
                Benchmark.consume(Self.plateModes.count)
            }
        }

        @Test
        func `Acoustics.Plate.Modes.endIndex of two modes`() {
            Self.record("Acoustics.Plate.Modes.endIndex", expected: 0) {
                Benchmark.consume(Self.plateModes.endIndex)
            }
        }

        @Test
        func `Acoustics.Plate.Modes.index(after:) the start`() {
            Self.record("Acoustics.Plate.Modes.index(after:)", expected: 0) {
                Benchmark.consume(Self.plateModes.index(after: Self.plateModes.startIndex))
            }
        }

        @Test
        func `Acoustics.Plate.Modes.index(before:) the end`() {
            Self.record("Acoustics.Plate.Modes.index(before:)", expected: 0) {
                Benchmark.consume(Self.plateModes.index(before: Self.plateModes.endIndex))
            }
        }

        @Test
        func `Acoustics.Plate.Modes.init(_:count:air:) solves a small clamped plate`() {
            Self.record("Acoustics.Plate.Modes.init(_:count:air:)", expected: 2306) {
                do {
                    Benchmark.consume(try Acoustics.Plate.Modes(Self.platePlate, count: 2, air: .room))
                } catch {}
            }
        }

        @Test
        func `Acoustics.Plate.Modes.startIndex of two modes`() {
            Self.record("Acoustics.Plate.Modes.startIndex", expected: 0) {
                Benchmark.consume(Self.plateModes.startIndex)
            }
        }

        @Test
        func `Acoustics.Plate.Modes.subscript(_:) at the start`() {
            Self.record("Acoustics.Plate.Modes.subscript(_:)", expected: 0) {
                Benchmark.consume(Self.plateModes[Self.plateModes.startIndex])
            }
        }

        @Test
        func `Acoustics.Plate.init(mesh:thickness:material:materials:edge:exceptions:) from a mesh`() {
            Self.record("Acoustics.Plate.init(mesh:thickness:material:materials:edge:exceptions:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Plate(
                        mesh: Self.plateMesh,
                        thickness: Self.plateThickness,
                        material: Self.plateAluminium,
                        materials: [:],
                        edge: .clamped,
                        exceptions: [:]
                    )
                )
            }
        }
    }
#endif
