//
//  GameScene_Update.swift
//  MegaManMAC
//
//  Created by Kyle Mocca on 12/1/21.
//  Copyright © 2021 Kyle Mocca. All rights reserved.
//

import Foundation
import SpriteKit

extension GameScene {
    
    override func update(_ currentTime: TimeInterval) {
        
        goku.stateMachine.update(deltaTime: currentTime)
        updateGoku()
        updateGokuJump()
        updateGokuTimes()
        updateGokuCamera()
                
        updateWeaponsOnScreen()
        updateEnemies()
    }
    
    func updateWeaponsOnScreen() {
        
        if childNode(withName: "Buster") != nil {
            if camera?.contains(childNode(withName: "Buster")!) == false {
                childNode(withName: "Buster")?.removeFromParent()
            }
        }
    }
    
    func updateGokuJump() {
        let leftPressed = downKeys.contains("a")
        let rightPressed = downKeys.contains("d")
        var horizontalIntent: CGFloat = 0
        if leftPressed && !rightPressed {
            horizontalIntent = -1
        } else if rightPressed && !leftPressed {
            horizontalIntent = 1
        }
        let jumpHeld = downKeys.contains("k") && !inTransition
        goku.updateNESPhysics(horizontalIntent: horizontalIntent, jumpHeld: jumpHeld)
    }
    
    func updateGoku() {
        
        if goku.physicsBody?.allContactedBodies().count == 0 {
            goku.isFalling = true
            
            if goku.stateMachine.currentState == goku.stateMachine.state(forClass: DashingAndShooting.self) {
                goku.stateMachine.enter(DashingAndJumpingAndShooting.self)
            } else if goku.stateMachine.currentState == goku.stateMachine.state(forClass: Dashing.self) {
                goku.stateMachine.enter(DashingAndJumping.self)
            }  else if goku.stateMachine.currentState == goku.stateMachine.state(forClass: Standing.self) {
                goku.stateMachine.enter(Jumping.self)
            }
            
        } else {
            
        }
        
        //Update parry physics box location and test if weapons are in the parry hitbox
        if goku.parryHitBox.physicsBody?.allContactedBodies().count != 0 {
            if goku.mmActions.contains(.parryMode) {
                goku.parryHitBox.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.parryCategory
            }
        }
        
        
        goku.parryHitBox.position.x = 52
        goku.parryHitBox.position.y = -38
        
            
        if goku.mmActions.contains(.chargingLargeBuster) {
            if goku.mmActions.contains(.faceRight) {
                largeBuster.position.x = goku.position.x + 25
            } else {
                largeBuster.position.x = goku.position.x - 25
            }
            largeBuster.position.y = goku.position.y - 10
        }
        
    
        
    }
      
    func updateEnemies() {
        for node in children {
            if (node.name == "shotManBuster" || node.name == "metBuster") && !node.hasActions() {
                node.removeFromParent()
            }
        }
        
        for node in children {
            if node.name == "shotman" {
            guard let shotman = node as? ShotMan else { return }
                if abs(self.goku.position.x - shotman.position.x) < 200 && abs(self.goku.position.y - shotman.position.y) < 150 {
                    if shotman.action(forKey: "shotman") != nil {
                        shotman.action(forKey: "shotman")?.speed = 1
                    } else {
                        shotman.shotman()
                    }
                } else {
                    shotman.action(forKey: "shotman")?.speed = 0
                }
            } else if node.name == "enemy" {
                guard let met = node as? Met else { return }
                if abs(self.goku.position.x - met.position.x) < 100 && abs(self.goku.position.y - met.position.y) < 30 {
                    if met.action(forKey: "moveMet") != nil {
                        met.action(forKey: "moveMet")?.speed = 1
                    } else {
                        met.moveMet(gokuPosition: self.goku.position, metPosition: met.position)
                    }
                } else {
                    met.action(forKey: "moveMet")?.speed = 0
                }
                if met.action(forKey: "moveMet")?.speed == 0 {
                    met.removeAction(forKey: "moveMet")
                    met.texture = met.hideTexture
                }
            } else if node.name == "sniperRobot" {
                guard let sniperRobot = node as? SniperRobot else { return }
                if abs(self.goku.position.x - sniperRobot.position.x) < 350 && abs(self.goku.position.y - sniperRobot.position.y) < 350 {
                    if sniperRobot.action(forKey: "sniperRobot") != nil {
                        sniperRobot.action(forKey: "sniperRobot")?.speed = 1
                    } else {
                        sniperRobot.sniperRobot(gokuPosition: goku.position)
                    }
                } else {
                    sniperRobot.removeAllActions()
                }
            }
            
        }
    }
    
