#if Cavity
    extension Acoustics.Cavity.Coupling {
        struct Sample {
            let corners: [4 of Corner]
            let place: Vector<3, Double>
            let area: Vector<3, Double>
        }
    }
#endif
