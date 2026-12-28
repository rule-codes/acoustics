#if Fourier
    import Fourier
    import Numeric

    extension Acoustics.Voice {
        enum Spectrum {}
    }

    extension Acoustics.Voice.Spectrum {
        static func peaks(of response: [Double], rate: Double, width: Double) -> [Double] {
            let spectrum: [Complex.Number<Double>]
            do throws(Fourier.Error) {
                let transform = try Fourier.Transform<Double>(count: Cardinal(UInt(response.count)))
                spectrum = try transform.forward(real: response)
            } catch {
                return []
            }
            let magnitude = spectrum.map { Double.log($0.magnitude().value + 1e-300) }
            let bin = rate / Double(response.count)
            let reach = Swift.max(1, Int(exactly: (width / bin).rounded(.towardZero)) ?? magnitude.count)
            var result: [Double] = []
            for k in magnitude.indices {
                let b = magnitude[k]
                let before = magnitude[..<k].suffix(reach)
                let after = magnitude[k...].dropFirst().prefix(reach)
                if let a = before.last, let c = after.first, a < b, c < b, before.allSatisfy({ $0 < b }), after.allSatisfy({ $0 < b }) {
                    let offset = 0.5 * (a - c) / (a - 2 * b + c)
                    result.append((Double(k) + offset) * bin)
                }
            }
            return result
        }
    }
#endif
