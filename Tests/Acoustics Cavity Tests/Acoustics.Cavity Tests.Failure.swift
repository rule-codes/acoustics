#if Cavity && Plate && Shell
    import Acoustics_Cavity
    import Acoustics_Plate
    import Acoustics_Shell
    import Mesh

    extension `Acoustics.Cavity Tests` {
        /// Why a whole body under test could not be built: the step that failed, with its own error.
        enum Failure: Swift.Error {
            case outline(Outline)
            case volume(Volume)
            case air(Air)
            case plate(Plate)
            case shell(Shell)
        }
    }

    extension `Acoustics.Cavity Tests`.Failure {
        typealias Outline = Mesh<Point<2, Double>>.Error
        typealias Volume = Mesh<Point<3, Double>>.Error
        typealias Air = Acoustics.Cavity.Error
        typealias Plate = Acoustics.Plate.Error
        typealias Shell = Acoustics.Shell.Error

        /// What `body` makes from an outline, its failure an `outline` failure.
        static func outline<Value>(of body: () throws(Outline) -> Value) throws(Self) -> Value {
            do throws(Outline) { return try body() } catch { throw .outline(error) }
        }

        /// What `body` makes from a volume, its failure a `volume` failure.
        static func volume<Value>(of body: () throws(Volume) -> Value) throws(Self) -> Value {
            do throws(Volume) { return try body() } catch { throw .volume(error) }
        }

        /// What `body` makes of the air, its failure an `air` failure.
        static func air<Value>(of body: () throws(Air) -> Value) throws(Self) -> Value {
            do throws(Air) { return try body() } catch { throw .air(error) }
        }

        /// What `body` makes of a plate, its failure a `plate` failure.
        static func plate<Value>(of body: () throws(Plate) -> Value) throws(Self) -> Value {
            do throws(Plate) { return try body() } catch { throw .plate(error) }
        }

        /// What `body` makes of a shell, its failure a `shell` failure.
        static func shell<Value>(of body: () throws(Shell) -> Value) throws(Self) -> Value {
            do throws(Shell) { return try body() } catch { throw .shell(error) }
        }
    }
#endif
