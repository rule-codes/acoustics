#if Radiation
    public import Mesh

    extension Acoustics.Radiation {
        public struct Body {
            public let mesh: Mesh<Point<3, Double>>
            public let mounting: Mounting
            let count: Int
            let faces: [Face]
            let interior: [Vector<3, Double>]

            public init(_ mesh: Mesh<Point<3, Double>>, mounting: Mounting = .free) throws(Acoustics.Radiation.Error) {
                var faces: [Face] = []
                faces.reserveCapacity(mesh.faces.count)
                for (index, polygon) in mesh.faces.enumerated() {
                    guard polygon.vertices.allSatisfy({ mesh.vertices.indices.contains(Int(bitPattern: $0)) }),
                        let vertices = Acoustics.Radiation.Corners(polygon.vertices)?.map({ Int(bitPattern: $0) })
                    else { throw .face(index) }
                    let face = Face(vertices: vertices, corners: vertices.values(in: mesh.vertices).map { $0.coordinates })
                    guard face.area > 0 else { throw .face(index) }
                    faces.append(face)
                }
                if mounting == .baffled {
                    for (index, vertex) in mesh.vertices.enumerated() where vertex.z < 0 {
                        throw .vertex(index)
                    }
                }
                var volume = 0.0
                var projection = 0.0
                for face in faces {
                    volume += face.centroid.dot(face.normal) * face.area / 3
                    projection += face.normal.z * face.area
                }
                let size = faces.reduce(0.0) { $0 + $1.area }
                let inward =
                    volume.magnitude > 1e-9 * size * size.squareRoot()
                    ? volume < 0 : mounting == .baffled && projection < 0
                self.mesh = inward ? mesh.reversed : mesh
                self.mounting = mounting
                self.count = mesh.vertices.count
                self.faces = inward ? faces.map { $0.reversed } : faces
                self.interior = Self.interior(self.faces, baffled: mounting == .baffled)
            }
        }
    }

    extension Acoustics.Radiation.Body {
        public var area: Space::Space.Area<Space.Physical>.Value<Double> {
            Space::Space.Area<Space.Physical>.amount(faces.reduce(0.0) { $0 + $1.area })
        }
    }

    extension Acoustics.Radiation.Body {
        static func interior(_ faces: [Face], baffled: Bool) -> [Vector<3, Double>] {
            let count = Swift.min(faces.count, Swift.max(8, faces.count / 8))
            let targets = faces.map { Face.Target($0.corners) }
            var points: [Vector<3, Double>] = []
            points.reserveCapacity(count)
            var step = 0
            var ahead = 0
            for face in faces {
                defer { ahead &-= count }
                guard ahead < count else { continue }
                let golden = Double(step) * 0.618_033_988_749_894_8
                ahead &+= faces.count
                step &+= 1
                let direction = Vector<3, Double>.zero - face.normal
                var reach = Double.infinity
                for target in targets {
                    if let distance = target.hit(from: face.centroid, along: direction), distance > 1e-9 * face.diameter {
                        reach = Swift.min(reach, distance)
                    }
                }
                if baffled && direction.z < 0 { reach = Swift.min(reach, face.centroid.z / -direction.z) }
                guard reach.isFinite, reach > 0 else { continue }
                let share = 0.2 + 0.6 * (golden - golden.rounded(.down))
                points.append(face.centroid + direction.scaled(by: share * reach))
            }
            return points
        }
    }

    extension Acoustics.Radiation.Body: Sendable {}
#endif
