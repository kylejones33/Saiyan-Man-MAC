//
//  GameScene_GokuActions.swift
//  MegaManMAC
//
//  Created by Kyle Mocca on 12/1/21.
//  Copyright © 2021 Kyle Mocca. All rights reserved.
//

import Foundation
import SpriteKit

extension GameScene {
    
    func gokuShoot() {
        if downKeys.contains("j") { //|| goku.mmActions.contains(.charging) || self.childNode(withName: "LargeBuster") != nil
            return
        }
        downKeys.insert("j")
        
        if goku.weapons.contains(.largeBuster) {
            addLargeBuster()
            goku.mmActions.insert(.chargingLargeBuster)
        } else {
            addGokuBuster()
        }
        
        //Determine which goku sprite state should be entered based on the currentstate after pressing 'j'
        updateGokuShootingBusterState()
    }
    
    func gokuParry() {
        if downKeys.contains("l") || goku.mmActions.contains(.charging) || self.childNode(withName: "LargeBuster") != nil {
            return
        }
        downKeys.insert("l")
        goku.mmActions.insert(.parryMode)
        updateGokuShootingBusterState()
    }
    
    func gokuLargeBuster() {
        if goku.mmActions.contains(.shooting) || goku.mmActions.contains(.takingDamage) || goku.stateMachine.currentState == goku.stateMachine.state(forClass: Charging.self){
            return
        }
        
        if goku.weapons.contains(.largeBuster) {
            goku.weapons.remove(.largeBuster)
        } else {
            goku.weapons.insert(.largeBuster)
        }
    }
    
    func addGokuParry(at point: CGPoint) {
        //Create the default standing MM Sprite using SKTexture
        let parryEffect = SKEmitterNode(fileNamed: "Parry.sks")
        parryEffect?.name = "parry"
        
        //Parry Position
        var parryPositionX: CGFloat = 15
        var parryPositionY: CGFloat = -12
        
        if goku.mmActions.contains(.dashing) {
            parryPositionX = parryPositionX + 5
            parryPositionY = parryPositionY - 5
        }
        
        if goku.mmActions.contains(.jumping) {
            parryPositionY = parryPositionY + 5
        }
        
        run(SKAction.playSoundFileNamed("parry.wav", waitForCompletion: false))
        if (goku.xScale >= 0.33) {
            parryEffect!.position = point//CGPoint(x: goku.position.x + parryPositionX, y: goku.position.y + parryPositionY)
            let addEmitterAction = SKAction.run({self.addChild(parryEffect!)})
            let parryGroup = SKAction.group([addEmitterAction, SKAction.run {
                print("parrying")
            }])
            let wait = SKAction.wait(forDuration: TimeInterval(1))
            let remove = SKAction.group([SKAction.run({parryEffect!.removeFromParent()}), SKAction.run {
                print("remove parry")
            }])
            let sequence = SKAction.sequence([parryGroup, wait, remove])
            self.run(sequence)
            
        } else if goku.xScale <= -0.33 {
            parryEffect!.position = point//CGPoint(x: goku.position.x - parryPositionX, y: goku.position.y + parryPositionY)
            let addEmitterAction = SKAction.run({self.addChild(parryEffect!)})
            let parryGroup = SKAction.group([addEmitterAction, SKAction.run {
                self.goku.parryHitBox.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.parryCategory
                print("parrying")
            }])
            let wait = SKAction.wait(forDuration: TimeInterval(1))
            let remove = SKAction.group([SKAction.run({parryEffect!.removeFromParent()}), SKAction.run {
                self.goku.parryHitBox.physicsBody?.categoryBitMask = 0 //0
                print("remove parry")
            }])
            let sequence = SKAction.sequence([parryGroup, wait, remove])
            self.run(sequence)
            
        }
    }
    
