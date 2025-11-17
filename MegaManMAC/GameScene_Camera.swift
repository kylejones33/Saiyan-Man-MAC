//
//  GameScene_Camera.swift
//  MegaManMAC
//
//  Created by Kyle Mocca on 12/1/21.
//  Copyright © 2021 Kyle Mocca. All rights reserved.
//

import Foundation
import SpriteKit

extension GameScene {
    
    func initCamera() {
        spriteCam = SKCameraNode()
        spriteCam?.position = CGPoint(x: self.frame.midX*SCALEVALUEX , y: self.frame.midY*SCALEVALUEY)
        spriteCam?.xScale = SCALEVALUEX
        spriteCam?.yScale = SCALEVALUEY
        addChild(spriteCam!)
        camera = spriteCam
    }
    
    func updateGokuCamera() {
        
        let isDescending = (goku.physicsBody?.velocity.dy ?? 0) < 0
        if isDescending {
        Floors: switch true {
        
    case goku.position.y < 0 && goku.position.y >= -240:
        if level == -1 {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -1
        }
    case goku.position.y < -1*(240) && goku.position.y >= -2*(240):
        if level == -2 || (self.camera?.position.y)! < CGFloat(-3*(240)+120) {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -2
        }
    case goku.position.y < -2*(240) && goku.position.y >= -3*(240):
        
        if level == -3 || (self.camera?.position.y)! < CGFloat(-4*(240)+120) {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -3
        }
    case goku.position.y < -3*(240) && goku.position.y >= -4*(240):
        if level == -4 || (self.camera?.position.y)! < CGFloat(-5*(240)+120) {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -4
        }
    case goku.position.y < -4*(240) && goku.position.y >= -5*(240):
        if level == -5 || (self.camera?.position.y)! < CGFloat(-6*(240)+120) {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -5
        }
    case goku.position.y < -5*(240) && goku.position.y >= -6*(240):
        if level == -6 || (self.camera?.position.y)! < CGFloat(-7*(240)+120) {
            break Floors
        } else {
            print("Switch Floors to -6")
            moveCamBetweenFloors(camYValue: -240)
            level = -6
        }
    case goku.position.y < -6*(240) && goku.position.y >= -7*(240):
        if level == -7 || (self.camera?.position.y)! < CGFloat(-8*(240)+120) {
            break Floors
        } else {
            print("Switch Floors to -7")
            moveCamBetweenFloors(camYValue: -240)
            level = -7
        }
    case goku.position.y < -7*(240) && goku.position.y >= -8*(240):
        if level == -8 || (self.camera?.position.y)! < CGFloat(-9*(240)+120) {
            break Floors
        } else {
            print("Switch Floors to -8")
            moveCamBetweenFloors(camYValue: -240)
            level = -8
        }
    case goku.position.y < -8*(240) && goku.position.y >= -9*(240):
        if level == -9 {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -9
        }
    case goku.position.y < -9*(240) && goku.position.y >= -10*(240):
        if level == -10 {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -10
        }
    case goku.position.y < -10*(240) && goku.position.y >= -11*(240):
        if level == -11 {
            break Floors
        } else {
            print("Switch Floors")
            moveCamBetweenFloors(camYValue: -240)
            level = -12
        }
    default:
        break
    }
        }
        
        if hasCamAction == true {
            return
        }
        
        if level == 1 && goku.position.x >= self.frame.midX*SCALEVALUEX && goku.position.x <= MAX_MAP_X-(self.frame.midX*SCALEVALUEY) {
            spriteCam?.position.x = goku.position.x
        } else if level == -7 && goku.position.x >= 1665 && goku.position.x <= 2688 {
            spriteCam?.position.x = goku.position.x
        }
        
    }
    
    func setActionCam() {
        
        for node in self.children {
            if let aCam: SKCameraNode = node as? SKCameraNode {
                camera = aCam
                camera?.position = (spriteCam?.position)! //CGPoint(x: self.frame.midX*SCALEVALUE , y: self.frame.midY*SCALEVALUE)
                camera?.xScale = SCALEVALUEX
                camera?.yScale = SCALEVALUEY
            }
        }
    }
    
    func moveCamBetweenFloors(camYValue: CGFloat) {
        
        //Freeze the sprite and set the main camera to the sprite camera
        print("ARE YOU GOING TO SWITCH?")
        if self.level == -7.0 {
            print("SHOULD NOT DO ANYTHING")
            return
        }
        let freeze = SKAction.run {
            self.downKeys.removeAll()
            self.goku.physicsBody?.isDynamic = false
            
            self.hasCamAction = true
            self.setActionCam()
            print(self.level)
        }
        
        var camActions = SKAction()
        
        camActions = SKAction.moveBy(x: 0, y: camYValue, duration: 1)
        camActions.timingMode = .easeInEaseOut
        
        let moveCamDown = SKAction.run {self.camera?.run(camActions)}
        
        //Unfreeze the sprite and set the main camera back to the sprite camera
        let unFreeze = SKAction.run {
             
            self.goku.physicsBody?.isDynamic = true;
            self.goku.isPaused = false
            
            self.hasCamAction = false
            self.spriteCam?.position = (self.camera?.position)!
            self.camera = self.spriteCam
            
            if camYValue > 0 {
                self.goku.physicsBody?.applyImpulse(CGVector(dx: 0, dy: 50))
            }
        }
        
        run(SKAction.sequence([freeze, moveCamDown, SKAction.wait(forDuration: 1), unFreeze]))
        
        
    }
    
    func camShift() {
        
        let shiftCamAction = SKAction.moveTo(y: (camera?.position.y)!-384, duration: 1)
        camera?.run(shiftCamAction)
    }
}
