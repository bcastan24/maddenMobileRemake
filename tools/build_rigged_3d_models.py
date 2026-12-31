"""
Generates high-detail rigged binary glTF 2.0 (.glb) 3D models for Godot 4:
1. player_rigged.glb: Athletic 6-material contoured NFL player rig (articulated hands, feet and shoulder girdle):
   - Surface 0: JerseyPrimary (V-taper chest, broad curved shoulder pads, collar cuff, jersey sleeves, team socks)
   - Surface 1: GearHelmetPants (Glossy sculpted helmet dome, waist/hip girdle, muscular padded thigh pants, cleats)
   - Surface 2: SkinTone (Athletic neck, lower face/jaw under helmet, bare biceps/forearms)
   - Surface 3: FacemaskAndGloves (3-bar metallic wire facemask cage, helmet crown stripe, taped wrists & receiver gloves)
   Animations: Idle, PreSnap, PreSnap_OL, PreSnap_QB, QB_Dropback, Handoff_Give, Handoff_Take,
                  Run, Run_Carrier, QB_Throw, Catch, OL_Block, Tackle, Tackle_Fall, Kick, Cut, Truck, Spin, QB_Set, Salute
2. stadium_bowl.glb: 3-tier stadium stands, concrete perimeter wall, yellow Y-goalposts, floodlights, Jumbotron.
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
    out += struct.pack("<III", 0x46546C67, 2, total_len)
    out += struct.pack("<II", len(json_bytes), 0x4E4F534A)
    out += json_bytes
    out += struct.pack("<II", len(bin_data), 0x004E4942)
    out += bin_data
    return bytes(out)


def add_tapered_limb(pos_list, norm_list, uv_list, idx_list, jnt_list, wgt_list,
                      cx, cy, cz, rx_top, rz_top, rx_bot, rz_bot, height, bone_idx, segs=12):
    base = len(pos_list)
    hy = height * 0.5
    for ring_i, (yy, rx, rz) in enumerate([(cy + hy, rx_top, rz_top), (cy - hy, rx_bot, rz_bot)]):
        for s in range(segs + 1):
            ang = 2.0 * math.pi * s / segs
            nx, nz = math.cos(ang), math.sin(ang)
            pos_list.append((cx + nx * rx, yy, cz + nz * rz))
            norm_list.append((nx, 0.0, nz))
            uv_list.append((s / segs, float(ring_i)))
            jnt_list.append((bone_idx, 0, 0, 0))
            wgt_list.append((1.0, 0.0, 0.0, 0.0))
    for s in range(segs):
        a = base + s
        b = a + segs + 1
        idx_list.extend([a, a + 1, b, a + 1, b + 1, b])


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
                  cx, cy, cz, rx, ry, rz, bone_idx, segs=14, rings=8):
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
            uv_list.append((s / segs, r / rings))
            jnt_list.append((bone_idx, 0, 0, 0))
            wgt_list.append((1.0, 0.0, 0.0, 0.0))
    for r in range(rings):
        for s in range(segs):
            a = base + r * (segs + 1) + s
            b = a + segs + 1
            idx_list.extend([a, a + 1, b, a + 1, b + 1, b])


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
    joints = [
        {"name": "Root",     "parent": -1, "t": [0.0, 0.96, 0.0],   "children": [1, 7, 9]},
        {"name": "Spine",    "parent": 0,  "t": [0.0, 0.25, 0.0],   "children": [2, 3, 5]},
        {"name": "Head",     "parent": 1,  "t": [0.0, 0.44, 0.0],   "children": []},
        {"name": "ArmL",     "parent": 1,  "t": [-0.277, 0.26, 0.0], "children": [4]},
        {"name": "ForearmL", "parent": 3,  "t": [0.0, -0.27, 0.0],  "children": []},
        {"name": "ArmR",     "parent": 1,  "t": [0.277, 0.26, 0.0],  "children": [6]},
        {"name": "ForearmR", "parent": 5,  "t": [0.0, -0.27, 0.0],  "children": []},
        {"name": "ThighL",   "parent": 0,  "t": [-0.112, -0.04, 0.0],"children": [8]},
        {"name": "ShinL",    "parent": 7,  "t": [0.0, -0.44, 0.0],  "children": []},
        {"name": "ThighR",   "parent": 0,  "t": [0.112, -0.04, 0.0], "children": [10]},
        {"name": "ShinR",    "parent": 9,  "t": [0.0, -0.44, 0.0],  "children": []},
    ]

    world_pos = [None] * len(joints)
    for i, j in enumerate(joints):
        tx, ty, tz = j["t"]
        if j["parent"] == -1:
            world_pos[i] = (tx, ty, tz)
        else:
            px, py, pz = world_pos[j["parent"]]
            world_pos[i] = (px + tx, py + ty, pz + tz)

    # Preserve the original bind pose and indices so authored clips still apply.
    def joint(name, parent, offset):
        idx = len(joints)
        joints.append(dict(name=name,parent=parent,t=offset,children=[]))
        joints[parent]["children"].append(idx)
        world_pos.append(tuple(a+b for a,b in zip(world_pos[parent],offset)))
        return idx

    def reparent(child, parent):
        j = joints[child]
        joints[j["parent"]]["children"].remove(child)
        j["parent"] = parent
        j["t"] = [a-b for a,b in zip(world_pos[child],world_pos[parent])]
        joints[parent]["children"].append(child)

    pelvis = joint("Pelvis",0,[0,0,0])
    for part in (1,7,9):
        reparent(part,pelvis)
    chest = joint("Chest",1,[0,.19,0])
    neck = joint("Neck",chest,[0,.17,0])
    reparent(2,neck)
    feet, hands = {}, {}
    for side,letter,arm,leg in [(-1,"L",3,8),(1,"R",5,10)]:
        clavicle = joint("Clavicle"+letter,chest,[side*.12,.07,0])
        reparent(arm,clavicle)
        hands[arm+1] = joint("Hand"+letter,arm+1,[0,-.21,0])
        feet[leg] = joint("Foot"+letter,leg,[0,-.365,0])
        joint("Toe"+letter,feet[leg],[0,-.07,-.12])

    def empty():
        return [], [], [], [], [], []

    # Jersey, helmet, skin, tape, pants and dark equipment.
    bufs = [empty() for _ in range(6)]

    def contour(material, bone, profile, count=16, blend=False):
        """Loft horizontal elliptical sections in bone space from top to bottom."""
        pos, normals, uv, idx, joints_out, weights = bufs[material]
        x, y, z = world_pos[bone]
        for i, (height, width, depth, offset) in enumerate(profile):
            start = len(pos)
            above = profile[max(0, i-1)]
            below = profile[min(len(profile)-1, i+1)]
            rise = above[0]-below[0]
            for k in range(count):
                angle = k*math.tau/count
                a, b = math.cos(angle), math.sin(angle)
                pos.append((x+width*a, y+height, z+offset+depth*b))
                nx, nz = a/width, b/depth
                ny = (nx*a*(below[1]-above[1])+nz*(b*(below[2]-above[2])+below[3]-above[3]))/rise
                length = math.sqrt(nx*nx+ny*ny+nz*nz)
                normals.append((nx/length, ny/length, nz/length))
                uv.append((k/count, i/(len(profile)-1)))
                weight = min(1., max(0., (height+.15)/.23)) if blend else 1.
                joints_out.append((bone, 0, 0, 0))
                weights.append((weight, 1.-weight, 0., 0.))
                if i:
                    l, r = start+k, start+(k+1)%count
                    idx.extend((l-count, r-count, l, r-count, r, l))

    # The hem follows the hips while the pads follow the spine.
    p0, n0, uv0, i0, j0, w0 = bufs[0]
    contour(0, 1, [(.381,.09,.085,0),(.355,.219,.139,0),
        (.316,.341,.175,0),(.257,.35,.19,0),(.175,.284,.187,-.002),
        (.085,.229,.164,-.003),(.018,.197,.141,0),(-.06,.185,.136,0),
        (-.118,.203,.145,0),(-.17,.199,.139,0)], 24, True)
    for arm in (3,5):
        contour(0, arm, [(.098,.025,.04,0),(.084,.081,.106,0),
            (.038,.116,.148,0),(-.056,.11,.129,0),(-.129,.091,.098,0),
            (-.152,.086,.092,0)])
        contour(3, arm, [(-.102,.1,.111,0),(-.117,.097,.106,0)])
        contour(2, arm, [(-.115,.077,.082,0),(-.187,.089,.091,-.005),
            (-.25,.072,.071,0),(-.28,.066,.064,0)])
        contour(2, arm+1, [(.02,.066,.065,0),(-.051,.073,.076,0),
            (-.122,.064,.064,0),(-.205,.05,.054,0)])
    # Curved knee pads, piped pants seams and a raised collar.
    for side,leg in [(-1,7),(1,9)]:
        x,y,_ = world_pos[leg]
        add_uv_sphere(*bufs[4],x,y-.355,-.068,.074,.091,.045,leg,10,6)
        for k in range(9):
            add_box(*bufs[0],x+side*(.122-.032*(k/8)**2),y-.052-.038*k,0,.009,.041,.033,leg)
    contour(3,1,[(.385,.111,.106,0),(.367,.145,.118,0),(.346,.153,.127,0)])
    # High football socks on upper shins
    add_tapered_limb(p0, n0, uv0, i0, j0, w0, world_pos[8][0], world_pos[8][1] - 0.15, 0.0, 0.078, 0.078, 0.062, 0.062, 0.26, 8, segs=10)
    add_tapered_limb(p0, n0, uv0, i0, j0, w0, world_pos[10][0], world_pos[10][1] - 0.15, 0.0, 0.078, 0.078, 0.062, 0.062, 0.26, 10, segs=10)

    # Surface 1: Glossy NFL Helmet Shell, Hips/Girdle, Muscular Thigh Pants
    p1, n1, uv1, i1, j1, w1 = bufs[1]
    rx, ry, rz = world_pos[0]
    contour(4, 0, [(.109,.206,.145,0),(.014,.224,.157,.006),
        (-.065,.223,.155,.012),(-.126,.185,.119,0)])
    hx, hy, hz = world_pos[2]
    contour(1, 2, [(.332,.004,.004,0),(.326,.064,.078,0),(.304,.107,.131,0),
        (.26,.148,.171,0),(.202,.166,.188,0),(.166,.169,.185,.006),
        (.14,.166,.135,.045),(.061,.152,.134,.047),(.014,.119,.096,.047)],24)
    for thigh in (7,9):
        contour(4, thigh, [(.045,.105,.117,0),(-.044,.123,.144,0),
            (-.146,.121,.142,-.007),(-.268,.112,.12,-.009),
            (-.35,.092,.097,0),(-.411,.089,.093,0),(-.452,.081,.084,0)])
    # Surface 2: Athletic Skin (Neck, Lower Face, Upper Arms Below Sleeves, Bare Forearms)
    p2, n2, uv2, i2, j2, w2 = bufs[2]
    add_tapered_limb(p2, n2, uv2, i2, j2, w2, hx, hy - 0.01, hz, 0.082, 0.082, 0.095, 0.095, 0.14, 2, segs=10)
    add_uv_sphere(*bufs[2], hx, hy+.088, -.106, .111, .096, .084, 2)
    add_uv_sphere(*bufs[5], hx, hy+.146, -.128, .128, .046, .076, 2)
    add_uv_sphere(*bufs[3], hx, hy+.018, -.143, .074, .028, .049, 2)

    # Surface 3: Facemask Steel Cage, Helmet Crown Stripe, Wrist Tape/Gloves, Cleats
    p3, n3, uv3, i3, j3, w3 = bufs[3]
    # Fill the joints through the full range of flexion.
    for side, arm, thigh in [(-1, 3, 7), (1, 5, 9)]:
        x, y, _ = world_pos[arm]
        add_uv_sphere(*bufs[2], x, y-.27, 0, .069, .072, .069, arm)
        add_tapered_limb(*bufs[1], x, y-.14, 0, .091, .091, .09, .09, .025, arm)
        x, y, _ = world_pos[thigh]
        add_uv_sphere(*bufs[4], x, y, 0, .116, .11, .116, thigh)
        add_uv_sphere(*bufs[4], x, y-.44, 0, .087, .095, .089, thigh)
        add_uv_sphere(*bufs[3], side*.157, hy+.115, -.022, .023, .042, .042, 2)
    add_tapered_limb(*bufs[3], 0, 1.056, 0, .222, .153, .222, .153, .035, 0)
    # 3-bar wire facemask cage + helmet stripe
    # Wrap the mask around both cheeks, leaving an open visor above.
    for level, front in [(.098,-.21),(.049,-.201),(.017,-.179)]:
        for k in range(-6,7):
            x = k*.02
            add_box(*bufs[3], x, hy+level, front+.044*(k/6)**2, .022,.011,.017,2)
    for side in (-1,1):
        # Two branches from helmet fasteners to the chin cup.
        for branch in [-1,1]:
            for k in range(8):
                t = k/7
                add_box(*bufs[3],side*(.145-.076*t),hy+.10-.085*t,
                        -.033-.107*t+branch*.041*(1-t),.016,.017,.024,2)
        add_box(*bufs[3],side*.068,hy+.057,-.184,.013,.085,.028,2)
        add_box(*bufs[3],side*.125,hy+.102,-.105,.014,.017,.14,2)
        add_box(*bufs[3],side*.125,hy+.062,-.148,.014,.088,.018,2)
        add_uv_sphere(*bufs[5], side*.173,hy+.116,-.026,.009,.022,.022,2,8,5)
    for i in range(-3,4):
        add_box(*bufs[3],i*.037,hy+.178,-.184+.036*(i/3)**2,.039,.012,.025,2)
    add_uv_sphere(*bufs[4], 0, .938, 0, .232, .156, .159, 0)
    add_uv_sphere(*bufs[2], 0, 1.622, 0, .103, .107, .097, 1)
    # Contoured crown stripe follows the helmet instead of floating above it.
    for i in range(-5, 8):
        theta = i * .185
        add_uv_sphere(*bufs[3], 0, hy+.15+.182*math.cos(theta), .182*math.sin(theta),
                      .023, .011, .023, 2, segs=8, rings=4)
    for side, wrist, leg in [(-1,4,8), (1,6,10)]:
        x, y, _ = world_pos[wrist]
        add_tapered_limb(*bufs[3], x, y-.175, 0, .061, .061, .058, .058, .047, wrist)
        add_uv_sphere(*bufs[3], x, y-.249, -.016, .052, .08, .058, hands[wrist])
        add_uv_sphere(*bufs[3], x-side*.042, y-.232, -.049, .026, .044, .023, hands[wrist])
        x, y, _ = world_pos[leg]
        add_uv_sphere(*bufs[0], x, y-.145, .019, .074, .131, .073, leg)
        add_tapered_limb(*bufs[3], x, y-.324, 0, .064, .064, .056, .056, .136, leg)
        add_tapered_limb(*bufs[3], x, y-.102, 0, .079, .079, .078, .078, .024, leg)
        contour(5,feet[leg],[(0,.063,.07,0),(-.037,.074,.095,-.023),
            (-.063,.078,.149,-.061),(-.095,.076,.148,-.06)])
        for k in range(3):
            add_box(*bufs[3],x,y-.39-.009*k,-.086-.018*k,.074,.009,.011,feet[leg])
        add_uv_sphere(*bufs[3], x, y-.46, -.052, .076, .023, .143, feet[leg])
    add_uv_sphere(*bufs[5], 0, 1.558, -.012, .116, .036, .129, 1)
    add_box(*bufs[3], 0, 1.056, -.153, .076, .043, .01, 0)

    bin_data = bytearray()
    buffer_views = []
    accessors = []

    def push_vec3(arr, target=34962, with_minmax=False):
        align4(bin_data)
        off = len(bin_data)
        mn = [min(x[0] for x in arr), min(x[1] for x in arr), min(x[2] for x in arr)] if with_minmax else None
        mx = [max(x[0] for x in arr), max(x[1] for x in arr), max(x[2] for x in arr)] if with_minmax else None
        for x, y, z in arr:
            bin_data.extend(struct.pack("<fff", x, y, z))
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": target})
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

    def push_vec4_f(arr):
        align4(bin_data)
        off = len(bin_data)
        for a, b, c, d in arr:
            bin_data.extend(struct.pack("<ffff", a, b, c, d))
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34962})
        ai = len(accessors)
        accessors.append({"bufferView": bv, "componentType": 5126, "count": len(arr), "type": "VEC4"})
        return ai

    def push_vec4_u16(arr):
        align4(bin_data)
        off = len(bin_data)
        for a, b, c, d in arr:
            bin_data.extend(struct.pack("<HHHH", a, b, c, d))
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off, "target": 34962})
        ai = len(accessors)
        accessors.append({"bufferView": bv, "componentType": 5123, "count": len(arr), "type": "VEC4"})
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

    def push_scalar_f(arr, with_minmax=False):
        align4(bin_data)
        off = len(bin_data)
        for v in arr:
            bin_data.extend(struct.pack("<f", v))
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off})
        acc = {"bufferView": bv, "componentType": 5126, "count": len(arr), "type": "SCALAR"}
        if with_minmax:
            acc["min"], acc["max"] = [min(arr)], [max(arr)]
        ai = len(accessors)
        accessors.append(acc)
        return ai

    def push_quat(arr):
        align4(bin_data)
        off = len(bin_data)
        for q in arr:
            bin_data.extend(struct.pack("<ffff", q[0], q[1], q[2], q[3]))
        bv = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(bin_data) - off})
        ai = len(accessors)
        accessors.append({"bufferView": bv, "componentType": 5126, "count": len(arr), "type": "VEC4"})
        return ai

    prims = []
    for mat_i, (pp, nn, uu, ii, jj, ww) in enumerate(bufs):
        prims.append({
            "attributes": {
                "POSITION": push_vec3(pp, with_minmax=True),
                "NORMAL": push_vec3(nn),
                "TEXCOORD_0": push_vec2(uu),
                "JOINTS_0": push_vec4_u16(jj),
                "WEIGHTS_0": push_vec4_f(ww),
            },
            "indices": push_u16(ii),
            "material": mat_i,
        })

    align4(bin_data)
    ibm_off = len(bin_data)
    for wx, wy, wz in world_pos:
        bin_data.extend(struct.pack("<16f", 1,0,0,0, 0,1,0,0, 0,0,1,0, -wx,-wy,-wz,1))
    ibm_bv = len(buffer_views)
    buffer_views.append({"buffer": 0, "byteOffset": ibm_off, "byteLength": len(bin_data) - ibm_off})
    ibm_acc = len(accessors)
    accessors.append({"bufferView": ibm_bv, "componentType": 5126, "count": len(joints), "type": "MAT4"})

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

    animations = []

    def add_anim(name, times, rot_tracks):
        if name.startswith("PreSnap") or name == "OL_Block":
            rot_tracks[2] = [quat_from_euler_x(.55 if name == "PreSnap_OL" else .26)] * len(times)
        if name == "PreSnap_OL":
            # Stagger the knees and drop one arm toward the turf.
            rot_tracks[1] = [quat_from_euler_x(-1.08),quat_from_euler_x(-1.10)]
            rot_tracks[3] = [quat_from_euler_xyz(1.02,0,-.13)]*2
            rot_tracks[5] = [quat_from_euler_xyz(.54,0,.22)]*2
            rot_tracks[6] = [quat_from_euler_x(1.33)]*2
            rot_tracks[9] = [quat_from_euler_xyz(.45,0,.19)]*2
            rot_tracks[10] = [quat_from_euler_x(-1.28)]*2
        if name == "PreSnap":
            rot_tracks[3] = [quat_from_euler_x(-.09)]*2
            rot_tracks[4] = [quat_from_euler_x(1.03)]*2
            rot_tracks[6] = [quat_from_euler_x(.95)]*2
            rot_tracks[9] = [quat_from_euler_x(-.08)]*2
        if name == "Idle":
            for arm, side in [(3,-1),(5,1)]:
                rot_tracks[arm] = [quat_from_euler_xyz(-.21,0,side*.135)]*3
                rot_tracks[arm+1] = [quat_from_euler_x(.63)]*3
            rot_tracks[7] = [quat_from_euler_x(.26)]*3
            rot_tracks[9] = [quat_from_euler_x(-.08)]*3
            rot_tracks[8] = [quat_from_euler_x(-.29)]*3
        if name == "QB_Throw":
            rot_tracks[3] = [quat_from_euler_x(a) for a in [1.2,1.52,.64,.28]]
            rot_tracks[5] = [quat_from_euler_xyz(*v) for v in [(.85,0,.15),(2.75,-.42,.66),(1.95,.24,.12),(.63,.32,-.48)]]
            rot_tracks[6] = [quat_from_euler_x(a) for a in [1.42,1.06,.18,.36]]
        if name == "Catch":
            for arm, side in [(3,-1),(5,1)]:
                rot_tracks[arm] = [quat_from_euler_xyz(a, side*.39, 0) for a in [1.2,2.04,.6]]
                rot_tracks[arm+1] = [quat_from_euler_x(a) for a in [.4,.18,1.29]]
        # Reset unused joints when blending out of a throw, tackle or sprint.
        for bone in range(len(joints)):
            rot_tracks.setdefault(bone, [quat_from_euler_x(0)] * len(times))
        time_acc = push_scalar_f(times, with_minmax=True)
        samplers, channels = [], []
        for bone_idx, quats in rot_tracks.items():
            q_acc = push_quat(quats)
            s_idx = len(samplers)
            samplers.append({"input": time_acc, "interpolation": "LINEAR", "output": q_acc})
            channels.append({"sampler": s_idx, "target": {"node": bone_idx, "path": "rotation"}})
        heights = {
            "Run": [.89,.925,.91,.96,.89,.925,.91,.96,.89],
            "Run_Carrier": [.89,.925,.91,.96,.89,.925,.91,.96,.89],
            "QB_Dropback": [.92,.95,.92,.95,.92],
            "QB_Set": [.91,.922,.91],
            "StiffArm": [.91,.83,.86,.91],
            "Truck": [.9,.78,.785,.86,.9],
            "Spin": [.9,.835,.82,.855,.9],
            "Salute": [.91,.94,.95,.94,.91],
            "Cut": [.89,.78,.84,.91],
            "Tackle": [.96, .59, .43],
            "Tackle_Fall": [.96, .68, .35],
        }.get(name)
        if heights is None:
            heights = [{"PreSnap": .91, "PreSnap_OL": .79, "OL_Block": .89}.get(name, .96)] * len(times)
        pos = push_vec3([(0, h, 0) for h in heights])
        channels.append({"sampler": len(samplers), "target": {"node": 0, "path": "translation"}})
        samplers.append({"input": time_acc, "interpolation": "LINEAR", "output": pos})
        animations.append({"name": name, "channels": channels, "samplers": samplers})

    # 1. Idle
    add_anim("Idle", [0.0, 0.7, 1.4], {
        1: [quat_from_euler_x(-0.08), quat_from_euler_x(-0.12), quat_from_euler_x(-0.08)],
        3: [quat_from_euler_x(0.18), quat_from_euler_x(0.24), quat_from_euler_x(0.18)],
        5: [quat_from_euler_x(0.18), quat_from_euler_x(0.24), quat_from_euler_x(0.18)],
    })
    # 2. PreSnap (Skill stance)
    add_anim("PreSnap", [0.0, 0.6], {
        1: [quat_from_euler_x(-0.34), quat_from_euler_x(-0.37)],
        7: [quat_from_euler_x(0.42), quat_from_euler_x(0.45)],
        8: [quat_from_euler_x(-0.60), quat_from_euler_x(-0.64)],
        9: [quat_from_euler_x(0.42), quat_from_euler_x(0.45)],
        10: [quat_from_euler_x(-0.60), quat_from_euler_x(-0.64)],
    })
    # 3. PreSnap_OL (Deep 3-point lineman crouch)
    add_anim("PreSnap_OL", [0.0, 0.6], {
        1: [quat_from_euler_x(-0.82), quat_from_euler_x(-0.85)],
        3: [quat_from_euler_x(0.65), quat_from_euler_x(0.68)],
        5: [quat_from_euler_x(0.95), quat_from_euler_x(0.98)],
        7: [quat_from_euler_x(0.85), quat_from_euler_x(0.88)],
        8: [quat_from_euler_x(-1.05), quat_from_euler_x(-1.08)],
        9: [quat_from_euler_x(0.85), quat_from_euler_x(0.88)],
        10: [quat_from_euler_x(-1.05), quat_from_euler_x(-1.08)],
    })
    # 4. PreSnap_QB (Under-center QB ready)
    add_anim("PreSnap_QB", [0.0, 0.5], {
        1: [quat_from_euler_x(-0.42), quat_from_euler_x(-0.45)],
        3: [quat_from_euler_x(0.75), quat_from_euler_x(0.78)],
        5: [quat_from_euler_x(0.75), quat_from_euler_x(0.78)],
        7: [quat_from_euler_x(0.32), quat_from_euler_x(0.35)],
        9: [quat_from_euler_x(0.32), quat_from_euler_x(0.35)],
    })
    # 5. QB_Dropback (Backpedal scanning receivers with ball cradled)
    def bend(*degrees):
        return [quat_from_euler_x(math.radians(v)) for v in degrees]

    for planted in (False, True):
        times = [0,.42,.84] if planted else [0,.13,.26,.39,.52]
        count = len(times)
        add_anim("QB_Set" if planted else "QB_Dropback", times, {
            1: [quat_from_euler_xyz(-.12,-.38,.03)]*count,
            2: [quat_from_euler_xyz(.10,.38+.13*math.sin(i*math.pi/2),0) for i in range(count)],
            3: [quat_from_euler_xyz(.68,-.49,-.12)]*count,
            4: [quat_from_euler_xyz(1.6,-.38,0)]*count,
            5: [quat_from_euler_xyz(.55,.42,.09)]*count,
            6: [quat_from_euler_xyz(1.85,.36,0)]*count,
            7: bend(29,27,29) if planted else bend(-16,12,37,25,-16),
            8: bend(-32,-30,-32) if planted else bend(-12,-37,-45,-25,-12),
            9: bend(4,2,4) if planted else bend(37,25,-16,12,37),
            10:bend(-26,-23,-26) if planted else bend(-45,-25,-12,-37,-45)
        })
    # Carry the ball tight while the off arm braces or balances.
    for truck in (True,False):
        add_anim("Truck" if truck else "Spin", [0,.105,.21,.33,.46], {
            1: bend(-13,-47,-52,-32,-13) if truck else
                [quat_from_euler_xyz(-.29,t,.2) for t in (0,.6,.2,-.46,0)],
            2: bend(9,27,32,20,9) if truck else bend(8,15,12,8,8),
            3: bend(22,88,102,68,19) if truck else bend(29,58,32,-15,20),
            4: bend(74,64,39,59,75),
            5: bend(18,29,32,22,18), 6:bend(109,121,119,116,109),
            7: bend(41,55,16,-19,41),8:bend(-49,-74,-60,-30,-49),
            9: bend(-19,12,54,37,-19),10:bend(-33,-41,-76,-58,-33)
        })
    add_anim("Salute",[0,.31,.69,1.21,1.65],{
        1:bend(-15,-5,7,3,-9),2:bend(10,6,3,0,6),
        3:bend(18,96,163,155,23),4:bend(75,56,16,22,68),
        5:bend(18,24,26,23,18),6:bend(109,112,117,112,109),
        7:bend(33,20,12,13,26),8:bend(-41,-26,-14,-16,-36),
        9:bend(-16,-9,-4,-4,-7),10:bend(-30,-20,-9,-13,-24)
    })
    # 6. Handoff_Give (QB turns & extends ball smoothly to RB!)
    add_anim("Handoff_Give", [0.0, 0.25, 0.55], {
        1: [quat_from_euler_xyz(-0.20, 0.45, 0), quat_from_euler_xyz(-0.28, 0.95, 0), quat_from_euler_xyz(-0.18, 0.65, 0)],
        3: [quat_from_euler_x(0.65), quat_from_euler_x(1.35), quat_from_euler_x(1.15)],
        5: [quat_from_euler_x(0.65), quat_from_euler_x(1.35), quat_from_euler_x(1.15)],
        4: [quat_from_euler_x(0.55), quat_from_euler_x(0.15), quat_from_euler_x(0.25)],
        6: [quat_from_euler_x(0.55), quat_from_euler_x(0.15), quat_from_euler_x(0.25)],
    })
    # 7. Handoff_Take (RB forms pocket & clamps ball through mesh!)
    add_anim("Handoff_Take", [0.0, 0.25, 0.55], {
        1: [quat_from_euler_x(-0.32), quat_from_euler_x(-0.38), quat_from_euler_x(-0.28)],
        3: [quat_from_euler_x(0.95), quat_from_euler_x(1.10), quat_from_euler_x(0.85)],
        5: [quat_from_euler_x(0.65), quat_from_euler_x(0.85), quat_from_euler_x(0.95)],
        7: [quat_from_euler_x(0.65), quat_from_euler_x(-0.55), quat_from_euler_x(0.75)],
        9: [quat_from_euler_x(-0.55), quat_from_euler_x(0.65), quat_from_euler_x(-0.60)],
    })
    # Alternating contact, loading, toe-off and recovery with counter-rotation.
    def stride(angles, offset=0):
        return [quat_from_euler_x(angles[(i+offset) % 8]) for i in range(9)]

    for carrying in [False, True]:
        thigh = [.56, .21, -.32, -.61, -.43, .12, .91, 1.02]
        knee = [-.23, -.47, -.39, -.74, -1.32, -1.64, -1.26, -.76]
        swing = [-.68, -.39, .12, .51, .67, .41, -.02, -.5]
        tracks = {
            1: [quat_from_euler_xyz(-.23, .19*math.cos(i*math.pi/4), .045*math.sin(i*math.pi/4)) for i in range(9)],
            2: [quat_from_euler_xyz(.17,-.16*math.cos(i*math.pi/4),0) for i in range(9)],
            7: stride(thigh), 8: stride(knee), 9: stride(thigh,4), 10: stride(knee,4),
            3: stride(swing), 4: [quat_from_euler_x(1.36)]*9,
            5: stride(swing,4), 6: [quat_from_euler_x(1.36)]*9,
        }
        if carrying:
            tracks[5] = [quat_from_euler_xyz(.31,0,.045)]*9
            tracks[6] = [quat_from_euler_xyz(1.93,.38,0)]*9
        ankle = [-.28,.24,.38,.26,.08,-.16,-.08,-.23]
        tracks[feet[8]] = stride(ankle)
        tracks[feet[10]] = stride(ankle,4)
        add_anim("Run_Carrier" if carrying else "Run", [i*.071 for i in range(9)], tracks)
        jog = dict(tracks)
        for bone,angles,phase in [(7,thigh,0),(9,thigh,4),(8,knee,0),(10,knee,4),(feet[8],ankle,0),(feet[10],ankle,4)]:
            jog[bone] = stride([a*.64 for a in angles],phase)
        jog[3] = stride([a*.52 for a in swing])
        if not carrying: jog[5] = stride([a*.52 for a in swing],4)
        add_anim("Jog_Carrier" if carrying else "Jog",[i*.083 for i in range(9)],jog)
    add_anim("StiffArm",[0,.12,.26,.46],{
        1:bend(-13,-26,-24,-13),
        3:[quat_from_euler_xyz(x,0,z) for x,z in [(.35,-.1),(1.17,-1.05),(1.29,-1.2),(.27,-.15)]],
        4:bend(86,28,7,75),5:bend(18,24,27,18),6:bend(109,122,119,109),
        7:bend(43,14,-15,43),8:bend(-49,-59,-35,-49),9:bend(-19,54,23,-19),10:bend(-33,-66,-59,-33)
    })
    add_anim("Cut", [0.,.09,.22,.38], {
        1: [quat_from_euler_xyz(-.31,twist,lean) for twist,lean in [(0,0),(.32,.32),(-.19,-.22),(0,0)]],
        3: [quat_from_euler_xyz(.04,0,a) for a in [-.16,-1.22,-.74,-.18]],
        5: [quat_from_euler_x(.31)]*4, 6:[quat_from_euler_x(1.93)]*4,
        7: [quat_from_euler_xyz(.48,0,a) for a in [-.12,-.58,-.24,0]],
        8: [quat_from_euler_x(a) for a in [-.52,-.91,-1.15,-.52]],
        9: [quat_from_euler_x(a) for a in [.1,.78,.35,-.58]],
        10:[quat_from_euler_x(a) for a in [-.43,-1.36,-.49,-.54]],
    })
    # 10. QB_Throw
    add_anim("QB_Throw", [0.0, 0.14, 0.30, 0.52], {
        1: [quat_from_euler_xyz(0, 0.40, 0), quat_from_euler_xyz(-0.12, 0.65, 0), quat_from_euler_xyz(-0.30, -0.55, 0), quat_from_euler_xyz(-0.10, 0, 0)],
        5: [quat_from_euler_x(0.9), quat_from_euler_x(2.55), quat_from_euler_x(1.62), quat_from_euler_x(0.25)],
        6: [quat_from_euler_x(1.3), quat_from_euler_x(1.45), quat_from_euler_x(0.25), quat_from_euler_x(0.8)],
    })
    # 11. Catch
    add_anim("Catch", [0.0, 0.18, 0.44], {
        1: [quat_from_euler_x(-0.10), quat_from_euler_x(0.15), quat_from_euler_x(-0.20)],
        3: [quat_from_euler_x(1.85), quat_from_euler_x(2.35), quat_from_euler_x(0.95)],
        5: [quat_from_euler_x(1.85), quat_from_euler_x(2.35), quat_from_euler_x(0.95)],
    })
    # 12. OL_Block (Punching trench battle)
    add_anim("OL_Block", [0.0, 0.25, 0.50], {
        1: [quat_from_euler_x(-0.38), quat_from_euler_x(-0.44), quat_from_euler_x(-0.38)],
        3: [quat_from_euler_x(1.10), quat_from_euler_x(1.45), quat_from_euler_x(1.10)],
        5: [quat_from_euler_x(1.10), quat_from_euler_x(1.45), quat_from_euler_x(1.10)],
        4: bend(58,23,58), 6: bend(52,18,52),
        7: [quat_from_euler_x(0.50), quat_from_euler_x(0.56), quat_from_euler_x(0.50)],
        8: [quat_from_euler_x(-0.68), quat_from_euler_x(-0.74), quat_from_euler_x(-0.68)],
        9: [quat_from_euler_x(0.50), quat_from_euler_x(0.56), quat_from_euler_x(0.50)],
        10: [quat_from_euler_x(-0.68), quat_from_euler_x(-0.74), quat_from_euler_x(-0.68)],
    })
    # 13. Tackle (Dive lunge)
    add_anim("Tackle", [0.0, 0.18, 0.45], {
        0: [quat_from_euler_x(0.0), quat_from_euler_x(-1.12), quat_from_euler_x(-1.32)],
        3: [quat_from_euler_x(0.6), quat_from_euler_x(1.65), quat_from_euler_x(1.30)],
        5: [quat_from_euler_x(0.6), quat_from_euler_x(1.65), quat_from_euler_x(1.30)],
    })
    # 14. Tackle_Fall (Carrier knocked to turf)
    add_anim("Tackle_Fall", [0.0, 0.22, 0.50], {
        0: [quat_from_euler_x(0.0), quat_from_euler_x(0.95), quat_from_euler_x(1.42)],
        3: [quat_from_euler_x(0.5), quat_from_euler_x(1.2), quat_from_euler_x(0.8)],
        5: [quat_from_euler_x(0.6), quat_from_euler_x(1.1), quat_from_euler_x(0.9)],
    })
    # 15. Kick
    add_anim("Kick", [0.0, 0.18, 0.36, 0.6], {
        9: [quat_from_euler_x(-0.55), quat_from_euler_x(1.35), quat_from_euler_x(1.55), quat_from_euler_x(0.1)],
        10: [quat_from_euler_x(-0.8), quat_from_euler_x(-0.1), quat_from_euler_x(0.0), quat_from_euler_x(-0.2)],
    })

    gltf = {
        "asset": {"version": "2.0", "generator": "GridironClassic Rig Builder v3"},
        "scene": 0,
        "scenes": [{"nodes": [root_node_idx]}],
        "nodes": nodes,
        "meshes": [{"name": "PlayerRigMesh", "primitives": prims}],
        "skins": [{"inverseBindMatrices": ibm_acc, "joints": list(range(len(joints))), "skeleton": 0}],
        "materials": [
            {"name": "JerseyPrimary",      "pbrMetallicRoughness": {"baseColorFactor": [0.85, 0.12, 0.18, 1.0], "metallicFactor": 0.12, "roughnessFactor": 0.58}},
            {"name": "GearHelmetPants",    "pbrMetallicRoughness": {"baseColorFactor": [0.92, 0.92, 0.94, 1.0], "metallicFactor": 0.42, "roughnessFactor": 0.28}},
            {"name": "SkinTone",           "pbrMetallicRoughness": {"baseColorFactor": [0.56, 0.36, 0.24, 1.0], "metallicFactor": 0.02, "roughnessFactor": 0.72}},
            {"name": "FacemaskAndGloves",  "pbrMetallicRoughness": {"baseColorFactor": [0.78, 0.82, 0.88, 1.0], "metallicFactor": 0.65, "roughnessFactor": 0.32}},
            {"name": "Pants", "pbrMetallicRoughness": {"baseColorFactor": [0.89,0.9,0.92,1], "roughnessFactor": .78}},
            {"name": "VisorAndShoes", "pbrMetallicRoughness": {"baseColorFactor": [.015,.02,.027,1], "roughnessFactor": .32}},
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
    print(f"Built rigged 3D player v3: {path} ({os.path.getsize(path)} bytes, 6 materials, {len(animations)} animations)")


def build_stadium_glb():
    p0, n0, uv0, i0, j0, w0 = [], [], [], [], [], []
    p1, n1, uv1, i1, j1, w1 = [], [], [], [], [], []
    p2, n2, uv2, i2, j2, w2 = [], [], [], [], [], []

    # Stepped lower bowl with open sidelines and separate fascia.
    for side in (-1, 1):
        for row in range(22):
            height = 1.6 + row*.5
            add_box(p0,n0,uv0,i0,j0,w0, side*(34+row*.84), height/2, 0, .86,height,132,0)
            add_box(p0,n0,uv0,i0,j0,w0, 0,height/2,side*(66.4+row*.84), 68+row*1.68,height,.86,0)
        for row in [0,11,21]:
            height = 1.6 + row*.5
            add_box(p2,n2,uv2,i2,j2,w2, side*(33.46+row*.84),height-.15,0,.16,.22,132,0)
            add_box(p2,n2,uv2,i2,j2,w2, 0,height-.15,side*(65.86+row*.84),68+row*1.68,.22,.16,0)

    for gz in (-60.0, 60.0):
        sign = 1.0 if gz > 0 else -1.0
        add_box(p1, n1, uv1, i1, j1, w1, 0.0, 1.6, gz + sign * 1.2, 0.25, 3.2, 0.25, 0)
        add_box(p1, n1, uv1, i1, j1, w1, 0.0, 3.1, gz + sign * 0.6, 0.22, 0.22, 1.4, 0)
        add_box(p1, n1, uv1, i1, j1, w1, 0.0, 3.1, gz, 6.16, 0.22, 0.22, 0)
        add_box(p1, n1, uv1, i1, j1, w1, -3.08, 7.8, gz, 0.16, 9.4, 0.16, 0)
        add_box(p1, n1, uv1, i1, j1, w1, 3.08, 7.8, gz, 0.16, 9.4, 0.16, 0)

    for sx in (-54.0, 54.0):
        for sz in (-48.0, 48.0):
            add_box(p0, n0, uv0, i0, j0, w0, sx, 17.0, sz, 1.6, 34.0, 1.6, 0)
            add_box(p2, n2, uv2, i2, j2, w2, sx, 34.0, sz, 10.0, 3.6, 2.0, 0)
    add_box(p0, n0, uv0, i0, j0, w0, 0.0, 21.0, -78.0, 34.0, 13.0, 2.0, 0)
    add_box(p2, n2, uv2, i2, j2, w2, 0.0, 21.0, -76.8, 30.0, 10.0, 0.4, 0)

    bin_data = bytearray()
    buffer_views, accessors = [], []

    def push_vec3(arr, with_minmax=False):
        align4(bin_data)
        off = len(bin_data)
        mn = [min(x[0] for x in arr), min(x[1] for x in arr), min(x[2] for x in arr)] if with_minmax else None
        mx = [max(x[0] for x in arr), max(x[1] for x in arr), max(x[2] for x in arr)] if with_minmax else None
        for x, y, z in arr:
            bin_data.extend(struct.pack("<fff", x, y, z))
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
    # The player now comes from build_player_model.mjs; running the old builder would overwrite it.
    build_stadium_glb()
