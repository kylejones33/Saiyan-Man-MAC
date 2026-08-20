//
//  NESPlayerPhysics.swift
//  MegaManMAC
//

import CoreGraphics

/// Deterministic, frame-based Mega Man 2 movement expressed in SpriteKit points.
struct NESPlayerPhysics {
    struct Constants {
        private static let horizontalScale: CGFloat = 1.8
        private static let verticalScale: CGFloat = 1.2

        static let framesPerSecond: CGFloat = 60.0

        static let jumpInitialVelocity: CGFloat = 4.87109375 * verticalScale
        static let gravityPerFrame: CGFloat = -0.25 * verticalScale
        static let terminalFallVelocity: CGFloat = -12.0 * verticalScale
        static let jumpCutThreshold: CGFloat = 2.12109375 * verticalScale
        static let jumpShortVelocity: CGFloat = 1.0 * verticalScale
        static let ceilingBumpVelocity: CGFloat = -0.25 * verticalScale

        static let walkSpeed: CGFloat = 1.375 * horizontalScale
        static let walkAccelerationFrames = 7
        static let walkAccelerationSpeed: CGFloat = 0.125 * horizontalScale
        static let walkDecelerationFrames = 8
        static let walkDecelerationSpeed: CGFloat = 0.5 * horizontalScale
        static let airSpeed: CGFloat = 1.3125 * horizontalScale

        static let damageHorizontalVelocity: CGFloat = 1.0 * horizontalScale
        static let damageVerticalVelocity: CGFloat = 2.0 * verticalScale
    }

    private(set) var velocity = CGVector.zero

    private var horizontalIntent: CGFloat = 0
    private var accelerationFrames = 0
    private var decelerationFrames = 0
    private var lastGroundDirection: CGFloat = 0
    private var allowsEarlyJumpRelease = true

    mutating func update(horizontalIntent: CGFloat,
                         jumpHeld: Bool,
                         isAirborne: Bool) {
        self.horizontalIntent = normalized(horizontalIntent)
        updateHorizontalVelocity(isAirborne: isAirborne)
        updateVerticalVelocity(jumpHeld: jumpHeld, isAirborne: isAirborne)
    }

    mutating func updateVerticalVelocity(jumpHeld: Bool, isAirborne: Bool) {
        guard isAirborne else {
            velocity.dy = max(0, velocity.dy)
            return
        }

        if allowsEarlyJumpRelease {
            applyJumpCutIfNeeded(jumpHeld: jumpHeld)
        }
        velocity.dy += Constants.gravityPerFrame
        velocity.dy = max(velocity.dy, Constants.terminalFallVelocity)

        if velocity.dy <= Constants.jumpCutThreshold {
            allowsEarlyJumpRelease = true
        }
    }

    mutating func startJump(allowsEarlyRelease: Bool = true) {
        allowsEarlyJumpRelease = allowsEarlyRelease
        velocity.dy = Constants.jumpInitialVelocity
    }

    mutating func releaseJump() {
        if allowsEarlyJumpRelease {
            applyJumpCutIfNeeded(jumpHeld: false)
        }
    }

    mutating func land() {
        velocity.dy = 0
        allowsEarlyJumpRelease = true
        accelerationFrames = Constants.walkAccelerationFrames
        decelerationFrames = 0

        if horizontalIntent != 0 {
            lastGroundDirection = horizontalIntent
        }
    }

    mutating func hitCeiling() {
        velocity.dy = Constants.ceilingBumpVelocity
        allowsEarlyJumpRelease = true
    }

    mutating func stop() {
        velocity = .zero
    }

    mutating func applyDamage(facingRight: Bool) {
        velocity.dx = (facingRight ? -1 : 1) * Constants.damageHorizontalVelocity
        velocity.dy = Constants.damageVerticalVelocity
    }

    mutating func endDamage() {
        velocity.dx = 0
        accelerationFrames = 0
        decelerationFrames = Constants.walkDecelerationFrames
        lastGroundDirection = 0
    }

    func velocityInPointsPerSecond() -> CGVector {
        return CGVector(dx: velocity.dx * Constants.framesPerSecond,
                        dy: velocity.dy * Constants.framesPerSecond)
    }

    private func normalized(_ intent: CGFloat) -> CGFloat {
        if intent == 0 {
            return 0
        }
        return intent > 0 ? 1 : -1
    }

    private mutating func updateHorizontalVelocity(isAirborne: Bool) {
        if isAirborne {
            velocity.dx = horizontalIntent * Constants.airSpeed
        } else if horizontalIntent == 0 {
            applyGroundDeceleration()
        } else {
            applyGroundAcceleration(direction: horizontalIntent)
        }
    }

    private mutating func applyGroundAcceleration(direction: CGFloat) {
        if direction != lastGroundDirection {
            accelerationFrames = 0
        }

        lastGroundDirection = direction
        if accelerationFrames < Constants.walkAccelerationFrames {
            velocity.dx = direction * Constants.walkAccelerationSpeed
            accelerationFrames += 1
        } else {
            velocity.dx = direction * Constants.walkSpeed
        }
        decelerationFrames = 0
    }

    private mutating func applyGroundDeceleration() {
        guard abs(velocity.dx) > 0.01,
              decelerationFrames < Constants.walkDecelerationFrames else {
            velocity.dx = 0
            decelerationFrames = Constants.walkDecelerationFrames
            accelerationFrames = 0
            return
        }

        let direction: CGFloat = velocity.dx >= 0 ? 1 : -1
        velocity.dx = direction * Constants.walkDecelerationSpeed
        decelerationFrames += 1
        accelerationFrames = 0
    }

    private mutating func applyJumpCutIfNeeded(jumpHeld: Bool) {
        if !jumpHeld && velocity.dy > Constants.jumpCutThreshold {
            velocity.dy = Constants.jumpShortVelocity
        }
    }
}
