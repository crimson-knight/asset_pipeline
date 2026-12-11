import SwiftUI

// The kit's views write `@APSKState` where SwiftUI code usually writes
// `@State`. From the Command Line Tools 27.2 SDK on, SwiftUI declares a
// `State()` macro beside the `State` property wrapper, and those tools do not
// ship the macro's plugin, so `@State` fails to expand when the kit is built
// without Xcode. This alias names only the property wrapper, so the storage,
// memberwise initializers and `$` bindings stay exactly what `@State` gave.
typealias APSKState = SwiftUI.State
