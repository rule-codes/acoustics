#if Radiation
    import Complex

    extension Acoustics.Radiation.Field {
        struct Radiator {
            let source: Acoustics.Radiation.Kernel.Source
            let pressure: Complex.Number<Double>
        }
    }

    extension Acoustics.Radiation.Field.Radiator: Sendable {}
#endif
