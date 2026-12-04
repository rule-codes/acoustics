#if Galerkin
    import Acoustics
    import Eigen
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Plate.System {
        /// A material's density, its bending constants Q and its shear stiffnesses κ h G.
        struct Constants {
            let density: Double
            let q: (q11: Double, q12: Double, q22: Double, q66: Double)
            let s: (xz: Double, yz: Double)

            init(_ material: Acoustics.Plate.Material, thickness h: Double) {
                let ex = material.young.x.underlying
                let ey = material.young.y.underlying
                let nxy = material.poisson.underlying
                let nyx = nxy * ey / ex
                let denominator = 1 - nxy * nyx
                self.density = material.density.underlying
                self.q = (
                    q11: ex / denominator,
                    q12: nxy * ey / denominator,
                    q22: ey / denominator,
                    q66: material.shear.xy.underlying
                )
                self.s = (xz: 5.0 / 6 * h * material.shear.xz.underlying, yz: 5.0 / 6 * h * material.shear.yz.underlying)
            }
        }
    }
#endif
