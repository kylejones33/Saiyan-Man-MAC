import CoreGraphics
import Foundation

@main
private enum NESPlayerPhysicsTestRunner {
    static func main() {
        testGroundAccelerationAndReversal()
        testGroundDeceleration()
        testLandingMomentumPolicy()
        testAirControl()
        testJumpCutAndGravityOrder()
        testForcedJumpAndDamage()
        testTerminalVelocityAndCollisions()
        print("NESPlayerPhysics tests passed")
    }

    private static func testGroundAccelerationAndReversal() {
        var physics = NESPlayerPhysics()

        for _ in 0..<7 {
            physics.update(horizontalIntent: 1, jumpHeld: false, isAirborne: false)
            expectNear(physics.velocity.dx,
                       NESPlayerPhysics.Constants.walkAccelerationSpeed,
                       "seven-frame acceleration phase")
        }

        physics.update(horizontalIntent: 1, jumpHeld: false, isAirborne: false)
        expectNear(physics.velocity.dx,
                   NESPlayerPhysics.Constants.walkSpeed,
                   "full walk speed begins after acceleration")

        for _ in 0..<7 {
            physics.update(horizontalIntent: -1, jumpHeld: false, isAirborne: false)
            expectNear(physics.velocity.dx,
                       -NESPlayerPhysics.Constants.walkAccelerationSpeed,
                       "direction reversal restarts acceleration")
        }

        physics.update(horizontalIntent: -1, jumpHeld: false, isAirborne: false)
        expectNear(physics.velocity.dx,
                   -NESPlayerPhysics.Constants.walkSpeed,
                   "reversal reaches full speed after seven frames")
    }

    private static func testGroundDeceleration() {
        var physics = NESPlayerPhysics()
        for _ in 0..<8 {
            physics.update(horizontalIntent: 1, jumpHeld: false, isAirborne: false)
        }

        for _ in 0..<8 {
            physics.update(horizontalIntent: 0, jumpHeld: false, isAirborne: false)
            expectNear(physics.velocity.dx,
                       NESPlayerPhysics.Constants.walkDecelerationSpeed,
                       "eight-frame deceleration phase")
        }

        physics.update(horizontalIntent: 0, jumpHeld: false, isAirborne: false)
        expectNear(physics.velocity.dx, 0, "deceleration ends at zero")
    }

    private static func testAirControl() {
        var physics = NESPlayerPhysics()
        physics.update(horizontalIntent: 1, jumpHeld: true, isAirborne: true)
        expectNear(physics.velocity.dx, NESPlayerPhysics.Constants.airSpeed, "air speed")

        physics.update(horizontalIntent: 0, jumpHeld: true, isAirborne: true)
        expectNear(physics.velocity.dx, 0, "neutral air input stops immediately")

        physics.update(horizontalIntent: -1, jumpHeld: true, isAirborne: true)
        expectNear(physics.velocity.dx, -NESPlayerPhysics.Constants.airSpeed, "air reversal")
    }

    private static func testLandingMomentumPolicy() {
        var heldInput = NESPlayerPhysics()
        heldInput.update(horizontalIntent: 1, jumpHeld: true, isAirborne: true)
        heldInput.land()
        heldInput.update(horizontalIntent: 1, jumpHeld: false, isAirborne: false)
        expectNear(heldInput.velocity.dx,
                   NESPlayerPhysics.Constants.walkSpeed,
                   "landing with held input preserves full ground momentum")

        var neutralLanding = NESPlayerPhysics()
        neutralLanding.update(horizontalIntent: 1, jumpHeld: true, isAirborne: true)
        neutralLanding.update(horizontalIntent: 0, jumpHeld: true, isAirborne: true)
        neutralLanding.land()
        neutralLanding.update(horizontalIntent: 0, jumpHeld: false, isAirborne: false)
        neutralLanding.update(horizontalIntent: 1, jumpHeld: false, isAirborne: false)
        expectNear(neutralLanding.velocity.dx,
                   NESPlayerPhysics.Constants.walkAccelerationSpeed,
                   "new input after a neutral landing accelerates from rest")
    }

