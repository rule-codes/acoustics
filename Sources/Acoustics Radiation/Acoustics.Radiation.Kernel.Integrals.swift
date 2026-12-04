#if Radiation
    import Complex
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Radiation.Kernel {
        /// What a face adds to the equation of one point: ∫ G v dS and ∫ ∂G/∂n_y dS over it, with v the normal
        /// velocity, linear over the face.
        struct Integrals {
            var single: Complex.Number<Double> = .zero
            var double: Complex.Number<Double> = .zero
        }
    }

    extension Acoustics.Radiation.Kernel.Integrals {

        static func + (lhs: Self, rhs: Self) -> Self {
            Self(single: lhs.single + rhs.single, double: lhs.double + rhs.double)
        }
    }
#endif
