#if Radiation
    import Complex
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Radiation.Kernel {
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
