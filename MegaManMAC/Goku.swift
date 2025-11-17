//
//  MegaMan.swift
//  Saiyan Man
//
//  Created by Kyle Jones on 12/11/17.
//  Copyright © 2017 AngelGenie. All rights reserved.
//

import SpriteKit
import GameplayKit

extension SKSpriteNode {
    
    func addGlow(radius: Float = 50) {
        let effectNode = SKEffectNode()
        effectNode.shouldRasterize = true
        addChild(effectNode)
        effectNode.addChild(SKSpriteNode(texture: texture))
        effectNode.filter = CIFilter(name: "CIGaussianBlur", parameters: ["inputRadius":radius])
    }
}



class Goku: SKSpriteNode {
    
    struct PhysicsCategory {
        static let weaponCategory: UInt32 = 0x1 << 2
    }
    
    struct NESPhysics {
        private static let horizontalScale: CGFloat = 1.8
        private static let verticalScale: CGFloat = 1.2
        private static let gravityScale: CGFloat = 0.45
        static let framesPerSecond: CGFloat = 60.0
        static let jumpInitialVelocity: CGFloat = 4.87109375 * verticalScale
        static let gravityPerFrame: CGFloat = -0.25 * verticalScale * gravityScale
        static let terminalFallVelocity: CGFloat = -12.0 * verticalScale
        static let jumpCutThreshold: CGFloat = 2.12109375 * verticalScale
        static let jumpShortVelocity: CGFloat = 1.0 * verticalScale
        static let walkSpeed: CGFloat = 1.375 * horizontalScale
        static let walkAccelFrames = 4
        static let walkAccelPhaseSpeed: CGFloat = 0.125 * horizontalScale
        static let walkDecelFrames = 6
        static let walkDecelPhaseSpeed: CGFloat = 0.5 * horizontalScale
        static let airSpeed: CGFloat = 1.3125 * horizontalScale
        static let ceilingBumpVelocity: CGFloat = -0.25 * verticalScale
        static let damageHorizontalVelocity: CGFloat = 1.0 * horizontalScale
        static let damageVerticalVelocity: CGFloat = 2.0 * verticalScale
    }
    
    struct GokuInfo: Codable {
        var name: String
        var health: Int
        var UI: Bool
        
    }
    
    var stateMachine: GKStateMachine!
   
    var healthMeterValue = 28 {
        didSet {
            print(healthMeterValue)
        }
    }
    var healthMeter = SKSpriteNode()
    var meterTextures = [SKTexture]()
    
    var barrier = SKNode()
    
    enum Transformation {
        case base
        case SSG
        case UI
    }
    
    enum BusterChargeStatus {
        case charging
        case charged
        case shootingCharge
    }
    
    

    //var isShooting = false
    var isShootingChargeShot = false
    var isCharging = false
    var isSSG = false
    var isUI = false
    var isFalling = false
    //var isTakingDamage = false
    var isCharged = false
    var rightPressed = false
    var leftPressed = false
    var jumpPressed = false {
        didSet {
            print("Jump pressed is: \(jumpPressed)")
        }
    }
    var shootPressed = false
    
    
    var jumpForce: CGFloat = 0
    var shotTimer: Int = 0
    var chargeTimer: Int = 0
    var jumpTimer: Int = 0
    var jumpCounter: Int = 0
    var damageTimer: Int = 0
    var UITimer: Int = 0
    var currentContactPoint: CGPoint = CGPoint(x: 0, y: 0)
    
    var parryHitBox = SKShapeNode()
    
    var nesVelocity = CGVector(dx: 0, dy: 0)
    private var horizontalIntent: CGFloat = 0
    private var groundAccelFrames = 0
    private var groundDecelFrames = 0
    private var lastGroundDirection: CGFloat = 0
    
    let UIAura = SKEmitterNode(fileNamed: "MegamanAura.sks")
    let UILight = SKLightNode()
    
