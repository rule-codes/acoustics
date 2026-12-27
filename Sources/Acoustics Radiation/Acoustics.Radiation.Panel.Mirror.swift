#if Radiation

    extension Acoustics.Radiation.Panel {
        enum Mirror {
            case none
            case coincident
            case image(Acoustics.Radiation.Kernel.Source)
        }
    }
#endif
