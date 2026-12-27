#if Cavity
    import Acoustics
    import Eigen
    internal import Galerkin

    extension Acoustics.Cavity.System {
        struct Rule {
            let shapes: [Galerkin.Shape<Double>]
            let weights: [Double]
            let zero: [Double]
        }
    }
#endif
