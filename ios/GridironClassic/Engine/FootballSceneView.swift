import SwiftUI
import SceneKit
import UIKit

/// Native SceneKit + Metal 3D football stadium, turf, 22 players, ball flight, and broadcast camera.
public struct FootballSceneView: UIViewRepresentable {
    @ObservedObject var sim: FootballSimEngine
    let wideCamera: Bool

    public init(sim: FootballSimEngine, wideCamera: Bool) {
        self.sim = sim
        self.wideCamera = wideCamera
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    public func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = UIColor(red: 0.04, green: 0.05, blue: 0.07, alpha: 1.0)
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.isUserInteractionEnabled = false

        let scene = buildStadiumScene(
            userColor: UIColor(hex: sim.userTeam.primaryHex),
            cpuColor: UIColor(hex: sim.cpuTeam.primaryHex),
            coordinator: context.coordinator
        )
        view.scene = scene
        return view
    }

    public func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.sync(sim: sim, wideCamera: wideCamera)
    }

    private func buildStadiumScene(userColor: UIColor, cpuColor: UIColor, coordinator: Coordinator) -> SCNScene {
        let scene = SCNScene()

        // Stadium Floodlights
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 650
        scene.rootNode.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 1100
        sun.light?.castsShadow = true
        sun.eulerAngles = SCNVector3(-Float.pi / 3, Float.pi / 5, 0)
        scene.rootNode.addChildNode(sun)

        // Turf Field (53.3 x 120 yards)
        let fieldGeo = SCNBox(width: 56, height: 0.2, length: 122, chamferRadius: 0)
        let fieldMat = SCNMaterial()
        fieldMat.diffuse.contents = UIColor(red: 0.09, green: 0.34, blue: 0.16, alpha: 1.0)
        fieldGeo.materials = [fieldMat]
        let fieldNode = SCNNode(geometry: fieldGeo)
        fieldNode.position = SCNVector3(0, -0.1, -50) // y_sim 0 -> z 0, y_sim 100 -> z -100
        scene.rootNode.addChildNode(fieldNode)

        // White Yard Lines every 10 yards + End Zones
        let stripeMat = SCNMaterial()
        stripeMat.diffuse.contents = UIColor(white: 0.94, alpha: 0.85)
        for yd in stride(from: 0, through: 100, by: 10) {
            let lineGeo = SCNBox(width: 53.3, height: 0.02, length: 0.22, chamferRadius: 0)
            lineGeo.materials = [stripeMat]
            let lineNode = SCNNode(geometry: lineGeo)
            lineNode.position = SCNVector3(0, 0.02, -Float(yd))
            scene.rootNode.addChildNode(lineNode)
        }

        // End Zone Slabs
        let ezGeo = SCNBox(width: 53.3, height: 0.02, length: 10, chamferRadius: 0)
        let ezMat = SCNMaterial()
        ezMat.diffuse.contents = cpuColor.withAlphaComponent(0.7)
        ezGeo.materials = [ezMat]
        let ezNode = SCNNode(geometry: ezGeo)
        ezNode.position = SCNVector3(0, 0.015, -105)
        scene.rootNode.addChildNode(ezNode)

        // Goalpost (Opponent Endzone)
        let postMat = SCNMaterial()
        postMat.diffuse.contents = UIColor.systemYellow
        let uprightGeo = SCNCylinder(radius: 0.14, height: 7)
        uprightGeo.materials = [postMat]
        let crossbarGeo = SCNCylinder(radius: 0.14, height: 6.2)
        crossbarGeo.materials = [postMat]

        let crossbar = SCNNode(geometry: crossbarGeo)
        crossbar.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
        crossbar.position = SCNVector3(0, 3.3, -110)
        scene.rootNode.addChildNode(crossbar)

        for xOff: Float in [-3.1, 3.1] {
            let up = SCNNode(geometry: uprightGeo)
            up.position = SCNVector3(xOff, 6.8, -110)
            scene.rootNode.addChildNode(up)
        }

        // Line of Scrimmage & First Down Markers
        let losMat = SCNMaterial()
        losMat.diffuse.contents = UIColor.systemBlue
        let losGeo = SCNBox(width: 53.3, height: 0.03, length: 0.35, chamferRadius: 0)
        losGeo.materials = [losMat]
        let losNode = SCNNode(geometry: losGeo)
        losNode.position = SCNVector3(0, 0.03, -Float(sim.ballYardline))
        scene.rootNode.addChildNode(losNode)
        coordinator.losNode = losNode

        let fdMat = SCNMaterial()
        fdMat.diffuse.contents = UIColor.systemYellow
        let fdGeo = SCNBox(width: 53.3, height: 0.03, length: 0.35, chamferRadius: 0)
        fdGeo.materials = [fdMat]
        let fdNode = SCNNode(geometry: fdGeo)
        fdNode.position = SCNVector3(0, 0.03, -Float(min(100, sim.ballYardline + sim.yardsToGo)))
        scene.rootNode.addChildNode(fdNode)
        coordinator.firstDownNode = fdNode

        // 22 Players
        for p in sim.players {
            let node = makePlayerMesh(isOffense: p.isOffense, color: p.isOffense ? userColor : cpuColor)
            node.position = SCNVector3(Float(p.x), 0.9, -Float(p.y))
            scene.rootNode.addChildNode(node)
            coordinator.playerNodes[p.id] = node
        }

        // Football
        let ballGeo = SCNSphere(radius: 0.28)
        ballGeo.firstMaterial?.diffuse.contents = UIColor(red: 0.55, green: 0.28, blue: 0.12, alpha: 1.0)
        let ballNode = SCNNode(geometry: ballGeo)
        ballNode.scale = SCNVector3(1.0, 0.85, 1.5)
        scene.rootNode.addChildNode(ballNode)
        coordinator.ballNode = ballNode

        // Broadcast Follow Camera
        let camNode = SCNNode()
        camNode.camera = SCNCamera()
        camNode.camera?.zFar = 250
        camNode.position = SCNVector3(0, 14, -Float(sim.ballYardline) + 18)
        camNode.eulerAngles = SCNVector3(-0.55, 0, 0)
        scene.rootNode.addChildNode(camNode)
        coordinator.cameraNode = camNode

        return scene
    }

    private func makePlayerMesh(isOffense: Bool, color: UIColor) -> SCNNode {
        let root = SCNNode()

        let bodyGeo = SCNCapsule(capRadius: 0.38, height: 1.55)
        let bodyMat = SCNMaterial()
        bodyMat.diffuse.contents = color
        bodyGeo.materials = [bodyMat]
        let body = SCNNode(geometry: bodyGeo)
        root.addChildNode(body)

        let helmGeo = SCNSphere(radius: 0.28)
        let helmMat = SCNMaterial()
        helmMat.diffuse.contents = isOffense ? UIColor.white : UIColor.darkGray
        helmGeo.materials = [helmMat]
        let helm = SCNNode(geometry: helmGeo)
        helm.position = SCNVector3(0, 0.9, 0)
        root.addChildNode(helm)

        let ringGeo = SCNTorus(ringRadius: 0.65, pipeRadius: 0.06)
        let ringMat = SCNMaterial()
        ringMat.diffuse.contents = UIColor.systemYellow
        ringGeo.materials = [ringMat]
        let ring = SCNNode(geometry: ringGeo)
        ring.name = "carrierRing"
        ring.position = SCNVector3(0, -0.82, 0)
        ring.isHidden = true
        root.addChildNode(ring)

        return root
    }

    public final class Coordinator {
        var playerNodes: [String: SCNNode] = [:]
        var ballNode: SCNNode?
        var cameraNode: SCNNode?
        var losNode: SCNNode?
        var firstDownNode: SCNNode?

        @MainActor
        func sync(sim: FootballSimEngine, wideCamera: Bool) {
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.016

            for p in sim.players {
                if let node = playerNodes[p.id] {
                    node.position = SCNVector3(Float(p.x), 0.9, -Float(p.y))
                    node.childNode(withName: "carrierRing", recursively: false)?.isHidden = !p.hasBall
                }
            }

            ballNode?.position = SCNVector3(Float(sim.ball.x), Float(sim.ball.z), -Float(sim.ball.y))
            losNode?.position = SCNVector3(0, 0.03, -Float(sim.ballYardline))
            firstDownNode?.position = SCNVector3(0, 0.03, -Float(min(100, sim.ballYardline + sim.yardsToGo)))

            let focusZ = -Float(sim.ball.y)
            let camHeight: Float = wideCamera ? 15.5 : 11.5
            let camBack: Float = wideCamera ? 19.0 : 14.0
            cameraNode?.position = SCNVector3(Float(sim.ball.x) * 0.45, camHeight, focusZ + camBack)
            cameraNode?.eulerAngles = SCNVector3(-0.56, 0, 0)

            SCNTransaction.commit()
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
