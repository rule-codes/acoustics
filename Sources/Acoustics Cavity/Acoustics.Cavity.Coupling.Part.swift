#if Cavity
    extension Acoustics.Cavity.Coupling {
        struct Part {
            let stiffness: Double
            let mass: Double
            let loss: Double
            let swept: Double
            let level: [Double]
            let drive: [Double]
        }
    }
#endif
