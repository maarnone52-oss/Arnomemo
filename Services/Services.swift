import Foundation

/// App-side service composition. Platform-independent contracts live in
/// `Packages/ArnomemoKit`; real implementations live in `Platform/`. When the
/// first real service exists (M02+), this is where the app wires them
/// together (composition root). Every service must work offline.
enum Services {}
