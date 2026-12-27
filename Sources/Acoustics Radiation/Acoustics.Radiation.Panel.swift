#if Radiation
    import Complex

    extension Acoustics.Radiation {
        struct Panel {
            let source: Kernel.Source
            let mirror: Mirror
        }
    }

    extension Acoustics.Radiation.Panel {
        init(
            _ face: Acoustics.Radiation.Body.Face,
            mounting: Acoustics.Radiation.Body.Mounting,
            velocity: [Velocity.Value<Double>]
        ) {
            let source = Acoustics.Radiation.Kernel.Source(
                corners: face.corners,
                normal: face.normal,
                velocity: face.vertices.values(in: velocity).map { $0.underlying }
            )
            self.source = source
            self.mirror =
                switch mounting {
                case .free: .none
                case .baffled: face.planar ? .coincident : .image(source.image)
                }
        }

        var jump: Double {
            switch mirror {
            case .coincident: 1
            case .none, .image: 0.5
            }
        }

        func integrals(
            _ kernel: Acoustics.Radiation.Kernel,
            _ sums: Acoustics.Radiation.Kernel.Integrals,
            from x: Vector<3, Double>
        ) -> Acoustics.Radiation.Kernel.Integrals {
            switch mirror {
            case .none: sums
            case .coincident: Acoustics.Radiation.Kernel.Integrals(single: sums.single + sums.single, double: .zero)
            case .image(let image): sums + kernel.integrals(from: x, over: image)
            }
        }
    }
#endif
