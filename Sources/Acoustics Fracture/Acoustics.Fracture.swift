#if Fracture
    extension Acoustics {
        public enum Fracture {}
    }

    extension Acoustics.Fracture {
        public static var gravity: Acceleration.Value<Double> { Acceleration.amount(9.80665) }
    }
#endif