    private static func testJumpCutAndGravityOrder() {
        var heldJump = NESPlayerPhysics()
        heldJump.startJump()
        heldJump.update(horizontalIntent: 0, jumpHeld: true, isAirborne: true)
        expectNear(heldJump.velocity.dy,
                   NESPlayerPhysics.Constants.jumpInitialVelocity
                       + NESPlayerPhysics.Constants.gravityPerFrame,
                   "held jump applies gravity")

        var shortJump = NESPlayerPhysics()
        shortJump.startJump()
        shortJump.update(horizontalIntent: 0, jumpHeld: false, isAirborne: true)
        expectNear(shortJump.velocity.dy,
                   NESPlayerPhysics.Constants.jumpShortVelocity
                       + NESPlayerPhysics.Constants.gravityPerFrame,
                   "jump cut occurs before gravity")

        var lateRelease = NESPlayerPhysics()
        lateRelease.startJump()
        for _ in 0..<12 {
            lateRelease.update(horizontalIntent: 0, jumpHeld: true, isAirborne: true)
        }
        let velocityBeforeRelease = lateRelease.velocity.dy
        lateRelease.releaseJump()
        expectNear(lateRelease.velocity.dy,
                   velocityBeforeRelease,
                   "release below the cut threshold preserves velocity")
    }

    private static func testTerminalVelocityAndCollisions() {
        var physics = NESPlayerPhysics()
        physics.startJump()
        for _ in 0..<200 {
            physics.update(horizontalIntent: 0, jumpHeld: true, isAirborne: true)
        }
        expectNear(physics.velocity.dy,
                   NESPlayerPhysics.Constants.terminalFallVelocity,
                   "fall velocity is clamped")

        physics.hitCeiling()
        expectNear(physics.velocity.dy,
                   NESPlayerPhysics.Constants.ceilingBumpVelocity,
                   "ceiling bump velocity")

        physics.land()
        expectNear(physics.velocity.dy, 0, "landing clears vertical velocity")
    }

    private static func testForcedJumpAndDamage() {
        var forcedJump = NESPlayerPhysics()
        forcedJump.startJump(allowsEarlyRelease: false)
        forcedJump.update(horizontalIntent: 0, jumpHeld: false, isAirborne: true)
        expectNear(forcedJump.velocity.dy,
                   NESPlayerPhysics.Constants.jumpInitialVelocity
                       + NESPlayerPhysics.Constants.gravityPerFrame,
                   "forced jump ignores an unheld input")

        var damage = NESPlayerPhysics()
        damage.applyDamage(facingRight: true)
        expectNear(damage.velocity.dx,
                   -NESPlayerPhysics.Constants.damageHorizontalVelocity,
                   "damage travels away from a right-facing player")
        expectNear(damage.velocity.dy,
                   NESPlayerPhysics.Constants.damageVerticalVelocity,
                   "damage starts with its configured vertical velocity")

        damage.updateVerticalVelocity(jumpHeld: false, isAirborne: true)
        expectNear(damage.velocity.dy,
                   NESPlayerPhysics.Constants.damageVerticalVelocity
                       + NESPlayerPhysics.Constants.gravityPerFrame,
                   "damage knockback follows deterministic gravity")

        damage.land()
        expectNear(damage.velocity.dy, 0, "landing clears damage vertical velocity")

        damage.endDamage()
        expectNear(damage.velocity.dx, 0, "damage recovery clears horizontal knockback")

        damage.update(horizontalIntent: 0, jumpHeld: false, isAirborne: false)
        expectNear(damage.velocity.dx, 0, "standing remains still after damage recovery")
    }

    private static func expectNear(_ actual: CGFloat,
                                   _ expected: CGFloat,
                                   _ message: String,
                                   tolerance: CGFloat = 0.000_001) {
        if abs(actual - expected) > tolerance {
            fatalError("Failed: \(message). Expected \(expected), got \(actual)")
        }
    }
}
