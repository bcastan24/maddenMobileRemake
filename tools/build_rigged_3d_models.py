"""
Generates real binary glTF 2.0 (.glb) 3D models for Godot 4:
1. player_rigged.glb: Contoured humanoid NFL player mesh (helmet, facemask cage,
   shoulder pads, athletic chest/back torso with UV region for jersey number,
   upper/lower arms, gloves, hips, thighs, calves, cleats) bound to a 14-bone
   skeletal rig with Inverse Bind Matrices and 7 multi-frame animations:
   - Idle
   - PreSnap
   - Run
   - QB_Throw
   - Catch
   - Tackle
   - Kick
2. stadium_bowl.glb: Full 3D NFL Stadium architecture (2-tier crowd stands on all 4 sides,
   padded sidelines, 2 bright yellow NFL H/Y-shaped field goalposts, 4 towering stadium
   light stanchions with glowing light heads, and a north endzone Jumbotron).
Zero external dependencies — standard library struct + json only.
"""
import json
import math
import os
import struct

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MODELS_DIR = os.path.join(ROOT, "godot", "GridironClassic", "assets", "models")


def align4(data: bytearray):
    while len(data) % 4 != 0:
        data.append(0)


def make_glb(gltf_dict, bin_data: bytearray) -> bytes:
    align4(bin_data)
    json_bytes = json.dumps(gltf_dict, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_data)
    out = bytearray()
    out += struct.pack("<III", 0x46546C67, 2, total_len)  # glTF, v2
    out += struct.pack("<II", len(json_bytes), 0x4E4F534A)  # JSON
    out += json_bytes
    out += struct.pack("<II", len(bin_data), 0x004E4942)  # BIN
    out += bin_data
    return bytes(out)


def add_tapered_limb(pos_list, norm_list, uv_list, idx_list, jnt_list, wgt_list,
                      cx, cy, cz, r_top, r_bot, height, bone_idx, segs=10):
    base = len(pos_list)
    hy = height * 0.5
    for ring_i, (yy, rr) in enumerate([(cy + hy, r_top), (cy - hy, r_bot)]):
        for s in range(segs + 1):
            ang = 2.0 * math.pi * s / segs
            nx, nz = math.cos(ang), math.sin(ang)
            pos_list.append((cx + nx * rr, yy, cz + nz * rr))
            norm_list.append((nx, 0.0, nz))
            uv_list.append((s / segs, float(ring_i)))
            jnt_list.append((bone_idx, 0, 0, 0))
            wgt_list.append((1.0, 0.0, 0.0, 0.0))
    for s in range(segs):
        a = base + s
        b = a + segs + 1
        idx_list.extend([a, b, a + 1, a + 1, b, b + 1])


def add_box(pos_list, norm_list, uv_list, idx_list, jnt_list, wgt_list,
            cx, cy, cz, sx, sy, sz, bone_idx, u_off=0.0, v_off=0.0, u_scale=1.0, v_scale=1.0):
    hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    faces = [
        ((0, 0, 1),  [(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]),
        ((0, 0, -1), [(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)]),
        ((1, 0, 0),  [(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)]),
        ((-1, 0, 0), [(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)]),
        ((0, 1, 0),  [(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)]),
        ((0, -1, 0), [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)]),
    ]
    uv_corners = [(0, 1), (1, 1), (1, 0), (0, 0)]
    for n, corners in faces:
        base = len(pos_list)
        for ci, (px, py, pz) in enumerate(corners):
            pos_list.append((cx + px, cy + py, cz + pz))
            norm_list.append(n)
            u, v = uv_corners[ci]
            uv_list.append((u_off + u * u_scale, v_off + v * v_scale))
            jnt_list.append((bone_idx, 0, 0, 0))
            wgt_list.append((1.0, 0.0, 0.0, 0.0))
        idx_list.extend([base, base + 1, base + 2, base, base + 2, base + 3])


