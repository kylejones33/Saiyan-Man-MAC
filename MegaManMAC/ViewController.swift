//
//  ViewController.swift
//  MegaManMAC
//
//  Created by Kyle Mocca on 5/10/18.
//  Copyright © 2018 Kyle Mocca. All rights reserved.
//

import Cocoa
import SpriteKit

class ViewController: NSViewController {

    @IBOutlet var skView: SKView!
    
    override func viewDidLoad() {
        super.viewDidLoad()

        if let view = self.skView {
            // Load the SKScene from 'GameScene.sks'
            if let scene = SKScene(fileNamed: "GameScene") {
                // Set the scale mode to scale to fit the window
                scene.scaleMode = .aspectFill
                
                // Present the scene
                view.presentScene(scene)
            }
            
            view.ignoresSiblingOrder = true
            view.preferredFramesPerSecond = 60
        
            view.showsFPS = true
            view.showsNodeCount = true
//            view.showsPhysics = true
        }
    }
}
