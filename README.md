# acoustics

Use this package for what every vibrating thing shares: the Acoustics namespace and the air sound travels in.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/acoustics", branch: "main")`
- `.product(name: "Acoustics", package: "acoustics")`
- `.product(name: "Acoustics Cavity", package: "acoustics")`, which needs `traits: ["Cavity"]` on the `.package` line
- `.product(name: "Acoustics Fracture", package: "acoustics")`, which needs `traits: ["Fracture"]` on the `.package` line
- `.product(name: "Acoustics Membrane", package: "acoustics")`
- `.product(name: "Acoustics Plate", package: "acoustics")`, which needs `traits: ["Plate"]` on the `.package` line
- `.product(name: "Acoustics Radiation", package: "acoustics")`, which needs `traits: ["Radiation"]` on the `.package` line
- `.product(name: "Acoustics Resonator", package: "acoustics")`, which needs `traits: ["Resonator"]` on the `.package` line
- `.product(name: "Acoustics Shell", package: "acoustics")`, which needs `traits: ["Shell"]` on the `.package` line
- `.product(name: "Acoustics Striker", package: "acoustics")`, which needs `traits: ["Striker"]` on the `.package` line
- `.product(name: "Acoustics String", package: "acoustics")`, which needs `traits: ["String"]` on the `.package` line
- `.product(name: "Acoustics Tube", package: "acoustics")`, which needs `traits: ["Tube"]` on the `.package` line
- `.product(name: "Acoustics Turbulence", package: "acoustics")`
- `.product(name: "Acoustics Voice", package: "acoustics")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Acoustics` (library)
- `Acoustics Cavity` (library)
- `Acoustics Fracture` (library)
- `Acoustics Membrane` (library)
- `Acoustics Plate` (library)
- `Acoustics Radiation` (library)
- `Acoustics Resonator` (library)
- `Acoustics Shell` (library)
- `Acoustics Striker` (library)
- `Acoustics String` (library)
- `Acoustics Tube` (library)
- `Acoustics Turbulence` (library)
- `Acoustics Voice` (library)

## Traits

- `Plate`
- `Shell`
- `Cavity`
- `Radiation`
- `Striker`
- `Resonator`
- `String`
- `Fracture`
- `Galerkin`
- `Contact`
- `Tube`
- `Bessel`
- `Threefry`
- `Fourier`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Acoustics

- `Acoustics` (enum)
- `Acoustics.Air` (struct)

### Acoustics_Cavity

- `Acoustics.Cavity` (struct)
- `Acoustics.Cavity.Coupling` (struct)
- `Acoustics.Cavity.Coupling.Index` (typealias)
- `Acoustics.Cavity.Coupling.Mode` (struct)
- `Acoustics.Cavity.Error` (enum)
- `Acoustics.Cavity.Mode` (struct)
- `Acoustics.Cavity.Modes` (struct)
- `Acoustics.Cavity.Modes.Index` (typealias)
- `Acoustics.Cavity.Opening` (struct)
- `Acoustics.Cavity.Wall` (struct)
- `Acoustics.Cavity.Wall.Mode` (struct)

### Acoustics_Fracture

- `Acoustics.Fracture` (enum)
- `Acoustics.Fracture.Bounce` (struct)
- `Acoustics.Fracture.Error` (enum)
- `Acoustics.Fracture.Floor` (struct)
- `Acoustics.Fracture.Fragment` (struct)
- `Acoustics.Fracture.Impact` (struct)
- `Acoustics.Fracture.Material` (struct)
- `Acoustics.Fracture.Mode` (struct)
- `Acoustics.Fracture.Pane` (struct)
- `Acoustics.Fracture.Shatter` (struct)

### Acoustics_Membrane

- `Acoustics.Membrane` (struct)
- `Acoustics.Membrane.Mode` (struct)

### Acoustics_Plate

- `Acoustics.Plate` (struct)
- `Acoustics.Plate.Edge` (enum)
- `Acoustics.Plate.Element` (struct)
- `Acoustics.Plate.Error` (enum)
- `Acoustics.Plate.Material` (struct)
- `Acoustics.Plate.Material.Shear` (struct)
- `Acoustics.Plate.Material.Wood` (struct)
- `Acoustics.Plate.Material.Wood.Cut` (enum)
- `Acoustics.Plate.Material.Wood.Poisson` (struct)
- `Acoustics.Plate.Material.Wood.Shear` (struct)
- `Acoustics.Plate.Material.Wood.Shear.Longitudinal` (struct)
- `Acoustics.Plate.Material.Wood.Shear.Radial` (struct)
- `Acoustics.Plate.Material.Wood.Spruce` (struct)
- `Acoustics.Plate.Material.Wood.Young` (struct)
- `Acoustics.Plate.Material.Young` (struct)
- `Acoustics.Plate.Mode` (struct)
- `Acoustics.Plate.Modes` (struct)
- `Acoustics.Plate.Modes.Index` (typealias)

### Acoustics_Radiation

- `Acoustics.Radiation` (enum)
- `Acoustics.Radiation.Body` (struct)
- `Acoustics.Radiation.Body.Mounting` (enum)
- `Acoustics.Radiation.Error` (enum)
- `Acoustics.Radiation.Field` (struct)

### Acoustics_Resonator

- `Acoustics.Resonator` (struct)
- `Acoustics.Resonator.Mode` (struct)
- `Acoustics.Resonator.Mode.Heard` (struct)

### Acoustics_Shell

- `Acoustics.Shell` (struct)
- `Acoustics.Shell.Bar` (struct)
- `Acoustics.Shell.Error` (enum)
- `Acoustics.Shell.Hold` (struct)
- `Acoustics.Shell.Hold.Turn` (struct)
- `Acoustics.Shell.Mode` (struct)
- `Acoustics.Shell.Modes` (struct)
- `Acoustics.Shell.Modes.Index` (typealias)

### Acoustics_Striker

- `Acoustics.Striker` (struct)

### Acoustics_String

- `Acoustics.String` (struct)
- `Acoustics.String.Board` (struct)
- `Acoustics.String.Bow` (struct)
- `Acoustics.String.Bridge` (struct)
- `Acoustics.String.Decay` (struct)
- `Acoustics.String.Finger` (struct)
- `Acoustics.String.Losses` (struct)
- `Acoustics.String.Offset` (struct)
- `Acoustics.String.Rosin` (struct)
- `Acoustics.String.Rosin.Speed` (struct)
- `Acoustics.String.Twist` (struct)

### Acoustics_Tube

- `Acoustics.Tube` (struct)
- `Acoustics.Tube.Ending` (enum)
- `Acoustics.Tube.Steepening` (struct)

### Acoustics_Turbulence

- `Acoustics.Turbulence` (enum)
- `Acoustics.Turbulence.Body` (struct)
- `Acoustics.Turbulence.Cylinder` (struct)
- `Acoustics.Turbulence.Flame` (struct)
- `Acoustics.Turbulence.Gust` (struct)
- `Acoustics.Turbulence.Jet` (struct)
- `Acoustics.Turbulence.Wind` (struct)

### Acoustics_Voice

- `Acoustics.Voice` (struct)
- `Acoustics.Voice.Call` (struct)
- `Acoustics.Voice.Error` (enum)
- `Acoustics.Voice.Folds` (struct)
- `Acoustics.Voice.Moment` (struct)
- `Acoustics.Voice.Segment` (struct)
- `Acoustics.Voice.Source` (enum)
- `Acoustics.Voice.Syrinx` (struct)
- `Acoustics.Voice.Tract` (struct)
