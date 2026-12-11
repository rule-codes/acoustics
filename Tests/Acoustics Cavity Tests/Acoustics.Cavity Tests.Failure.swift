#if Cavity && Plate && Shell
    import Acoustics_Cavity
    import Acoustics_Plate
    import Acoustics_Shell
    import Mesh

    extension `Acoustics.Cavity Tests` {
        enum Failure: Swift.Error {
            case outline(Mesh<Point<2, Double>>.Error)
            case volume(Mesh<Point<3, Double>>.Error)
            case air(Acoustics.Cavity.Error)
            case plate(Acoustics.Plate.Error)
            case shell(Acoustics.Shell.Error)
        }
    }

    extension `Acoustics.Cavity Tests`.Failure {
        static func outline<Value>(of body: () throws(Mesh<Point<2, Double>>.Error) -> Value) throws(Self) -> Value {
            do throws(Mesh<Point<2, Double>>.Error) { return try body() } catch { throw .outline(error) }
        }

        static func volume<Value>(of body: () throws(Mesh<Point<3, Double>>.Error) -> Value) throws(Self) -> Value {
            do throws(Mesh<Point<3, Double>>.Error) { return try body() } catch { throw .volume(error) }
        }

        static func air<Value>(of body: () throws(Acoustics.Cavity.Error) -> Value) throws(Self) -> Value {
            do throws(Acoustics.Cavity.Error) { return try body() } catch { throw .air(error) }
        }

        static func plate<Value>(of body: () throws(Acoustics.Plate.Error) -> Value) throws(Self) -> Value {
            do throws(Acoustics.Plate.Error) { return try body() } catch { throw .plate(error) }
        }

        static func shell<Value>(of body: () throws(Acoustics.Shell.Error) -> Value) throws(Self) -> Value {
            do throws(Acoustics.Shell.Error) { return try body() } catch { throw .shell(error) }
        }
    }
#endif
