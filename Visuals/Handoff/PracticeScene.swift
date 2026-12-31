import Cocoa
import SceneKit
// Drop-in replacement for the temporary adapter. Same name, same two calls, so Slip.swift needs no edit.
// World now draws the locations, obstacles and hidden wheels, turns the board, and swings the camera.
final class PracticeScene {
    /// Call after world.render, as before.
    func update(_ ride:Ride,_ world:World){world.freeRoam=true;host=world}
    /// Call after Stage.frame, as before. The bearing is applied here, once.
    func follow(_ ride:Ride,_ cam:SCNNode){host?.chase(ride)}
    private weak var host:World?
}