    func updateGokuTimes() {
        
    ShootParry: if !goku.mmActions.contains(.shooting) && !goku.mmActions.contains(.parryMode) {
        break ShootParry
    } else if goku.mmActions.contains(.shooting) && goku.weapons.contains(.largeBuster) {
        return
    } else if goku.mmActions.contains(.shooting) || goku.mmActions.contains(.parryMode) {
        goku.shotTimer = goku.shotTimer + 1
        if goku.shotTimer >= 20 {
            updateGokuShootingTexture()
            if goku.mmActions.contains(.shooting) {
            goku.mmActions.remove(.shooting)
            } else if goku.mmActions.contains(.parryMode) {
                goku.mmActions.remove(.parryMode)
            }
            goku.shotTimer = 0
        }
    }
        
    Damage: if !goku.mmActions.contains(.takingDamage) {
        break Damage
    } else if goku.mmActions.contains(.takingDamage) {
        if goku.mmActions.contains(.jumping) {
            return
        }
        goku.damageTimer = goku.damageTimer + 1
        if goku.damageTimer >= 30 {
            goku.stateMachine.enter(Standing.self)
            goku.mmActions.remove(.takingDamage)
            goku.damageTimer = 0
        }
    }
        
    Charging: if goku.stateMachine.currentState is Charging {
        goku.chargeTimer = goku.chargeTimer + 1
    }
        
    ChargeShot: if goku.isShootingChargeShot == false {
        break ChargeShot
    } else if goku.isShootingChargeShot == true {
        if goku.mmActions.contains(.jumping) {
            return
        }
        
        goku.chargeTimer = goku.chargeTimer + 1
        if goku.chargeTimer >= 70 {
            goku.stateMachine.enter(Standing.self)
            goku.isShootingChargeShot = false
            goku.chargeTimer = 0
        }
    }
        
    UI: if !goku.isUI {
        break UI
    } else if goku.isUI {
        if goku.texture == goku.standTexture {
            goku.texture = goku.standAndShootTexture
            goku.action(forKey: "Stand")?.speed = 0
        }
        goku.UITimer = goku.UITimer + 1
        if goku.UITimer >= 5 {
            goku.isUI = false
            stopUIMovement()
            goku.UITimer = 0
            if goku.texture == goku.standAndShootTexture {
                goku.texture = goku.standTexture
                goku.action(forKey: "Stand")?.speed = 1
            }
        }
    }
        
    }
    
    func updateGokuShootingBusterState() {
        switch goku.stateMachine.currentState {
        case is Standing:
            goku.stateMachine.enter(StandingAndShooting.self)
        case is Dashing:
            goku.stateMachine.enter(DashingAndShooting.self)
        case is Jumping:
            goku.stateMachine.enter(JumpingAndShooting.self)
        case is DashingAndJumping:
            goku.stateMachine.enter(DashingAndJumpingAndShooting.self)
        case is TakingDamage: return
        default:
            print("weird buster shooting state...")
        }
    }
    
    func updateGokuShootingTexture() {
        
        switch goku.stateMachine.currentState {
        case is JumpingAndShooting: goku.stateMachine.enter(Jumping.self)
        case is DashingAndShooting: goku.stateMachine.enter(Dashing.self)
        case is StandingAndShooting: goku.stateMachine.enter(Standing.self)
        case is DashingAndJumpingAndShooting: goku.stateMachine.enter(DashingAndJumping.self)
        case is FloatingAndShooting: goku.stateMachine.enter(Floating.self)
        case is Charging:
            self.goku.removeAction(forKey: "Charging")
            self.goku.stateMachine.enter(Standing.self)
            
        default:
            ()
        }
    }
}