    func addGokuBuster() {
        //Create the default standing MM Sprite using SKTexture
        let busterTexture = SKTexture(image: #imageLiteral(resourceName: "buster"))
        let buster = SKSpriteNode(texture: busterTexture)
        
        buster.setScale(0.33)
        buster.name = "Buster"
        
        //Buster Position
        var busterPositionX: CGFloat = 15
        var busterPositionY: CGFloat = -12
        
        if goku.mmActions.contains(.dashing) {
            busterPositionX = busterPositionX + 5
            busterPositionY = busterPositionY - 5
        }
        
        if goku.mmActions.contains(.jumping) {
            busterPositionY = busterPositionY + 5
        }
        
        //Buster Attributes
        var busterSpeed: TimeInterval
        busterSpeed = 1.5
        
        //Set particle's physicsbody
        buster.physicsBody = SKPhysicsBody(circleOfRadius: 5)
        buster.physicsBody?.categoryBitMask = Goku.PhysicsCategory.weaponCategory
        buster.physicsBody?.collisionBitMask = PhysicsCategory.enemyCategory
        buster.physicsBody?.contactTestBitMask = PhysicsCategory.enemyCategory
        buster.physicsBody?.linearDamping = 0
        buster.physicsBody?.affectedByGravity = false
        buster.physicsBody?.mass = 0.00001
        buster.zPosition = 1
        
        run(SKAction.playSoundFileNamed("Buster1.wav", waitForCompletion: false))
        if (goku.xScale >= 0.33) {
            buster.position = CGPoint(x: goku.position.x + busterPositionX, y: goku.position.y + busterPositionY)
            buster.run(SKAction.moveBy(x: 300, y: 0, duration: TimeInterval(busterSpeed)), completion: {self.removeChildren(in: [buster])})
            addChild(buster)
            
        } else if goku.xScale <= -0.33 {
            buster.position = CGPoint(x: goku.position.x - busterPositionX, y: goku.position.y + busterPositionY)
            buster.run(SKAction.moveBy(x: -300, y: 0, duration: TimeInterval(busterSpeed)), completion: {self.removeChildren(in: [buster])})
            addChild(buster)
            
        }
    }
    
    func addLargeBuster() {
        goku.mmActions.insert(.chargingLargeBuster)
        
        largeBuster = SKEmitterNode(fileNamed: "ChargeBuster.sks")!
//        largeBuster?.targetNode = self.scene
        
        //Large Buster Position
        var largePositionX: CGFloat = 25
        var largePositionY: CGFloat = -10
        
        if goku.mmActions.contains(.dashing) {
            largePositionX = largePositionX + 10
            largePositionY = largePositionY - 0
        }
        
        largeBuster.name = "LargeBuster"

        //Set particle's physicsbody
        largeBuster.physicsBody = SKPhysicsBody(circleOfRadius: 10)
        largeBuster.physicsBody?.categoryBitMask = Goku.PhysicsCategory.weaponCategory
        largeBuster.physicsBody?.collisionBitMask = PhysicsCategory.enemyCategory
        largeBuster.physicsBody?.contactTestBitMask = PhysicsCategory.enemyCategory
        largeBuster.physicsBody?.linearDamping = 0
        largeBuster.physicsBody?.mass = 0.01
        largeBuster.physicsBody?.affectedByGravity = false
        largeBuster.zPosition = 0
        let chargeSFX = SKAction.playSoundFileNamed("chargeBeam.wav", waitForCompletion: true)
        
        run(chargeSFX, withKey: "chargeSFX")
        if (goku.xScale >= 0.33) {
            largeBuster.position = CGPoint(x: goku.position.x + largePositionX, y: goku.position.y + largePositionY)
            addChild(largeBuster)
        } else if goku.xScale <= -0.33 {
            largeBuster.position = CGPoint(x: goku.position.x - largePositionX, y: goku.position.y + largePositionY)
            addChild(largeBuster)
        }
    }
    
    func fireLargeBuster() {
        //Charge Buster Attributes
        var largeBusterSpeed: TimeInterval
        largeBusterSpeed = 0.8
        
        run(SKAction.playSoundFileNamed("kiblast.wav", waitForCompletion: false))
        if (goku.xScale >= 0.33) {
            largeBuster.run(SKAction.move(by: CGVector(dx: 300, dy: 0), duration: 0.5), completion: {self.removeChildren(in: [self.childNode(withName: "LargeBuster")!])})
        } else if goku.xScale <= -0.33 {
            largeBuster.run(SKAction.move(by: CGVector(dx: -300, dy: 0), duration: 0.5), completion: {self.removeChildren(in: [self.childNode(withName: "LargeBuster")!])})
        }
    }
    
    func addUltraInstinct() {
        
        let fadeOut = SKAction.fadeAlpha(to: 0.1, duration: 0.1)
        let fadeIn = SKAction.fadeAlpha(to: 1, duration: 0.5)
        let flashAction = SKAction.sequence([fadeOut, SKAction.wait(forDuration: 1), fadeIn])
        let flash = SKAction.repeat(flashAction, count: 1)
        
        let UITransform = SKEmitterNode(fileNamed: "TransformUI.sks")
        UITransform?.name = "UIEffect"
        UITransform?.zPosition = -1
        UITransform?.position = CGPoint(x: 0, y: -25)
        UITransform?.setScale(1.5)
        goku.addChild(UITransform!)
        UITransform?.run(SKAction.wait(forDuration: 5))
        goku.run(flash)
        
        goku.lightingBitMask = PhysicsCategory.playerCategory
        goku.shadowedBitMask = PhysicsCategory.playerCategory
        
        goku.UIAura?.setScale(3)
        goku.UIAura?.zPosition = -1
        goku.UIAura?.position = CGPoint(x: 0, y: -33)
        goku.addChild(goku.UIAura!)
        
        goku.UILight.categoryBitMask = PhysicsCategory.playerCategory
        goku.UILight.lightColor = NSColor.white
        goku.UILight.ambientColor = NSColor.white
        goku.UILight.shadowColor = NSColor.white
        goku.UILight.falloff = 0
        goku.UILight.zPosition = -1
        
        let light1 = SKAction.run {self.goku.UILight.lightColor = NSColor.white.withAlphaComponent(0.1)}
        let light2 = SKAction.run {self.goku.UILight.lightColor = NSColor.white.withAlphaComponent(0.6)}
        let light3 = SKAction.run {self.goku.UILight.lightColor = NSColor.white.withAlphaComponent(0.9)}
        let wait = SKAction.wait(forDuration: 0.07)
        
        let lightAction = SKAction.sequence([light1, wait, wait, light2, wait, wait, light3, wait, light2, wait, wait])
        let light = SKAction.repeatForever(lightAction)
        
        goku.UILight.run(light)
        goku.addChild(goku.UILight)
    }
    
    func removeUltraInstinct() {
        goku.removeChildren(in: [goku.UIAura!, goku.UILight, goku.childNode(withName: "UIEffect")!])
        
    }
    
    func UIMovement() {
        
        let fadeOut = SKAction.fadeAlpha(to: 0.0, duration: 0.0)
        let UIMove = SKEmitterNode(fileNamed: "UIMove.sks")
        UIMove?.setScale(0.33)
        
        UIMove?.name = "UIMove"
        UIMove?.zPosition = -1
        UIMove?.position = CGPoint(x: 0, y: -5)
        UIMove?.particleTexture = goku.texture
        
        if goku.mmActions.contains(.faceRight) {
            UIMove?.xScale = abs((UIMove?.xScale)!) * 1
        } else {
            UIMove?.xScale = abs((UIMove?.xScale)!) * -1
        }
        
        UIMove?.position = goku.position
        
        
        goku.run(fadeOut)
        if let effect = UIMove {
            addChild(effect)
        }
        goku.UILight.isHidden = true
    }
    
    func stopUIMovement() {
        
        let fadeIn = SKAction.fadeAlpha(to: 1, duration: 0.1)
        goku.run(fadeIn, completion: {
            self.enumerateChildNodes(withName: "UIMove") { node, _ in
                node.removeFromParent()
            }
        })
        goku.UILight.isHidden = false
    }
    
    func gokuUI() {
        if goku.childNode(withName: "UIEffect") != nil {
            if (goku.childNode(withName: "UIEffect")?.hasActions())! || inTransition || goku.mmActions.contains(.takingDamage) || goku.stateMachine.currentState == goku.stateMachine.state(forClass: Charging.self){
                return
            }
        }
        
        if goku.children.contains(goku.UILight) {
            removeUltraInstinct()
            return
        } else {
            addUltraInstinct()
            run(SKAction.sequence([SKAction.run(pauseMusic), SKAction.playSoundFileNamed("UITransform.mp3", waitForCompletion: true), SKAction.run {
                self.startMusic()
                self.stageMusic.run(SKAction.pause())
                do {
                    try self.playAudio(name: "Final Death", type: "mp3")
                }catch {
                    print("Error")
                }
            }]))
        }
    }
}
