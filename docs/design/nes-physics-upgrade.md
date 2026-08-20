# NES-Style Player Physics Upgrade

- Status: Implemented
- Target: `Goku` player movement in the macOS SpriteKit game
- Scope: Physics alignment and removal of the GameplayKit state runtime
- Source baseline: Mega Man 2 / Rockman 2 movement data

## Summary

This upgrade brings the `Goku` movement path closer to Mega Man 2's frame-based physics while preserving the current SpriteKit collision bodies, state definitions, animation system, and gameplay scaling. GameplayKit's state runtime is replaced by a small project-owned state engine with compatible transition semantics.

`Goku.nesVelocity` is a read-only view of the movement source of truth, `updateNESPhysics(horizontalIntent:jumpHeld:)` is the per-frame entry point, and SpriteKit continues to integrate the committed body velocity. The implementation corrects gravity, ground timing, direction reversal, and jump-cut order without retaining a second movement system.

## Why this change

The legacy implementation drifted from the intended Mega Man 2 baseline in these areas:

1. Vertical gravity is multiplied by `0.45`, producing a floatier, taller jump.
2. Ground acceleration lasts four frames instead of seven.
3. Ground deceleration lasts six frames instead of eight.
4. The short-jump clamp runs after gravity instead of before it.
5. Reversing direction at full ground speed bypasses the acceleration phase.
6. GameplayKit owns player-state transitions even though the game uses only a small subset of its API.

These differences make the character start and stop too quickly and make jump timing less predictable relative to the reference game.

## Goals

- Reproduce the characteristic Mega Man 2 full-jump and tap-jump shapes.
- Use seven-frame ground acceleration and eight-frame ground deceleration phases.
- Preserve immediate, constant-speed horizontal correction in the air.
- Keep one authoritative player velocity path.
- Retain the project's existing horizontal and vertical presentation scales.
- Make the behavior measurable with frame-sequence tests and a short manual test matrix.

## Non-goals

- Bit-exact emulation of NES 8.8 fixed-point overflow or rounding.
- Replacing SpriteKit physics or collision resolution.
- Reworking input bindings, animations, camera behavior, dash states, or transformation rules.
- Retuning damage feel beyond the explicit deterministic knockback migration described below.
- Retuning sprite sizes, collision masks, room geometry, or camera scale.
- Renaming legacy player states or changing their transition allowlists.

## Reference model and units

The reference game updates movement at 60 logic frames per second and represents speeds as 8.8 fixed-point values. This project stores an equivalent velocity in points per logic frame, applies presentation scaling, then multiplies by 60 when assigning `SKPhysicsBody.velocity`, whose unit is points per second.

```text
NES value (pixels/frame)
        × presentation scale
        = nesVelocity (points/logic frame)
        × 60
        = SKPhysicsBody.velocity (points/second)
```

This design keeps that conversion boundary in `commitNESVelocity()`.

### Canonical constants

| Behavior | NES fixed-point | Baseline per frame | Runtime value with current scale |
| --- | ---: | ---: | ---: |
| Initial jump velocity | `+0x04.DF` | `+4.87109375` | `+5.8453125` Y |
| Gravity | `-0x00.40` | `-0.25` | `-0.30` Y |
| Terminal fall velocity | `-0x0C.00` | `-12.0` | `-14.4` Y |
| Jump-cut threshold | `+0x02.1F` | `+2.12109375` | `+2.5453125` Y |
| Short-jump velocity | `+0x01.00` | `+1.0` | `+1.2` Y |
| Ground walk speed | `0x01.60` | `1.375` | `2.475` X |
| Ground acceleration phase | `0x00.20` | `0.125` for 7 frames | `0.225` X for 7 frames |
| Ground deceleration phase | `0x00.80` | `0.5` for 8 frames | `0.9` X for 8 frames |
| Air speed | `0x01.50` | `1.3125` | `2.3625` X |
| Ceiling bump velocity | `-0x00.40` | `-0.25` | `-0.30` Y |

Current presentation scales are `horizontalScale = 1.8` and `verticalScale = 1.2`.

> Note: in 8.8 fixed-point, `0x00.80` is `128 / 256 = 0.5`. The ground deceleration speed therefore remains `0.5 * horizontalScale`; `0.8 * horizontalScale` would not match the source value.

## Current architecture

```text
Keyboard state in GameScene
        │
        ├─ state-machine transitions call jump()
        │                              │
        │                              └─ startNESJump()
        │
        └─ updateGokuJump()
                  │
                  └─ updateNESPhysics(horizontalIntent:jumpHeld:)
                              │
                              ├─ horizontal rules
                              ├─ vertical rules
                              └─ commitNESVelocity()
                                          │
                                          └─ SKPhysicsBody + collision callbacks
                                                     │
                                                     ├─ landedOnGround()
                                                     └─ bumpCeiling()
```