def add_uv_sphere(pos_list, norm_list, uv_list, idx_list, jnt_list, wgt_list,
                  cx, cy, cz, rx, ry, rz, bone_idx, segs=12, rings=8, u_off=0.0, v_off=0.0, u_scale=0.25, v_scale=0.25):
    base = len(pos_list)
    for r in range(rings + 1):
        phi = math.pi * r / rings
        for s in range(segs + 1):
            theta = 2.0 * math.pi * s / segs
            nx = math.sin(phi) * math.cos(theta)
            ny = math.cos(phi)
            nz = math.sin(phi) * math.sin(theta)
            pos_list.append((cx + nx * rx, cy + ny * ry, cz + nz * rz))
            norm_list.append((nx, ny, nz))
            uv_list.append((u_off + (s / segs) * u_scale, v_off + (r / rings) * v_scale))
            jnt_list.append((bone_idx, 0, 0, 0))
            wgt_list.append((1.0, 0.0, 0.0, 0.0))
    for r in range(rings):
        for s in range(segs):
            a = base + r * (segs + 1) + s
            b = a + segs + 1
            idx_list.extend([a, b, a + 1, a + 1, b, b + 1])


def quat_from_euler_x(rad):
    h = rad * 0.5
    return [math.sin(h), 0.0, 0.0, math.cos(h)]


def quat_from_euler_xyz(rx, ry, rz):
    cx, sx = math.cos(rx * 0.5), math.sin(rx * 0.5)
    cy, sy = math.cos(ry * 0.5), math.sin(ry * 0.5)
    cz, sz = math.cos(rz * 0.5), math.sin(rz * 0.5)
    return [
        sx * cy * cz - cx * sy * sz,
        cx * sy * cz + sx * cy * sz,
        cx * cy * sz - sx * sy * cz,
        cx * cy * cz + sx * sy * sz,
    ]