    var standTexture = SKTexture(image: #imageLiteral(resourceName: "gokuStanding"))
    var standAndShootTexture = SKTexture(image: #imageLiteral(resourceName: "gokuStandingShooting"))
    var jumpTexture = SKTexture(image: #imageLiteral(resourceName: "gokuJumping"))
    var jumpAndShootTexture = SKTexture(image: #imageLiteral(resourceName: "gokuJumpingShooting"))
    var blinkTexture = SKTexture(image: #imageLiteral(resourceName: "gokuBlinking"))
    var dashTexture = SKTexture(image: #imageLiteral(resourceName: "gokuDashing"))
    var dashShootTexture = SKTexture(image: #imageLiteral(resourceName: "gokuDashingShooting"))
    var floatTexture = SKTexture(image: #imageLiteral(resourceName: "gokuFloating"))
    var floatAndShootTexture = SKTexture(image: #imageLiteral(resourceName: "gokuFloatingShooting"))
    var leanTexture = SKTexture(image: #imageLiteral(resourceName: "gokuLeaning"))
    var damageTexture = SKTexture(image: #imageLiteral(resourceName: "gokuHit1"))
    var charge1Texture = SKTexture(image: #imageLiteral(resourceName: "gokuCharge1"))
    var charge2Texture = SKTexture(image: #imageLiteral(resourceName: "gokuCharge2"))
    var charge3Texture = SKTexture(image: #imageLiteral(resourceName: "gokuCharge3"))
    var fireChargedTexture = SKTexture(image: #imageLiteral(resourceName: "gokuFireCharged"))
    
    
    
    var mmActions: ActionOptions = []
    
    
    struct ActionOptions: OptionSet {
        let rawValue: Int
        
        static let jumping    = ActionOptions(rawValue: 1 << 0)
        static let dashingAndShooting    = ActionOptions(rawValue: 1 << 1)
        static let charging = ActionOptions(rawValue: 1 << 2)
        static let shooting   = ActionOptions(rawValue: 1 << 3)
        static let standing   = ActionOptions(rawValue: 1 << 4)
        static let floating   = ActionOptions(rawValue: 1 << 5)
        static let transforming   = ActionOptions(rawValue: 1 << 6)
        static let faceLeft = ActionOptions(rawValue: 1 << 7)
        static let faceRight = ActionOptions(rawValue: 1 << 8)
        static let dashing = ActionOptions(rawValue: 1 << 9)
        static let takingDamage = ActionOptions(rawValue: 1 << 10)
        static let chargingLargeBuster = ActionOptions(rawValue: 1 << 11)
        static let parryMode = ActionOptions(rawValue: 1 << 12)
        
        
        static let jumpingRight: ActionOptions = [.faceRight, .dashing, .jumping]
        static let jumpingLeft: ActionOptions = [.faceLeft, .dashing, .jumping]
    }
    
    var weapons: WeaponOptions = []
    
    
    struct WeaponOptions: OptionSet {
        let rawValue: Int
        
        static let largeBuster = WeaponOptions(rawValue: 1 << 0)
        
    }
    
    
    
    override init(texture: SKTexture?, color: NSColor, size: CGSize) {
        
        //Mandatory super.init()
        super.init(texture: texture, color: color, size: size)
        
        position = CGPoint(x: 125, y: 150)
        //Set the default size and position of the MM Sprite
        xScale = 0.33
        yScale = 0.33
        
        physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 15, height: 23), center: CGPoint(x: 0, y: -13))
        physicsBody?.usesPreciseCollisionDetection = true
        physicsBody?.restitution = 0
        physicsBody?.allowsRotation = false
        physicsBody?.affectedByGravity = false
        physicsBody?.isDynamic = true
        
        physicsBody?.mass = 0.1
        physicsBody?.categoryBitMask = GameScene.PhysicsCategory.playerCategory
        physicsBody?.collisionBitMask = GameScene.PhysicsCategory.wallCategory
        physicsBody?.contactTestBitMask = GameScene.PhysicsCategory.wallCategory | GameScene.PhysicsCategory.enemyCategory | PowerUp.PhysicsCategory.powerUpCategory
 
        name = "Goku"
        
        
        //Create meter textures and add them in the array
        getMeterTextures()
        
        faceRight()
        
        //Start megaman in the jumping pose
        mmActions.insert(.jumping)

        //Init stateMachine to start enter states for goku sprite
        stateMachine = GokuStateMachine(player: self)
        
        //Set the default state for Megaman
        stateMachine.enter(Jumping.self)
        
        
        //Always start MM facing right
        mmActions.insert(.faceRight)

        createParryHitBox()
        
        
    }
    
    func getPlist(withName name: String) -> [String]? {
        if  let path        = Bundle.main.path(forResource: "GokuInfo", ofType: "plist"),
            let xml         = FileManager.default.contents(atPath: path),
            let gokuInfo = try? PropertyListDecoder().decode(GokuInfo.self, from: xml) {
            print(gokuInfo.health)
        }
        
        return nil
    }
    
    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }
    
    func enterDefaultState() {
        self.stateMachine.enter(Standing.self)
    }
    
    func stand() {
        mmActions.insert(.standing)
        if mmActions.contains(.shooting) {
            texture = standAndShootTexture
        } else {
            texture = standTexture
            animateStanding()
        }

        
    }
    
    func animateStanding() {
        
        let wait = SKAction.wait(forDuration: 2)
        let blinkAction = SKAction.animate(with: [standTexture, blinkTexture], timePerFrame: 0.1, resize: false, restore: false).reversed()
        let standAction = SKAction.repeatForever(SKAction.sequence([wait, blinkAction]))
        run(standAction, withKey: "Stand")
    }
    
    func faceLeft() {
        mmActions.remove(.faceRight)
        xScale = -0.33
        mmActions.insert(.faceLeft)
    }
    
    func faceRight() {
        mmActions.remove(.faceLeft)
        xScale = 0.33
        mmActions.insert(.faceRight)
    }
    
    func dash() {
        mmActions.insert(.dashing)
        if mmActions.contains(.shooting) && mmActions.contains(.jumping) {
            texture = jumpAndShootTexture
        } else if mmActions.contains(.shooting) {
            texture = dashShootTexture
        } else if mmActions.contains(.jumping) {
            texture = jumpTexture
        } else {
            texture = dashTexture
        }
    }
    
    func jump(force _: CGFloat) {
        
        //Insert jumping action
        mmActions.insert(.jumping)
        
        if mmActions.contains(.shooting) {
            texture = jumpAndShootTexture
        } else {
            texture = jumpTexture
        }
        if isFalling {
            return
        }
        startNESJump()
        
    }
    
    func stopJump() {
        jumpPressed = false
        jumpTimer = 0
        if nesVelocity.dy > NESPhysics.jumpShortVelocity {
            nesVelocity.dy = NESPhysics.jumpShortVelocity
        }
    }
    
    func float() {
        
        //If MegaMan is transforming, then do nothing #Wait
        if mmActions.contains(.transforming) {
            return
        }
        
        let moveValue: CGFloat = 10
        
        //Create the action that will move megaman up in the air
        let moveUp = (SKAction.moveBy(x: 0, y: moveValue, duration: 0.5))
        let hoverUp = SKAction.moveBy(x: 0, y: 5, duration: 0.5)
        let hoverDown = SKAction.moveBy(x: 0, y: -5, duration: 0.5)
        
        var hover = SKAction.sequence([hoverUp, hoverDown])
        hover = SKAction.repeatForever(hover)
        
        
        run(moveUp)
        run(hover, withKey:"Float")
        
        //Create Jumping animation
        if isSSG == false {
            texture = floatTexture
        } else {
            
        }
        physicsBody?.affectedByGravity = false
        
    }
    
    func stopFloating() {
        physicsBody?.affectedByGravity = false
    }
    
    func flash(){
        
        let fadeOut = SKAction.fadeOut(withDuration: 0.05)
        let fadeIn = SKAction.fadeIn(withDuration: 0.05)
        
        let flashAction = SKAction.sequence([fadeOut, fadeIn])
        let flash = SKAction.repeat(flashAction, count: 15)
        
        run(flash, completion:{self.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.playerCategory})
    }
    
    func takeDamge() {
        texture = damageTexture
        let hitAction = SKAction.animate(with: getSprites(nameOfSprite: "", folder: "GokuHit", action: "gokuHit", theFrames: [1,2,2,1,2,2,1,2,2]), timePerFrame: 0.1, resize: true, restore: true)
        
        flash()
        run(hitAction, withKey: "Damage")
        
        let horizontalDirection: CGFloat = mmActions.contains(.faceRight) ? -1 : 1
        nesVelocity.dx = horizontalDirection * NESPhysics.damageHorizontalVelocity
        nesVelocity.dy = NESPhysics.damageVerticalVelocity
        isFalling = true
        jumpPressed = false
        run(SKAction.playSoundFileNamed("MM_Hurt.wav", waitForCompletion: false))
        
        
    }
    
    func chargeUp() {
        
        let charge = SKAction.animate(with: getSprites(nameOfSprite: "", folder: "Goku", action: "gokuCharge", theFrames: [1,2,3,4,5,6]), timePerFrame: 0.1)
        var charged = SKAction.animate(with: getSprites(nameOfSprite: "", folder: "Goku", action: "gokuCharged", theFrames: [1,2,3,4,5,6,7,8]), timePerFrame: 0.1)
        charged = SKAction.repeatForever(charged)
        
        let chargedUP = SKAction.run {
            self.isCharged = true
        }
        
        let fadeOut = SKAction.fadeAlpha(to: 0.8, duration: 0.1)
        let fadeIn = SKAction.fadeAlpha(to: 1, duration: 0.1)
        let fadeAction = SKAction.sequence([fadeOut, fadeIn])
        let group = SKAction.group([fadeAction])
        let fade = SKAction.repeatForever(group)
        
        let fadeCharged = SKAction.group([fade, charged])
        
        lightingBitMask = GameScene.PhysicsCategory.playerCategory
        shadowedBitMask = GameScene.PhysicsCategory.playerCategory
        
        let UILight = SKLightNode()
        UILight.name = "chargeLight"
        UILight.categoryBitMask = GameScene.PhysicsCategory.playerCategory
        UILight.lightColor = NSColor.white
        UILight.ambientColor = NSColor.white
        UILight.shadowColor = NSColor.white
        UILight.falloff = 0
        UILight.zPosition = -1
        
        let light1 = SKAction.run {UILight.lightColor = NSColor.white.withAlphaComponent(0.7)}
        let light2 = SKAction.run {UILight.lightColor = NSColor.white.withAlphaComponent(0.8)}
        let light3 = SKAction.run {UILight.lightColor = NSColor.white.withAlphaComponent(1)}
        let wait = SKAction.wait(forDuration: 0.1)
        
        let flashAction = SKAction.sequence([light1, wait, wait, light2, wait, wait, light3, wait, light2, wait, wait])
        let flash = SKAction.repeatForever(flashAction)
        
        
        let chargeShot = SKEmitterNode(fileNamed: "ChargeUp.sks")
        chargeShot?.name = "ChargeBeam"
//        chargeShot?.targetNode = self.scene
        
        let moveRight = SKAction.move(by: CGVector(dx: 2, dy: 0) , duration: 0.1)
        let moveDown = SKAction.move(by: CGVector(dx: 0, dy: -2) , duration: 0.1)
        let moveLeft = SKAction.move(by: CGVector(dx: -2, dy: 0) , duration: 0.1)
        let moveUp = SKAction.move(by: CGVector(dx: 0, dy: 2) , duration: 0.1)
        var moveAround = SKAction.sequence([moveRight, moveDown, moveLeft, moveUp])
        moveAround = SKAction.repeatForever(moveAround)
        
        chargeShot?.position.x = (chargeShot?.position.x)! - 7
        chargeShot?.position.y = (chargeShot?.position.y)! - 1
        chargeShot?.run(moveAround)
        let chargeEffect = SKAction.run {
            self.scene?.addChild(chargeShot!)
        }
        
        UILight.run(flash)
        let lightEffect = SKAction.run {
            self.addChild(UILight)
        }
        run(SKAction.sequence([charge, chargeEffect, lightEffect, chargedUP, fadeCharged]), withKey: "Charging")
    }
    
    func fireChargeBeam() {
        print("Fire Charge Beam")
        removeAction(forKey: "Charging")
        let light = childNode(withName: "chargeLight") as! SKLightNode
        
        texture = fireChargedTexture
        isShootingChargeShot = true
        //Charge Buster Attributes
        var largeBusterSpeed: TimeInterval
        largeBusterSpeed = 1
        
        let beam = scene?.childNode(withName: "ChargeBeam") as! SKEmitterNode
        beam.targetNode = self
        if (mmActions.contains(.faceRight)) {
            beam.position.x = position.x + 30
            beam.position.y = position.y - 10
        } else {
            beam.position.x = position.x - 30
            beam.position.y = position.y - 10
        }
        beam.targetNode = self.scene
        beam.particleBirthRate = 10000
        beam.particleSpeed = 20
        beam.particleLifetime = 3.5
        beam.particleScale = 0.5
        
        beam.physicsBody = SKPhysicsBody(circleOfRadius: 15)
        beam.physicsBody?.categoryBitMask = PhysicsCategory.weaponCategory
        beam.physicsBody?.collisionBitMask = 0//Met.PhysicsCategory.metCategory
//        beam.physicsBody?.contactTestBitMask = Met.PhysicsCategory.metCategory
        beam.physicsBody?.linearDamping = 0
        beam.physicsBody?.affectedByGravity = false
        beam.setScale(1)
        beam.zPosition = 1
        
        if (mmActions.contains(.faceRight)) {
            beam.xScale = abs(beam.xScale) * 1
            beam.run(SKAction.moveBy(x: 667, y: 0, duration: TimeInterval(largeBusterSpeed)), completion: {self.scene?.removeChildren(in: [beam]); self.removeChildren(in: [light])})
        } else if mmActions.contains(.faceLeft) {
            beam.xScale = abs(beam.xScale) * -1
            beam.run(SKAction.moveBy(x: -667, y: 0, duration: TimeInterval(largeBusterSpeed)), completion: {self.scene?.removeChildren(in: [beam]); self.removeChildren(in: [light])})
        }
        isCharged = false
    }
    
    func removeChargeBeam() {
        guard let beam = scene?.childNode(withName: "ChargeBeam") as? SKEmitterNode else { return }
        guard let light = childNode(withName: "chargeLight") as? SKLightNode else { return }
        let removeWeapon = SKAction.run {
            self.scene?.removeChildren(in: [beam])
            self.removeChildren(in: [light])
        }
        let weaponAction = SKAction.sequence([SKAction.wait(forDuration: 0.5), removeWeapon])
        self.scene?.run(weaponAction)
    }
    
    func moveOffWall() {
        print("MOVE OFF!")
        var moveValue: CGFloat = 0
        if mmActions.contains(.faceRight) {
            moveValue = -5
            
        } else if mmActions.contains(.faceLeft) {
            moveValue = 5

        }
        run(SKAction.moveBy(x: moveValue, y:0, duration: 0.01))
        physicsBody?.applyImpulse(CGVector(dx: moveValue, dy: 0))
    }
    
    func handleGokuBarrier(name: String) {
        switch name {
            
        case "ground":
            
            landedOnGround()
            switch stateMachine.currentState {
            case is JumpingAndShooting:
                stateMachine.enter(StandingAndShooting.self)
                
            case is Jumping:
                stateMachine.enter(Standing.self)
                
            case is DashingAndJumping:
                stateMachine.enter(Dashing.self)
                
            case is DashingAndJumpingAndShooting:
                stateMachine.enter(DashingAndShooting.self)
                
            case is TakingDamage:
                print("taking damage...please wait")
            default:
                ()
            }
        case "roof":
            bumpCeiling()

        default:
            ()
        }
    }
    
    func getSprites(nameOfSprite: String, folder: String, action: String, theFrames: [Int]) -> [SKTexture] {
        
        let aTextureAtlas = SKTextureAtlas(named: folder)
        var aTextureArray = [SKTexture]()
        
        for i in 0...theFrames.count-1 {
            let name = "\(nameOfSprite)\(action)\(theFrames[i]).png"
            //                        print(name)
            aTextureArray.append(aTextureAtlas.textureNamed(name))
        }
        
        return aTextureArray
    }
    
    func getSprite(folder: String, name: String, frameNum: Int) -> SKTexture {
        
        let aTextureAtlas = SKTextureAtlas(named: folder)
        var aTexture = SKTexture()
        aTexture = aTextureAtlas.textureNamed("\(name)\(frameNum)")
        
        return aTexture
    }
    
    func getMeterTextures() {
        let aTextureAtlas = SKTextureAtlas(named: "Meter")
        
        for i in 0...28 {
            let name = "meter\(i).png"
            meterTextures.append(aTextureAtlas.textureNamed(name))
        }
    }
    
    func getTransformationStatus(status: Transformation) -> String {
        switch status {
        case .base:
            return "base"
        case .SSG:
            return "SSG"
        case .UI:
            return "UI"
        }
    }
    
    func createParryHitBox() {
        parryHitBox = SKShapeNode(rect: CGRect(x: 0, y: 0, width: 50, height: 50))
        parryHitBox.strokeColor = .clear
        parryHitBox.position = CGPoint(x: 0, y: 0)
        
//        let path = CGMutablePath()
//        path.move(to: CGPoint(x: -100, y: 60))
//        path.addLine(to: CGPoint(x: 10, y: 60))
//        path.addLine(to: CGPoint(x: 10, y: -60))
//        path.addLine(to: CGPoint(x: -100, y: -60))
//        path.closeSubpath()
        
        var splinePoints = [CGPoint(x: -10, y: 40),
                            CGPoint(x: 10, y: 0),
                            CGPoint(x: -10, y: -40)]
        let hitBox = SKShapeNode(splinePoints: &splinePoints,
                                 count: splinePoints.count)
        
        let parryPhysicsBody = SKPhysicsBody(edgeChainFrom: hitBox.path!)
        parryPhysicsBody.affectedByGravity = false
        parryPhysicsBody.isDynamic = false
        parryPhysicsBody.categoryBitMask = 0
        parryPhysicsBody.contactTestBitMask = GameScene.PhysicsCategory.enemyCategory | ShotMan.PhysicsCategory.weaponCategory | Met.PhysicsCategory.weaponCategory
        parryPhysicsBody.collisionBitMask = Met.PhysicsCategory.weaponCategory
        parryHitBox.physicsBody = parryPhysicsBody
        addChild(parryHitBox)
    }
    
    func updateNESPhysics(horizontalIntent: CGFloat, jumpHeld: Bool) {
        guard let body = physicsBody, body.isDynamic else { return }
        if mmActions.contains(.floating) || mmActions.contains(.transforming) {
            nesVelocity = .zero
            commitNESVelocity()
            return
        }
        if mmActions.contains(.takingDamage) {
            applyVerticalPhysics(jumpHeld: jumpHeld)
            commitNESVelocity()
            return
        }
        self.horizontalIntent = horizontalIntent
        updateHorizontalVelocity()
        applyVerticalPhysics(jumpHeld: jumpHeld)
        commitNESVelocity()
    }
    
    func landedOnGround() {
        isFalling = false
        nesVelocity.dy = 0
        jumpCounter = 0
        groundAccelFrames = NESPhysics.walkAccelFrames
        groundDecelFrames = 0
        if horizontalIntent != 0 {
            lastGroundDirection = horizontalIntent
        }
    }
    
    func bumpCeiling() {
        nesVelocity.dy = NESPhysics.ceilingBumpVelocity
        isFalling = true
        stopJump()
    }
    
    private func startNESJump() {
        jumpPressed = true
        nesVelocity.dy = NESPhysics.jumpInitialVelocity
        isFalling = true
        jumpTimer = 0
    }
    
    private func updateHorizontalVelocity() {
        if isFalling {
            applyAirControl()
            return
        }
        if horizontalIntent == 0 {
            applyGroundDeceleration()
        } else {
            applyGroundAcceleration(direction: horizontalIntent)
        }
    }
    
    private func applyGroundAcceleration(direction: CGFloat) {
        if direction != lastGroundDirection {
            groundAccelFrames = 0
        }
        lastGroundDirection = direction
        if abs(nesVelocity.dx) < NESPhysics.walkSpeed {
            if groundAccelFrames < NESPhysics.walkAccelFrames {
                nesVelocity.dx = direction * NESPhysics.walkAccelPhaseSpeed
                groundAccelFrames += 1
            } else {
                nesVelocity.dx = direction * NESPhysics.walkSpeed
            }
        } else {
            nesVelocity.dx = direction * NESPhysics.walkSpeed
        }
        groundDecelFrames = 0
    }
    
    private func applyGroundDeceleration() {
        if abs(nesVelocity.dx) <= 0.01 || groundDecelFrames >= NESPhysics.walkDecelFrames {
            nesVelocity.dx = 0
            groundDecelFrames = NESPhysics.walkDecelFrames
            return
        }
        let sign: CGFloat = nesVelocity.dx >= 0 ? 1 : -1
        nesVelocity.dx = sign * NESPhysics.walkDecelPhaseSpeed
        groundDecelFrames += 1
        groundAccelFrames = 0
    }
    
    private func applyAirControl() {
        if horizontalIntent == 0 {
            nesVelocity.dx = 0
        } else {
            nesVelocity.dx = horizontalIntent * NESPhysics.airSpeed
        }
    }
    
    private func applyVerticalPhysics(jumpHeld: Bool) {
        if !isFalling {
            nesVelocity.dy = max(0, nesVelocity.dy)
            return
        }
        nesVelocity.dy += NESPhysics.gravityPerFrame
        if nesVelocity.dy < NESPhysics.terminalFallVelocity {
            nesVelocity.dy = NESPhysics.terminalFallVelocity
        }
        if !jumpHeld && nesVelocity.dy > NESPhysics.jumpCutThreshold {
            nesVelocity.dy = NESPhysics.jumpShortVelocity
        }
    }
    
    private func commitNESVelocity() {
        guard let body = physicsBody, body.isDynamic else { return }
        let dx = nesVelocity.dx * NESPhysics.framesPerSecond
        let dy = nesVelocity.dy * NESPhysics.framesPerSecond
        body.velocity = CGVector(dx: dx, dy: dy)
    }
    
}