Ownership remains split as follows:

| Responsibility | Owner |
| --- | --- |
| Keyboard intent, update loop, and transition suppression | `GameScene.swift` |
| Movement constants and deterministic frame rules | `NESPlayerPhysics.swift` |
| SpriteKit integration and gameplay exceptions | `Goku.swift` |
| Jump initiation from gameplay states | `GokuStateMachine.swift` → `Goku.jump()` |
| Floor, roof, and wall classification | `GameScene.swift` |
| Final body velocity conversion | `Goku.commitNESVelocity()` |

### Project-owned state engine

`GameStateMachine.swift` replaces GameplayKit across the app. Existing Goku and Mega Man state classes keep their transition tables and callbacks, but inherit from `GameState` and `GameStateMachine`.

The replacement preserves the relied-upon behavior:

- states are registered and looked up by exact concrete type;
- an unregistered or disallowed transition returns `false` without changing state;
- self-transitions are allowed when the current state's transition table allows them;
- exit runs while the source is current, then the destination becomes current before entry runs;
- the state-machine back-reference is weak;
- frame updates are forwarded to the current state unchanged.

## Implemented behavior

### Logic tick order

For each 60 Hz player-physics tick:

1. Read horizontal intent (`-1`, `0`, or `+1`) and whether jump is held.
2. Let state transitions initiate a jump through `startNESJump()` when allowed.
3. Resolve horizontal velocity:
   - airborne with direction: set constant `airSpeed`;
   - airborne without direction: set X velocity to zero;
   - grounded with direction: apply the seven-frame acceleration phase, then full walk speed;
   - grounded without direction: apply the eight-frame deceleration phase, then zero.
4. If airborne and jump is released while Y velocity is above the cut threshold, set Y velocity to the short-jump value.
5. Apply gravity and clamp to terminal fall velocity.
6. Convert the per-frame velocity to points per second and assign it to the SpriteKit body.
7. Let SpriteKit integrate the body and report contacts.
8. Let collision handlers reset grounded or ceiling-bump state.

Applying the jump cut before gravity makes the release frame deterministic and matches the intended rule ordering. SpriteKit still owns integration, so this pass targets behavioral parity rather than the NES engine's exact sub-frame integration order.

### Ground acceleration

When grounded input begins or reverses direction:

- Reset the acceleration counter.
- Use `0.125 * horizontalScale` for seven input frames.
- Use `1.375 * horizontalScale` from the eighth input frame onward.
- Reset the deceleration counter while input is active.

Landing behavior continues to initialize the acceleration counter to the completed state. This preserves horizontal momentum when landing with held input. Any change to that policy is a separate feel decision and should not be bundled into this alignment pass.

### Ground deceleration

When grounded input is released:

- Preserve the last horizontal sign.
- Use `0.5 * horizontalScale` for eight frames.
- Set X velocity to zero after the eighth frame.
- Reset the acceleration counter during deceleration.

### Air control

While airborne:

- Left or right input sets X velocity immediately to `±1.3125 * horizontalScale`.
- Neutral or conflicting left-and-right input sets X velocity to zero immediately.
- Reversing direction changes the sign immediately, including while falling.

No inertia is added in this pass.

### Vertical motion

- Jump start sets Y velocity to `4.87109375 * verticalScale`.
- Releasing jump while rising faster than `2.12109375 * verticalScale` clamps Y velocity to `1.0 * verticalScale` before gravity.
- Gravity subtracts `0.25 * verticalScale` each airborne tick.
- Falling clamps at `-12.0 * verticalScale`.
- A ceiling collision sets Y velocity to `-0.25 * verticalScale` and marks the player airborne.
- A floor collision marks the player grounded and clears Y velocity.

## Source-of-truth rules

- `nesVelocity` is the only per-frame player movement velocity.
- `commitNESVelocity()` is the only normal player-movement write to `SKPhysicsBody.velocity`.
- `startNESJump()` is the only normal jump-impulse writer.
- Collision callbacks may correct `nesVelocity` through `landedOnGround()` and `bumpCeiling()`.
- Damage knockback may set `nesVelocity` explicitly as an exceptional gameplay state.
- Existing animation and state flags may observe physics state but must not introduce a parallel SKAction-based movement path.

Legacy fields such as `jumpTimer`, `jumpPressed`, and `jumpCounter` remain until their state-machine and animation dependencies are audited. Removing them is cleanup, not a prerequisite for the physics correction.

Damage knockback is migrated from accumulating SpriteKit impulses to one explicit, facing-aware velocity. The configured horizontal and vertical values are then advanced by the same deterministic gravity path until landing; they are covered by the core frame tests.

## Implementation

### Physics model

`NESPlayerPhysics` contains the production constants, counters, and update ordering. `Goku` owns one model instance and commits its per-frame velocity to SpriteKit.