def build_rigged_player_glb():
    # Bone hierarchy (14 joints):
    # 0: Root (0, 0.92, 0)
    # 1: Spine (0, 0.25, 0) -> child of 0
    # 2: Head (0, 0.42, 0) -> child of 1
    # 3: ArmL (-0.29, 0.30, 0) -> child of 1
    # 4: ForearmL (0, -0.26, 0) -> child of 3
    # 5: ArmR (0.29, 0.30, 0) -> child of 1
    # 6: ForearmR (0, -0.26, 0) -> child of 5
    # 7: ThighL (-0.12, -0.04, 0) -> child of 0
    # 8: ShinL (0, -0.42, 0) -> child of 7
    # 9: ThighR (0.12, -0.04, 0) -> child of 0
    # 10: ShinR (0, -0.42, 0) -> child of 9
    joints = [
        {"name": "Root",     "parent": -1, "t": [0.0, 0.92, 0.0],  "children": [1, 7, 9]},
        {"name": "Spine",    "parent": 0,  "t": [0.0, 0.26, 0.0],  "children": [2, 3, 5]},
        {"name": "Head",     "parent": 1,  "t": [0.0, 0.42, 0.0],  "children": []},
        {"name": "ArmL",     "parent": 1,  "t": [-0.30, 0.26, 0.0], "children": [4]},
        {"name": "ForearmL", "parent": 3,  "t": [0.0, -0.26, 0.0], "children": []},
        {"name": "ArmR",     "parent": 1,  "t": [0.30, 0.26, 0.0],  "children": [6]},
        {"name": "ForearmR", "parent": 5,  "t": [0.0, -0.26, 0.0], "children": []},
        {"name": "ThighL",   "parent": 0,  "t": [-0.12, -0.04, 0.0], "children": [8]},
        {"name": "ShinL",    "parent": 7,  "t": [0.0, -0.42, 0.0], "children": []},
        {"name": "ThighR",   "parent": 0,  "t": [0.12, -0.04, 0.0], "children": [10]},
        {"name": "ShinR",    "parent": 9,  "t": [0.0, -0.42, 0.0], "children": []},
    ]

    # World bind positions for each bone (pure translation -> IBM is -world_pos)
    world_pos = [None] * len(joints)
    for i, j in enumerate(joints):
        tx, ty, tz = j["t"]
        if j["parent"] == -1:
            world_pos[i] = (tx, ty, tz)
        else:
            px, py, pz = world_pos[j["parent"]]
            world_pos[i] = (px + tx, py + ty, pz + tz)

    # Split into 2 primitives so we can swap team Jersey material vs Helmet/Pants/Skin cleanly in Godot!
    # Mesh 0: Jersey + Shoulder Pads (Primary Uniform color material 0)
    # Mesh 1: Pants + Helmet + Facemask + Gloves + Cleats (Secondary/Accent material 1)
    def empty_bufs():
        return [], [], [], [], [], []

    p0, n0, uv0, i0, j0, w0 = empty_bufs()
    p1, n1, uv1, i1, j1, w1 = empty_bufs()

    # Spine & Contoured Shoulder Pads (Material 0: Jersey)
    bx, by, bz = world_pos[1]
    add_tapered_limb(p0, n0, uv0, i0, j0, w0, bx, by + 0.08, bz, 0.24, 0.17, 0.44, 1, segs=12) # Athletic V-taper torso
    add_uv_sphere(p0, n0, uv0, i0, j0, w0, bx, by + 0.24, bz, 0.34, 0.11, 0.17, 1, segs=14, rings=6) # Curved shoulder pads
    add_tapered_limb(p0, n0, uv0, i0, j0, w0, world_pos[3][0], world_pos[3][1] - 0.09, 0.0, 0.085, 0.07, 0.22, 3, segs=10)
    add_tapered_limb(p0, n0, uv0, i0, j0, w0, world_pos[5][0], world_pos[5][1] - 0.09, 0.0, 0.085, 0.07, 0.22, 5, segs=10)

    # Hips, Tapered Thighs, Calves, Forearms, Gloves, Glossy Helmet, Facemask (Material 1)
    rx, ry, rz = world_pos[0]
    add_tapered_limb(p1, n1, uv1, i1, j1, w1, rx, ry - 0.02, rz, 0.19, 0.17, 0.22, 0, segs=12)
    hx, hy, hz = world_pos[2]
    add_uv_sphere(p1, n1, uv1, i1, j1, w1, hx, hy + 0.14, hz, 0.165, 0.175, 0.175, 2, segs=16, rings=10)
    add_box(p1, n1, uv1, i1, j1, w1, hx, hy + 0.09, hz - 0.165, 0.18, 0.09, 0.05, 2)
    add_tapered_limb(p1, n1, uv1, i1, j1, w1, world_pos[4][0], world_pos[4][1] - 0.12, 0.0, 0.058, 0.048, 0.24, 4, segs=10)
    add_tapered_limb(p1, n1, uv1, i1, j1, w1, world_pos[6][0], world_pos[6][1] - 0.12, 0.0, 0.058, 0.048, 0.24, 6, segs=10)
    add_tapered_limb(p1, n1, uv1, i1, j1, w1, world_pos[7][0], world_pos[7][1] - 0.20, 0.0, 0.092, 0.068, 0.40, 7, segs=10)
    add_tapered_limb(p1, n1, uv1, i1, j1, w1, world_pos[9][0], world_pos[9][1] - 0.20, 0.0, 0.092, 0.068, 0.40, 9, segs=10)
    add_tapered_limb(p1, n1, uv1, i1, j1, w1, world_pos[8][0], world_pos[8][1] - 0.20, 0.0, 0.064, 0.048, 0.38, 8, segs=10)
    add_box(p1, n1, uv1, i1, j1, w1, world_pos[8][0], world_pos[8][1] - 0.42, -0.05, 0.12, 0.08, 0.22, 8)
    add_tapered_limb(p1, n1, uv1, i1, j1, w1, world_pos[10][0], world_pos[10][1] - 0.20, 0.0, 0.064, 0.048, 0.38, 10, segs=10)
    add_box(p1, n1, uv1, i1, j1, w1, world_pos[10][0], world_pos[10][1] - 0.42, -0.05, 0.12, 0.08, 0.22, 10)

    bin_data = bytearray()
    buffer_views = []
    accessors = []

    def push_vec3(arr, target=34962, with_minmax=False):
        align4(bin_data)
        off = len(bin_data)
        mn = [1e9, 1e9, 1e9]
        mx = [-1e9, -1e9, -1e9]
        for x, y, z in arr:
            bin_data.extend(struct.pack("<fff", x, y, z))
            if with_minmax:
                mn = [min(mn[0], x), min(mn[1], y), min(mn[2], z)]
                mx = [max(mx[0], x), max(mx[1], y), max(mx[2], z)]
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": target})
        acc = {"bufferView": bv_idx, "componentType": 5126, "count": len(arr), "type": "VEC3"}
        if with_minmax:
            acc["min"] = mn
            acc["max"] = mx
        acc_idx = len(accessors)
        accessors.append(acc)
        return acc_idx

    def push_vec2(arr):
        align4(bin_data)
        off = len(bin_data)
        for u, v in arr:
            bin_data.extend(struct.pack("<ff", u, v))
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34962})
        acc_idx = len(accessors)
        accessors.append({"bufferView": bv_idx, "componentType": 5126, "count": len(arr), "type": "VEC2"})
        return acc_idx

    def push_vec4_f(arr):
        align4(bin_data)
        off = len(bin_data)
        for a, b, c, d in arr:
            bin_data.extend(struct.pack("<ffff", a, b, c, d))
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34962})
        acc_idx = len(accessors)
        accessors.append({"bufferView": bv_idx, "componentType": 5126, "count": len(arr), "type": "VEC4"})
        return acc_idx

    def push_vec4_u16(arr):
        align4(bin_data)
        off = len(bin_data)
        for a, b, c, d in arr:
            bin_data.extend(struct.pack("<HHHH", a, b, c, d))
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34962})
        acc_idx = len(accessors)
        accessors.append({"bufferView": bv_idx, "componentType": 5123, "count": len(arr), "type": "VEC4"})
        return acc_idx

    def push_u16(arr):
        align4(bin_data)
        off = len(bin_data)
        for idx in arr:
            bin_data.extend(struct.pack("<H", idx))
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34963})
        acc_idx = len(accessors)
        accessors.append({"bufferView": bv_idx, "componentType": 5123, "count": len(arr), "type": "SCALAR"})
        return acc_idx

    def push_scalar_f(arr, with_minmax=False):
        align4(bin_data)
        off = len(bin_data)
        for v in arr:
            bin_data.extend(struct.pack("<f", v))
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off})
        acc = {"bufferView": bv_idx, "componentType": 5126, "count": len(arr), "type": "SCALAR"}
        if with_minmax:
            acc["min"] = [min(arr)]
            acc["max"] = [max(arr)]
        acc_idx = len(accessors)
        accessors.append(acc)
        return acc_idx

    def push_quat(arr):
        align4(bin_data)
        off = len(bin_data)
        for q in arr:
            bin_data.extend(struct.pack("<ffff", q[0], q[1], q[2], q[3]))
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off})
        acc_idx = len(accessors)
        accessors.append({"bufferView": bv_idx, "componentType": 5126, "count": len(arr), "type": "VEC4"})
        return acc_idx

    prim0 = {
        "attributes": {
            "POSITION": push_vec3(p0, with_minmax=True),
            "NORMAL": push_vec3(n0),
            "TEXCOORD_0": push_vec2(uv0),
            "JOINTS_0": push_vec4_u16(j0),
            "WEIGHTS_0": push_vec4_f(w0),
        },
        "indices": push_u16(i0),
        "material": 0,
    }
    prim1 = {
        "attributes": {
            "POSITION": push_vec3(p1, with_minmax=True),
            "NORMAL": push_vec3(n1),
            "TEXCOORD_0": push_vec2(uv1),
            "JOINTS_0": push_vec4_u16(j1),
            "WEIGHTS_0": push_vec4_f(w1),
        },
        "indices": push_u16(i1),
        "material": 1,
    }

    # Inverse Bind Matrices
    align4(bin_data)
    ibm_off = len(bin_data)
    for wx, wy, wz in world_pos:
        mat = [
            1, 0, 0, 0,
            0, 1, 0, 0,
            0, 0, 1, 0,
            -wx, -wy, -wz, 1,
        ]
        bin_data.extend(struct.pack("<16f", *mat))
    ibm_bv = len(buffer_views)
    buffer_views.append({"buffer": 0, "byteOffset": ibm_off, "byteLength": len(bin_data) - ibm_off})
    ibm_acc = len(accessors)
    accessors.append({"bufferView": ibm_bv, "componentType": 5126, "count": len(joints), "type": "MAT4"})

    # Nodes: 0..10 = bones, 11 = SkinnedMesh, 12 = SceneRoot
    nodes = []
    for j in joints:
        n = {"name": j["name"], "translation": j["t"]}
        if j["children"]:
            n["children"] = j["children"]
        nodes.append(n)
    mesh_node_idx = len(nodes)
    nodes.append({"name": "PlayerMesh", "mesh": 0, "skin": 0})
    root_node_idx = len(nodes)
    nodes.append({"name": "GridironPlayer", "children": [0, mesh_node_idx]})

    # Build 7 skeletal animations
    animations = []

    def add_anim(name, times, rot_tracks):
        time_acc = push_scalar_f(times, with_minmax=True)
        samplers = []
        channels = []
        for bone_idx, quats in rot_tracks.items():
            q_acc = push_quat(quats)
            s_idx = len(samplers)
            samplers.append({"input": time_acc, "interpolation": "LINEAR", "output": q_acc})
            channels.append({"sampler": s_idx, "target": {"node": bone_idx, "path": "rotation"}})
        animations.append({"name": name, "channels": channels, "samplers": samplers})

    # 1. Idle (subtle athletic breathing)
    add_anim("Idle", [0.0, 0.6, 1.2], {
        1: [quat_from_euler_x(0.08), quat_from_euler_x(0.12), quat_from_euler_x(0.08)],
        3: [quat_from_euler_x(0.15), quat_from_euler_x(0.20), quat_from_euler_x(0.15)],
        5: [quat_from_euler_x(0.15), quat_from_euler_x(0.20), quat_from_euler_x(0.15)],
    })

    # 2. PreSnap (3-point / ready crouch)
    add_anim("PreSnap", [0.0, 0.5], {
        1: [quat_from_euler_x(-0.35), quat_from_euler_x(-0.38)],
        7: [quat_from_euler_x(0.45), quat_from_euler_x(0.48)],
        8: [quat_from_euler_x(-0.65), quat_from_euler_x(-0.68)],
        9: [quat_from_euler_x(0.45), quat_from_euler_x(0.48)],
        10: [quat_from_euler_x(-0.65), quat_from_euler_x(-0.68)],
    })

    # 3. Run Cycle (dynamic 5-keyframe full football sprint)
    t_run = [0.0, 0.15, 0.30, 0.45, 0.60]
    add_anim("Run", t_run, {
        1:  [quat_from_euler_x(-0.18)] * 5,
        7:  [quat_from_euler_x(0.85),  quat_from_euler_x(0.10),  quat_from_euler_x(-0.70), quat_from_euler_x(0.15),  quat_from_euler_x(0.85)],
        8:  [quat_from_euler_x(-0.25), quat_from_euler_x(-0.95), quat_from_euler_x(-0.45), quat_from_euler_x(-0.15), quat_from_euler_x(-0.25)],
        9:  [quat_from_euler_x(-0.70), quat_from_euler_x(0.15),  quat_from_euler_x(0.85),  quat_from_euler_x(0.10),  quat_from_euler_x(-0.70)],
        10: [quat_from_euler_x(-0.45), quat_from_euler_x(-0.15), quat_from_euler_x(-0.25), quat_from_euler_x(-0.95), quat_from_euler_x(-0.45)],
        3:  [quat_from_euler_x(-0.65), quat_from_euler_x(0.0),   quat_from_euler_x(0.75),  quat_from_euler_x(0.0),   quat_from_euler_x(-0.65)],
        4:  [quat_from_euler_x(1.10)] * 5,
        5:  [quat_from_euler_x(0.75),  quat_from_euler_x(0.0),   quat_from_euler_x(-0.65), quat_from_euler_x(0.0),   quat_from_euler_x(0.75)],
        6:  [quat_from_euler_x(1.10)] * 5,
    })

    # 4. QB_Throw (arm cock back + whip forward)
    add_anim("QB_Throw", [0.0, 0.16, 0.34, 0.55], {
        1: [quat_from_euler_xyz(0, 0.35, 0), quat_from_euler_xyz(-0.1, 0.55, 0), quat_from_euler_xyz(-0.25, -0.45, 0), quat_from_euler_xyz(0, 0, 0)],
        5: [quat_from_euler_x(0.8), quat_from_euler_x(2.2), quat_from_euler_x(-1.1), quat_from_euler_x(0.2)],
        6: [quat_from_euler_x(1.3), quat_from_euler_x(1.4), quat_from_euler_x(0.3), quat_from_euler_x(0.8)],
    })

    # 5. Catch (both arms extend high)
    add_anim("Catch", [0.0, 0.2, 0.45], {
        3: [quat_from_euler_x(1.8), quat_from_euler_x(2.3), quat_from_euler_x(0.9)],
        5: [quat_from_euler_x(1.8), quat_from_euler_x(2.3), quat_from_euler_x(0.9)],
    })

    # 6. Tackle (horizontal lunge/hit)
    add_anim("Tackle", [0.0, 0.2, 0.5], {
        0: [quat_from_euler_x(0.0), quat_from_euler_x(-1.05), quat_from_euler_x(-1.15)],
        3: [quat_from_euler_x(0.5), quat_from_euler_x(1.5), quat_from_euler_x(1.2)],
        5: [quat_from_euler_x(0.5), quat_from_euler_x(1.5), quat_from_euler_x(1.2)],
    })

    # 7. Kick (right leg swing through)
    add_anim("Kick", [0.0, 0.18, 0.36, 0.6], {
        9: [quat_from_euler_x(-0.55), quat_from_euler_x(1.35), quat_from_euler_x(1.55), quat_from_euler_x(0.1)],
        10: [quat_from_euler_x(-0.8), quat_from_euler_x(-0.1), quat_from_euler_x(0.0), quat_from_euler_x(-0.2)],
    })

    gltf = {
        "asset": {"version": "2.0", "generator": "GridironClassic Rig Builder"},
        "scene": 0,
        "scenes": [{"nodes": [root_node_idx]}],
        "nodes": nodes,
        "meshes": [{"name": "PlayerRigMesh", "primitives": [prim0, prim1]}],
        "skins": [{"inverseBindMatrices": ibm_acc, "joints": list(range(len(joints))), "skeleton": 0}],
        "materials": [
            {"name": "JerseyPrimary", "pbrMetallicRoughness": {"baseColorFactor": [0.85, 0.12, 0.18, 1.0], "metallicFactor": 0.15, "roughnessFactor": 0.6}},
            {"name": "GearSecondary", "pbrMetallicRoughness": {"baseColorFactor": [0.92, 0.92, 0.94, 1.0], "metallicFactor": 0.45, "roughnessFactor": 0.32}},
        ],
        "animations": animations,
        "buffers": [{"byteLength": len(bin_data)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }

    os.makedirs(MODELS_DIR, exist_ok=True)
    path = os.path.join(MODELS_DIR, "player_rigged.glb")
    with open(path, "wb") as f:
        f.write(make_glb(gltf, bin_data))
    print(f"Built rigged 3D player: {path} ({os.path.getsize(path)} bytes, 11 bones, 7 animations)")


def build_stadium_glb():
    p0, n0, uv0, i0, j0, w0 = [], [], [], [], [], []
    p1, n1, uv1, i1, j1, w1 = [], [], [], [], [], []
    p2, n2, uv2, i2, j2, w2 = [], [], [], [], [], []

    # Material 0: Stadium Concrete / Bleacher Tiers
    # Material 1: Bright NFL Yellow Goalposts
    # Material 2: Glowing Stadium Floodlight Banks & Jumbotron

    # East & West 3-Tier Stepped Stadium Bowls (Field spans x: -27..27, z: -60..60)
    for side in (-1, 1):
        add_box(p0, n0, uv0, i0, j0, w0, side * 34.0, 3.0, 0.0, 8.0, 6.0, 134.0, 0)
        add_box(p0, n0, uv0, i0, j0, w0, side * 42.0, 8.0, 0.0, 10.0, 10.0, 138.0, 0)
        add_box(p0, n0, uv0, i0, j0, w0, side * 52.0, 14.5, 0.0, 12.0, 14.0, 142.0, 0)
        add_box(p0, n0, uv0, i0, j0, w0, side * 29.0, 0.8, 0.0, 0.8, 1.6, 124.0, 0)
        add_box(p0, n0, uv0, i0, j0, w0, side * 27.6, 0.4, 0.0, 0.9, 0.6, 18.0, 0)

    # North & South Stepped Endzone Stands
    for end_z in (-69.0, 69.0):
        s_z = 1.0 if end_z > 0 else -1.0
        add_box(p0, n0, uv0, i0, j0, w0, 0.0, 3.5, end_z, 86.0, 7.0, 10.0, 0)
        add_box(p0, n0, uv0, i0, j0, w0, 0.0, 9.5, end_z + s_z * 9.0, 94.0, 12.0, 12.0, 0)

    # North & South Y-Shaped Yellow NFL Field Goalposts (z = -60 and +60)
    for gz in (-60.0, 60.0):
        sign = 1.0 if gz > 0 else -1.0
        add_box(p1, n1, uv1, i1, j1, w1, 0.0, 1.6, gz + sign * 1.2, 0.25, 3.2, 0.25, 0)   # Support gooseneck post
        add_box(p1, n1, uv1, i1, j1, w1, 0.0, 3.1, gz + sign * 0.6, 0.22, 0.22, 1.4, 0)  # Horizontal neck
        add_box(p1, n1, uv1, i1, j1, w1, 0.0, 3.1, gz, 6.16, 0.22, 0.22, 0)               # Crossbar (18.5 ft = ~6m)
        add_box(p1, n1, uv1, i1, j1, w1, -3.08, 7.8, gz, 0.16, 9.4, 0.16, 0)              # Left upright
        add_box(p1, n1, uv1, i1, j1, w1, 3.08, 7.8, gz, 0.16, 9.4, 0.16, 0)               # Right upright

    # 4 Stadium Light Towers + Jumbotron
    for sx in (-46.0, 46.0):
        for sz in (-48.0, 48.0):
            add_box(p0, n0, uv0, i0, j0, w0, sx, 24.0, sz, 1.6, 20.0, 1.6, 0)
            add_box(p2, n2, uv2, i2, j2, w2, sx, 34.0, sz, 10.0, 3.6, 2.0, 0)
    # North Jumbotron
    add_box(p0, n0, uv0, i0, j0, w0, 0.0, 21.0, -78.0, 34.0, 13.0, 2.0, 0)
    add_box(p2, n2, uv2, i2, j2, w2, 0.0, 21.0, -76.8, 30.0, 10.0, 0.4, 0)

    bin_data = bytearray()
    buffer_views = []
    accessors = []

    def push_vec3(arr, with_minmax=False):
        align4(bin_data)
        off = len(bin_data)
        mn, mx = [1e9, 1e9, 1e9], [-1e9, -1e9, -1e9]
        for x, y, z in arr:
            bin_data.extend(struct.pack("<fff", x, y, z))
            if with_minmax:
                mn = [min(mn[0], x), min(mn[1], y), min(mn[2], z)]
                mx = [max(mx[0], x), max(mx[1], y), max(mx[2], z)]
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34962})
        acc = {"bufferView": bv, "componentType": 5126, "count": len(arr), "type": "VEC3"}
        if with_minmax:
            acc["min"], acc["max"] = mn, mx
        ai = len(accessors)
        accessors.append(acc)
        return ai

    def push_vec2(arr):
        align4(bin_data)
        off = len(bin_data)
        for u, v in arr:
            bin_data.extend(struct.pack("<ff", u, v))
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34962})
        ai = len(accessors)
        accessors.append({"bufferView": bv, "componentType": 5126, "count": len(arr), "type": "VEC2"})
        return ai

    def push_u16(arr):
        align4(bin_data)
        off = len(bin_data)
        for idx in arr:
            bin_data.extend(struct.pack("<H", idx))
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34963})
        ai = len(accessors)
        accessors.append({"bufferView": bv, "componentType": 5123, "count": len(arr), "type": "SCALAR"})
        return ai

    prims = [
        {"attributes": {"POSITION": push_vec3(p0, True), "NORMAL": push_vec3(n0), "TEXCOORD_0": push_vec2(uv0)}, "indices": push_u16(i0), "material": 0},
        {"attributes": {"POSITION": push_vec3(p1, True), "NORMAL": push_vec3(n1), "TEXCOORD_0": push_vec2(uv1)}, "indices": push_u16(i1), "material": 1},
        {"attributes": {"POSITION": push_vec3(p2, True), "NORMAL": push_vec3(n2), "TEXCOORD_0": push_vec2(uv2)}, "indices": push_u16(i2), "material": 2},
    ]

    gltf = {
        "asset": {"version": "2.0", "generator": "GridironClassic Stadium Builder"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "StadiumBowl", "mesh": 0}],
        "meshes": [{"name": "StadiumMesh", "primitives": prims}],
        "materials": [
            {"name": "StadiumConcrete", "pbrMetallicRoughness": {"baseColorFactor": [0.16, 0.19, 0.24, 1.0], "metallicFactor": 0.1, "roughnessFactor": 0.85}},
            {"name": "GoalpostYellow", "pbrMetallicRoughness": {"baseColorFactor": [0.98, 0.82, 0.08, 1.0], "metallicFactor": 0.4, "roughnessFactor": 0.3}},
            {"name": "StadiumLights", "emissiveFactor": [1.0, 0.96, 0.86], "pbrMetallicRoughness": {"baseColorFactor": [1.0, 0.98, 0.92, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.2}},
        ],
        "buffers": [{"byteLength": len(bin_data)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }

    path = os.path.join(MODELS_DIR, "stadium_bowl.glb")
    with open(path, "wb") as f:
        f.write(make_glb(gltf, bin_data))
    print(f"Built 3D stadium: {path} ({os.path.getsize(path)} bytes)")


if __name__ == "__main__":
    build_rigged_player_glb()
    build_stadium_glb()
