import SwiftUI
import SceneKit
import UIKit

/// 60fps SceneKit + Metal 3D stadium, procedural mowed turf with yard numbers/hash marks,
/// articulated player meshes with stride animation, pre-snap route ribbons, and screen projection.
public struct FootballSceneView: UIViewRepresentable {
    @ObservedObject var sim: FootballSimEngine
    let wideCamera: Bool

    public init(sim: FootballSimEngine, wideCamera: Bool) {
        self.sim = sim
        self.wideCamera = wideCamera
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(sim: sim, wideCamera: wideCamera)
    }

    public func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = UIColor(red: 0.04, green: 0.05, blue: 0.08, alpha: 1.0)
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.isUserInteractionEnabled = false
        view.preferredFramesPerSecond = 60
        view.isPlaying = true

        let scene = buildStadiumScene(
            userTeam: sim.userTeam,
            cpuTeam: sim.cpuTeam,
            coordinator: context.coordinator
        )
        view.scene = scene
        view.delegate = context.coordinator
        context.coordinator.scnView = view
        return view
    }

    public func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.wideCamera = wideCamera
    }

    private func buildStadiumScene(userTeam: NFLTeam, cpuTeam: NFLTeam, coordinator: Coordinator) -> SCNScene {
        let scene = SCNScene()

        // Stadium Lighting
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 720
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 1200
        sun.light?.castsShadow = true
        sun.light?.shadowColor = UIColor(white: 0, alpha: 0.45)
        sun.eulerAngles = SCNVector3(-Float.pi / 3.1, Float.pi / 5.5, 0)
        scene.rootNode.addChildNode(sun)

        // Procedural High-Res Turf Field (56 x 124 yds)
        let turfImage = makeTurfTexture(userTeam: userTeam, cpuTeam: cpuTeam)
        let fieldGeo = SCNPlane(width: 56, height: 124)
        let fieldMat = SCNMaterial()
        fieldMat.diffuse.contents = turfImage
        fieldGeo.materials = [fieldMat]
        let fieldNode = SCNNode(geometry: fieldGeo)
        fieldNode.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        fieldNode.position = SCNVector3(0, 0, -50)
        scene.rootNode.addChildNode(fieldNode)

        // Sideline Padded Walls + Tiered Crowd Stands
        let wallMat = SCNMaterial()
        wallMat.diffuse.contents = UIColor(red: 0.65, green: 0.14, blue: 0.14, alpha: 1.0)
        for sideX: Float in [-31, 31] {
            let wall = SCNNode(geometry: SCNBox(width: 1.0, height: 1.8, length: 128, chamferRadius: 0))
            wall.geometry?.materials = [wallMat]
            wall.position = SCNVector3(sideX, 0.9, -50)
            scene.rootNode.addChildNode(wall)

            let standGeo = SCNBox(width: 14, height: 14, length: 128, chamferRadius: 0)
            let standMat = SCNMaterial()
            standMat.diffuse.contents = makeCrowdTexture()
            standGeo.materials = [standMat]
            let stand = SCNNode(geometry: standGeo)
            stand.position = SCNVector3(sideX + (sideX < 0 ? -9 : 9), 6.5, -50)
            stand.eulerAngles = SCNVector3(0, 0, sideX < 0 ? -0.35 : 0.35)
            scene.rootNode.addChildNode(stand)
        }

        // Far Endzone Stands
        let endStandGeo = SCNBox(width: 72, height: 16, length: 14, chamferRadius: 0)
        let endStandMat = SCNMaterial()
        endStandMat.diffuse.contents = makeCrowdTexture()
        endStandGeo.materials = [endStandMat]
        let endStand = SCNNode(geometry: endStandGeo)
        endStand.position = SCNVector3(0, 7.5, -122)
        endStand.eulerAngles = SCNVector3(0.32, 0, 0)
        scene.rootNode.addChildNode(endStand)

        // Yellow Goalposts
        let postMat = SCNMaterial()
        postMat.diffuse.contents = UIColor.systemYellow
        let uprightGeo = SCNCylinder(radius: 0.15, height: 7.5)
        uprightGeo.materials = [postMat]
        let crossbarGeo = SCNCylinder(radius: 0.15, height: 6.2)
        crossbarGeo.materials = [postMat]
        let stemGeo = SCNCylinder(radius: 0.18, height: 3.4)
        stemGeo.materials = [postMat]

        let stem = SCNNode(geometry: stemGeo)
        stem.position = SCNVector3(0, 1.7, -110)
        scene.rootNode.addChildNode(stem)

        let crossbar = SCNNode(geometry: crossbarGeo)
        crossbar.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        crossbar.position = SCNVector3(0, 3.3, -110)
        scene.rootNode.addChildNode(crossbar)
        for xOff: Float in [-3.1, 3.1] {
            let up = SCNNode(geometry: uprightGeo)
            up.position = SCNVector3(xOff, 7.0, -110)
            scene.rootNode.addChildNode(up)
        }

        // Royal Blue Line of Scrimmage & Orange First-Down Line
        let losNode = SCNNode(geometry: SCNBox(width: 53.3, height: 0.04, length: 0.42, chamferRadius: 0))
        losNode.geometry?.firstMaterial?.diffuse.contents = UIColor.systemBlue
        losNode.position = SCNVector3(0, 0.04, -Float(sim.ballYardline))
        scene.rootNode.addChildNode(losNode)
        coordinator.losNode = losNode

        let fdNode = SCNNode(geometry: SCNBox(width: 53.3, height: 0.04, length: 0.42, chamferRadius: 0))
        fdNode.geometry?.firstMaterial?.diffuse.contents = UIColor.systemOrange
        fdNode.position = SCNVector3(0, 0.04, -Float(min(100, sim.ballYardline + sim.yardsToGo)))
        scene.rootNode.addChildNode(fdNode)
        coordinator.firstDownNode = fdNode

        // Cyan Pass Landing Target Ring on Turf
        let targetGeo = SCNTorus(ringRadius: 1.35, pipeRadius: 0.10)
        targetGeo.firstMaterial?.diffuse.contents = UIColor.cyan
        let targetNode = SCNNode(geometry: targetGeo)
        targetNode.position = SCNVector3(0, 0.08, -Float(sim.ballYardline))
        targetNode.isHidden = true
        scene.rootNode.addChildNode(targetNode)
        coordinator.landingTargetNode = targetNode

        // Pre-snap Route Ribbons Parent
        let routeGroup = SCNNode()
        scene.rootNode.addChildNode(routeGroup)
        coordinator.routeGroupNode = routeGroup

        // 22 Articulated Players
        let uPrimary = UIColor(hex: userTeam.primaryHex)
        let uSecondary = UIColor(hex: userTeam.secondaryHex)
        let cPrimary = UIColor(hex: cpuTeam.primaryHex)
        let cSecondary = UIColor(hex: cpuTeam.secondaryHex)

        for p in sim.players {
            let node = makeArticulatedPlayer(
                isOffense: p.isOffense,
                primary: p.isOffense ? uPrimary : cPrimary,
                secondary: p.isOffense ? uSecondary : cSecondary,
                jerseyNumber: p.jerseyNumber
            )
            node.position = SCNVector3(Float(p.x), 0, -Float(p.y))
            scene.rootNode.addChildNode(node)
            coordinator.playerNodes[p.id] = node
        }

        // 3D Football + Streak
        let ballGeo = SCNSphere(radius: 0.28)
        ballGeo.firstMaterial?.diffuse.contents = UIColor(red: 0.56, green: 0.27, blue: 0.11, alpha: 1.0)
        let ballNode = SCNNode(geometry: ballGeo)
        ballNode.scale = SCNVector3(1.0, 0.82, 1.55)
        scene.rootNode.addChildNode(ballNode)
        coordinator.ballNode = ballNode

        // Broadcast Camera
        let camNode = SCNNode()
        camNode.camera = SCNCamera()
        camNode.camera?.fieldOfView = 52
        camNode.camera?.zFar = 260
        camNode.position = SCNVector3(0, 14.5, -Float(sim.ballYardline) + 17.5)
        camNode.eulerAngles = SCNVector3(-0.54, 0, 0)
        scene.rootNode.addChildNode(camNode)
        coordinator.cameraNode = camNode

        return scene
    }

    private func makeArticulatedPlayer(isOffense: Bool, primary: UIColor, secondary: UIColor, jerseyNumber: Int) -> SCNNode {
        let root = SCNNode()

        // Ground shadow
        let shadow = SCNNode(geometry: SCNCylinder(radius: 0.55, height: 0.02))
        shadow.geometry?.firstMaterial?.diffuse.contents = UIColor(white: 0, alpha: 0.42)
        shadow.position = SCNVector3(0, 0.01, 0)
        root.addChildNode(shadow)

        // Selection ring (Green for user ball carrier, Blue for CPU)
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.72, pipeRadius: 0.06))
        ring.geometry?.firstMaterial?.diffuse.contents = isOffense ? UIColor.systemGreen : UIColor.systemCyan
        ring.name = "carrierRing"
        ring.position = SCNVector3(0, 0.04, 0)
        ring.isHidden = true
        root.addChildNode(ring)

        // Left & Right Legs (animated stride)
        let pantsMat = SCNMaterial()
        pantsMat.diffuse.contents = isOffense ? UIColor(white: 0.92, alpha: 1.0) : UIColor(white: 0.86, alpha: 1.0)
        let legGeo = SCNCapsule(capRadius: 0.13, height: 0.82)
        legGeo.materials = [pantsMat]

        let leftLeg = SCNNode(geometry: legGeo)
        leftLeg.name = "leftLeg"
        leftLeg.position = SCNVector3(-0.20, 0.42, 0)
        root.addChildNode(leftLeg)

        let rightLeg = SCNNode(geometry: legGeo)
        rightLeg.name = "rightLeg"
        rightLeg.position = SCNVector3(0.20, 0.42, 0)
        root.addChildNode(rightLeg)

        // Torso / Shoulder Pads with Jersey # texture
        let torsoGeo = SCNBox(width: 0.82, height: 0.78, length: 0.44, chamferRadius: 0.14)
        let jerseyMat = SCNMaterial()
        jerseyMat.diffuse.contents = makeJerseyNumberTexture(number: jerseyNumber, bg: primary, accent: secondary)
        torsoGeo.materials = [jerseyMat]
        let torso = SCNNode(geometry: torsoGeo)
        torso.position = SCNVector3(0, 1.15, 0)
        root.addChildNode(torso)

        // Arms
        let armGeo = SCNCapsule(capRadius: 0.10, height: 0.65)
        armGeo.firstMaterial?.diffuse.contents = primary
        let leftArm = SCNNode(geometry: armGeo)
        leftArm.name = "leftArm"
        leftArm.position = SCNVector3(-0.50, 1.12, 0)
        root.addChildNode(leftArm)

        let rightArm = SCNNode(geometry: armGeo)
        rightArm.name = "rightArm"
        rightArm.position = SCNVector3(0.50, 1.12, 0)
        root.addChildNode(rightArm)

        // Helmet + Facemask
        let helmet = SCNNode(geometry: SCNSphere(radius: 0.25))
        helmet.geometry?.firstMaterial?.diffuse.contents = primary
        helmet.position = SCNVector3(0, 1.72, 0)
        root.addChildNode(helmet)

        let mask = SCNNode(geometry: SCNBox(width: 0.24, height: 0.14, length: 0.12, chamferRadius: 0.02))
        mask.geometry?.firstMaterial?.diffuse.contents = secondary
        mask.position = SCNVector3(0, 1.66, isOffense ? -0.22 : 0.22)
        root.addChildNode(mask)

        return root
    }

    // MARK: - Procedural Turf, Crowd & Jersey Textures
    private func makeTurfTexture(userTeam: NFLTeam, cpuTeam: NFLTeam) -> UIImage {
        let size = CGSize(width: 512, height: 1024)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let cg = ctx.cgContext
            // 24 five-yard mowed stripes across 120 yards (10..110 + endzones)
            let stripeH = size.height / 24.0
            for i in 0..<24 {
                let dark = i % 2 == 0
                cg.setFillColor((dark ? UIColor(red: 0.10, green: 0.35, blue: 0.16, alpha: 1) : UIColor(red: 0.13, green: 0.42, blue: 0.19, alpha: 1)).cgColor)
                cg.fill(CGRect(x: 0, y: CGFloat(i) * stripeH, width: size.width, height: stripeH))
            }

            // Painted End Zones
            cg.setFillColor(UIColor(hex: cpuTeam.primaryHex).withAlphaComponent(0.88).cgColor)
            cg.fill(CGRect(x: 16, y: 0, width: size.width - 32, height: stripeH * 2))
            cg.setFillColor(UIColor(hex: userTeam.primaryHex).withAlphaComponent(0.88).cgColor)
            cg.fill(CGRect(x: 16, y: size.height - stripeH * 2, width: size.width - 32, height: stripeH * 2))

            // White Sidelines & 5-Yard Lines
            cg.setStrokeColor(UIColor.white.withAlphaComponent(0.88).cgColor)
            cg.setLineWidth(4)
            cg.stroke(CGRect(x: 16, y: 0, width: size.width - 32, height: size.height))

            cg.setLineWidth(2)
            for i in 2...22 {
                let y = CGFloat(i) * stripeH
                cg.move(to: CGPoint(x: 16, y: y))
                cg.addLine(to: CGPoint(x: size.width - 16, y: y))
                cg.strokePath()
            }

            // Middle Hash Marks
            for yd in 10..<110 {
                let y = (CGFloat(yd) / 120.0) * size.height
                for hx in [size.width * 0.40, size.width * 0.60] {
                    cg.move(to: CGPoint(x: hx - 5, y: y))
                    cg.addLine(to: CGPoint(x: hx + 5, y: y))
                    cg.strokePath()
                }
            }

            // Yard Numbers every 10 yards
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 22, weight: .heavy),
                .foregroundColor: UIColor.white.withAlphaComponent(0.85)
            ]
            for idx in stride(from: 10, through: 90, by: 10) {
                let num = idx <= 50 ? idx : 100 - idx
                let y = size.height - (CGFloat(idx + 10) / 120.0) * size.height - 13
                let str = "\(num)" as NSString
                str.draw(at: CGPoint(x: 42, y: y), withAttributes: attrs)
                str.draw(at: CGPoint(x: size.width - 72, y: y), withAttributes: attrs)
            }
        }
    }

    private func makeCrowdTexture() -> UIImage {
        let size = CGSize(width: 256, height: 128)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(UIColor(white: 0.12, alpha: 1).cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            let colors: [UIColor] = [.white, .systemYellow, .systemRed, .systemBlue, .lightGray]
            for row in stride(from: 4, to: 124, by: 6) {
                for col in stride(from: 4, to: 252, by: 6) {
                    cg.setFillColor(colors[(row * 7 + col * 3) % colors.count].withAlphaComponent(0.75).cgColor)
                    cg.fill(CGRect(x: col, y: row, width: 3, height: 4))
                }
            }
        }
    }

    private func makeJerseyNumberTexture(number: Int, bg: UIColor, accent: UIColor) -> UIImage {
        let size = CGSize(width: 128, height: 128)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            cg.setFillColor(bg.cgColor)
            cg.fill(CGRect(origin: .zero, size: size))
            cg.setFillColor(accent.cgColor)
            cg.fill(CGRect(x: 0, y: 0, width: size.width, height: 14))
            let str = "\(number)" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 64, weight: .heavy),
                .foregroundColor: UIColor.white
            ]
            let sz = str.size(withAttributes: attrs)
            str.draw(at: CGPoint(x: (size.width - sz.width) / 2, y: (size.height - sz.height) / 2 + 6), withAttributes: attrs)
        }
    }

    // MARK: - 60Hz SceneRendererDelegate
    public final class Coordinator: NSObject, SCNSceneRendererDelegate {
        let sim: FootballSimEngine
        var wideCamera: Bool
        weak var scnView: SCNView?

        var playerNodes: [String: SCNNode] = [:]
        var ballNode: SCNNode?
        var cameraNode: SCNNode?
        var losNode: SCNNode?
        var firstDownNode: SCNNode?
        var landingTargetNode: SCNNode?
        var routeGroupNode: SCNNode?

        private var lastTime: TimeInterval = 0
        private var lastPreSnapKey: String = ""

        init(sim: FootballSimEngine, wideCamera: Bool) {
            self.sim = sim
            self.wideCamera = wideCamera
        }

        public func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
            let dt = lastTime == 0 ? (1.0 / 60.0) : (time - lastTime)
            lastTime = time

            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                self.sim.stepFrame(dt: dt)
                self.syncNodes(time: time, renderer: renderer)
            }
        }

        @MainActor
        private func syncNodes(time: TimeInterval, renderer: SCNSceneRenderer) {
            // Update pre-snap route ribbons on turf
            let routeKey = "\(sim.phase == .preSnap)-\(sim.selectedPlay?.id ?? "")-\(sim.isPlayFlipped)-\(sim.ballYardline)"
            if routeKey != lastPreSnapKey {
                lastPreSnapKey = routeKey
                rebuildTurfRouteRibbons()
            }

            var screenMap: [String: CGPoint] = [:]

            for p in sim.players {
                guard let node = playerNodes[p.id] else { continue }
                node.position = SCNVector3(Float(p.x), 0, -Float(p.y))
                node.childNode(withName: "carrierRing", recursively: false)?.isHidden = !p.hasBall

                // Animated running stride
                let speedMag = hypot(p.vx, p.vy)
                let strideAngle = speedMag > 0.4 ? Float(sin(time * 14.0 + Double(p.jerseyNumber)) * 0.55) : 0
                node.childNode(withName: "leftLeg", recursively: false)?.eulerAngles.x = strideAngle
                node.childNode(withName: "rightLeg", recursively: false)?.eulerAngles.x = -strideAngle
                node.childNode(withName: "leftArm", recursively: false)?.eulerAngles.x = -strideAngle * 0.7
                node.childNode(withName: "rightArm", recursively: false)?.eulerAngles.x = strideAngle * 0.7

                if p.isOffense && ["WR1", "WR2", "TE", "HB", "FB"].contains(p.role) {
                    let pt = renderer.projectPoint(SCNVector3(Float(p.x), 2.55, -Float(p.y)))
                    if pt.z < 1.0 {
                        screenMap[p.role] = CGPoint(x: CGFloat(pt.x), y: CGFloat(pt.y))
                    }
                }
            }

            if sim.phase == .liveQB || sim.phase == .preSnap {
                sim.projectedReceivers = screenMap
            }

            ballNode?.position = SCNVector3(Float(sim.ball.x), Float(sim.ball.z), -Float(sim.ball.y))
            if sim.phase == .ballInAir {
                ballNode?.eulerAngles.z += 0.35
                landingTargetNode?.isHidden = false
                landingTargetNode?.position = SCNVector3(Float(sim.ball.targetX), 0.08, -Float(sim.ball.targetY))
            } else {
                landingTargetNode?.isHidden = true
            }

            losNode?.position = SCNVector3(0, 0.04, -Float(sim.ballYardline))
            firstDownNode?.position = SCNVector3(0, 0.04, -Float(min(100, sim.ballYardline + sim.yardsToGo)))

            // Smooth camera tracking
            if let cam = cameraNode {
                let targetX = Float(sim.ball.x) * 0.42
                let targetY: Float = wideCamera ? 16.0 : 12.0
                let targetZ = -Float(sim.ball.y) + (wideCamera ? 18.5 : 14.0)
                cam.position.x += (targetX - cam.position.x) * 0.14
                cam.position.y += (targetY - cam.position.y) * 0.14
                cam.position.z += (targetZ - cam.position.z) * 0.14
                cam.eulerAngles = SCNVector3(-0.54, 0, 0)
            }
        }

        @MainActor
        private func rebuildTurfRouteRibbons() {
            routeGroupNode?.childNodes.forEach { $0.removeFromParentNode() }
            guard sim.phase == .preSnap, let play = sim.selectedPlay, let group = routeGroupNode else { return }

            let flip = sim.isPlayFlipped ? -1.0 : 1.0
            for (role, wps) in play.routes {
                guard let player = sim.players.first(where: { $0.role == role }), !wps.isEmpty else { continue }
                let isPrimary = (role == play.primaryTargetLabel)
                let color = isPrimary ? UIColor.systemOrange : UIColor.systemYellow

                var prev = SCNVector3(Float(player.x), 0.09, -Float(player.y))
                for wp in wps {
                    let next = SCNVector3(
                        Float(player.x + wp.dx * flip),
                        0.09,
                        -Float(Double(sim.ballYardline) + wp.dy)
                    )
                    let seg = makeRibbonSegment(from: prev, to: next, color: color)
                    group.addChildNode(seg)
                    prev = next
                }
            }
        }

        private func makeRibbonSegment(from a: SCNVector3, to b: SCNVector3, color: UIColor) -> SCNNode {
            let dx = b.x - a.x
            let dz = b.z - a.z
            let len = max(0.2, hypot(dx, dz))
            let box = SCNBox(width: 0.28, height: 0.03, length: CGFloat(len), chamferRadius: 0)
            box.firstMaterial?.diffuse.contents = color.withAlphaComponent(0.82)
            let node = SCNNode(geometry: box)
            node.position = SCNVector3((a.x + b.x) / 2, 0.09, (a.z + b.z) / 2)
            node.eulerAngles.y = atan2(dx, dz)
            return node
        }
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: 1.0
        )
    }
}
