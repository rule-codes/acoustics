#if Cavity && Plate && Shell
    import Acoustics_Cavity
    import Acoustics_Plate
    import Acoustics_Shell
    import Mesh

    extension `Acoustics.Cavity Tests` {
        /// Why a whole body under test could not be built: the step that failed, with its own error.
        enum Failure: Swift.Error {
            case outline(Mesh<Point<2, Double>>.Error)
            case volume(Mesh<Point<3, Double>>.Error)
            case air(Acoustics.Cavity.Error)
            case plate(Acoustics.Plate.Error)
            case shell(Acoustics.Shell.Error)
        }
    }

    extension `Acoustics.Cavity Tests`.Failure {
        /// What `body` makes from an outline, its failure an `outline` failure.
        static func outline<Value>(of body: () throws(Mesh<Point<2, Double>>.Error) -> Value) throws(Self) -> Value {
            do throws(Mesh<Point<2, Double>>.Error) { return try body() } catch { throw .outline(error) }
        }

        /// What `body` makes from a volume, its failure a `volume` failure.
        static func volume<Value>(of body: () throws(Mesh<Point<3, Double>>.Error) -> Value) throws(Self) -> Value {
            do throws(Mesh<Point<3, Double>>.Error) { return try body() } catch { throw .volume(error) }
        }

        /// What `body` makes of the air, its failure an `air` failure.
        static func air<Value>(of body: () throws(Acoustics.Cavity.Error) -> Value) throws(Self) -> Value {
            do throws(Acoustics.Cavity.Error) { return try body() } catch { throw .air(error) }
        }

        /// What `body` makes of a plate, its failure a `plate` failure.
        static func plate<Value>(of body: () throws(Acoustics.Plate.Error) -> Value) throws(Self) -> Value {
            do throws(Acoustics.Plate.Error) { return try body() } catch { throw .plate(error) }
        }

        /// What `body` makes of a shell, its failure a `shell` failure.
        static func shell<Value>(of body: () throws(Acoustics.Shell.Error) -> Value) throws(Self) -> Value {
            do throws(Acoustics.Shell.Error) { return try body() } catch { throw .shell(error) }
        }
    }
#endif