- Gravity is `-0.25 * verticalScale` with no weakening multiplier.
- Ground acceleration lasts seven frames, including after a direction reversal.
- Ground deceleration lasts eight frames at `0.5 * horizontalScale`.
- Jump release is evaluated against the threshold before gravity.
- The player body uses zero linear damping so SpriteKit does not alter committed speeds.
- `commitNESVelocity()` is the normal player-velocity write boundary.

### State runtime

`GameState` and `GameStateMachine` replace all compiled GameplayKit imports. The existing player-state files retain their names, transition allowlists, entry callbacks, and update callbacks.

### Deterministic verification

The pure physics and state runtimes are exercised through `scripts/test-core.sh`. Tests verify sequences rather than only checking constants:

- seven held ground-input frames followed by full speed;
- eight neutral ground frames followed by zero speed;
- held jump versus release-on-first-rising-frame jump;
- neutral air input and midair reversal;
- terminal fall clamp;
- ceiling bump followed by descent;
- landing reset followed by held-input movement.

### Optional fidelity work

Only pursue these after playtesting:

- Use a fixed-step accumulator if render callbacks are not reliably 60 Hz.
- Move to manual position integration if exact NES integration order is required.
- Replace floating-point state with 8.8 fixed-point arithmetic for bit-level parity.
- Audit and remove obsolete jump fields and alternative movement paths.

## Validation

### Automated frame-sequence checks

The implementation should make the following assertions possible:

| Scenario | Expected result |
| --- | --- |
| Ground direction held for frames 1–7 | X speed remains `0.125 * horizontalScale` |
| Ground direction held on frame 8 | X speed becomes `1.375 * horizontalScale` |
| Ground input released for frames 1–8 | X speed remains signed `0.5 * horizontalScale` |
| Ground input neutral after frame 8 | X speed becomes `0` |
| Air input neutral | X speed becomes `0` that tick |
| Air direction reversed | X speed changes immediately to the opposite `airSpeed` |
| Jump released above threshold | Y speed becomes `jumpShortVelocity + gravityPerFrame` for that tick |
| Long fall | Y speed never drops below `terminalFallVelocity` |
| Ceiling contact | Y speed becomes `ceilingBumpVelocity` and descent begins |

### Manual smoke test

Test in a room with a flat floor, a low ceiling, and enough vertical space for a full jump:

1. Hold jump and confirm the arc is lower and less floaty than the current build.
2. Tap jump and confirm a clearly shorter arc.
3. Start walking from rest and confirm the low-speed phase lasts seven frames.
4. Release movement from full speed and confirm the signed deceleration phase lasts eight frames.
5. Release horizontal input in the air and confirm lateral motion stops immediately.
6. Reverse direction while rising and falling and confirm immediate control.
7. Hit a ceiling and confirm the player begins descending without sticking.
8. Exercise gate transitions, damage knockback, floating, and transformations to check for regressions.

## Acceptance criteria

- Full jumps no longer visibly over-arc under the existing `verticalScale`.
- Tap jumps are consistently and visibly shorter than held jumps.
- Ground acceleration uses a seven-frame phase and reaches full speed on the following frame.
- Ground deceleration uses a signed `0.5 * horizontalScale` phase for eight frames, then stops.
- Air speed is constant while a direction is held and zero while horizontal input is neutral.
- Terminal fall and ceiling-bump behavior remain explicit.
- Player movement has no new direct `SKPhysicsBody.velocity` writer.
- Compiled Swift sources have no GameplayKit import or runtime linkage.
- The project-owned state machine passes transition-order and self-transition tests.
- Existing state transitions, damage, floating, transformation, collision, and gate behavior still function.

## Risks and mitigations

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Render rate differs from 60 Hz | Movement speed and counters drift | Confirm the view targets 60 FPS; add a fixed-step accumulator if needed |
| Contact count is used as grounded state | Wall contacts may be mistaken for ground | Keep this pass scoped; add floor-specific grounded tracking if playtests expose it |
| State transitions call `jump()` repeatedly | Jump start may depend on state timing | Preserve call sites and verify transition scenarios before cleanup |
| Stronger gravity changes collision timing | Low ceilings, gates, or camera thresholds may regress | Run the room-based smoke test and inspect transition rooms |
| Scaling hides reference parity | Raw NES values and runtime feel may diverge | Keep scales centralized and do not tune individual constants independently |

## Rollout and rollback

Ship the constant and ordering changes together behind a single commit so the physics baseline is internally consistent. If playtesting fails, revert that commit; do not compensate by independently weakening gravity or changing jump velocity. Record any desired presentation-scale tuning as a follow-up with before-and-after frame measurements.

## References

- [TASVideos: Rockman / Mega Man technical data](https://tasvideos.org/GameResources/NES/Rockman/Data.html)
