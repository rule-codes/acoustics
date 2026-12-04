#if Galerkin
    import Acoustics
    import Eigen
    internal import Galerkin

    extension Acoustics.Cavity.System {
        /// A reference cell's shape functions at its Gauss points, which every cell of that kind shares.
        struct Rule {
            let shapes: [Galerkin.Shape<Double>]
            let weights: [Double]
            /// The corners in the other orientation.
            let turned: [Int]
        }
    }
#endif
