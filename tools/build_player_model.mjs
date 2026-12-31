// Sculpts and animates the football player used by the Godot game.
//   node tools/build_player_model.mjs
// The body is a set of signed distance fields meshed with surface nets, so muscles, pads and
// cloth blend into each other. It is modelled with the arms held 35 degrees out, which keeps
// the shoulders clean overhead, and skinned to a rest pose with the arms hanging down.
// Faces -Z. Surfaces: 0 jersey, 1 helmet, 2 skin, 3 gear (vertex coloured), 4 pants, 5 socks.
// COLOR carries baked occlusion. The kit shader stripes on UV.x (metres from a seam) where UV.y > 0.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { CLIPS } from "./player_clips.mjs";

const OUT = path.join(path.dirname(fileURLToPath(import.meta.url)), "../godot/GridironClassic/assets/models/player_rigged.glb");
const { sin, cos, sqrt, abs, min, max, PI, hypot, atan2 } = Math;
const clamp = (v, a, b) => min(b, max(a, v));

// ---------- Skeleton ----------
export const BONES = [
  ["Root", null, [0, .93, 0]], ["Pelvis", "Root", [0, .93, 0]], ["Spine", "Pelvis", [0, 1.06, 0]],
  ["Chest", "Spine", [0, 1.25, 0]], ["Neck", "Chest", [0, 1.5, .005]], ["Head", "Neck", [0, 1.59, -.005]],
];
for (const [L, s] of [["L", -1], ["R", 1]]) BONES.push(
  ["Clavicle" + L, "Chest", [.05 * s, 1.45, 0]], ["Arm" + L, "Clavicle" + L, [.215 * s, 1.44, .005]],
  ["Forearm" + L, "Arm" + L, [.215 * s, 1.15, .005]], ["Hand" + L, "Forearm" + L, [.215 * s, .895, .005]],
  ["Thigh" + L, "Pelvis", [.1 * s, .9, 0]], ["Shin" + L, "Thigh" + L, [.1 * s, .48, 0]],
  ["Foot" + L, "Shin" + L, [.1 * s, .09, .015]], ["Toe" + L, "Foot" + L, [.1 * s, .035, -.11]]);
const ID = Object.fromEntries(BONES.map((b, i) => [b[0], i]));
const parentOf = BONES.map(b => b[1] === null ? -1 : ID[b[1]]);
const local = BONES.map((b, i) => parentOf[i] < 0 ? b[2] : b[2].map((v, k) => v - BONES[parentOf[i]][2][k]));

const SPREAD = 35 * PI / 180, SC = cos(SPREAD), SS = sin(SPREAD);
const SH = [.215, 1.44, .005];
// Points below are given for the right side with the arm hanging, then swung into the bind pose.
const swing = p => { const x = p[0] - SH[0], y = p[1] - SH[1]; return [SH[0] + x * SC - y * SS, SH[1] + x * SS + y * SC, p[2]]; };
const unswing = (x, y, z) => { x -= SH[0]; y -= SH[1]; return [SH[0] + x * SC + y * SS, SH[1] - x * SS + y * SC, z]; };

// ---------- Distance fields ----------
const ell = (x, y, z, c, r) => {
  const a = (x - c[0]) / r[0], b = (y - c[1]) / r[1], d = (z - c[2]) / r[2];
  const k0 = hypot(a, b, d), k1 = hypot(a / r[0], b / r[1], d / r[2]);
  return k1 < 1e-9 ? -min(...r) : k0 * (k0 - 1) / k1;
};
const cone = (x, y, z, a, b, ra, rb) => {
  const dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2];
  const t = clamp(((x - a[0]) * dx + (y - a[1]) * dy + (z - a[2]) * dz) / (dx * dx + dy * dy + dz * dz), 0, 1);
  return hypot(x - a[0] - dx * t, y - a[1] - dy * t, z - a[2] - dz * t) - (ra + (rb - ra) * t);
};
const U = (k, ...d) => d.reduce((a, b) => { const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k * .25; });
const cut = (d, plane, k = .008) => -U(k, -d, -plane); // Rounded intersection.
const bump = (v, c, w) => Math.exp(-(((v - c) / w) ** 2));

function torso(x, y, z) {
  return U(.07,
    ell(x, y, z, [0, 1.33, .004], [.186, .2, .126]),
    ell(x, y, z, [0, 1.13, -.004], [.157, .2, .112]),
    ell(x, y, z, [0, .99, 0], [.153, .1, .108]));
}
function jersey(x, y, z) {
  x = abs(x);
  // Shoulder pads: an arched cap, a chest plate and a back plate under the cloth.
  const pads = U(.045,
    ell(x, y, z, [.178, 1.48, .004], [.136, .068, .118]),
    ell(x, y, z, [.082, 1.405, -.066], [.108, .105, .066]),
    ell(x, y, z, [.085, 1.42, .07], [.115, .115, .064]));
  let d = U(.05, torso(x, y, z), pads);
  const [ax, ay, az] = unswing(x, y, z);
  const sleeve = cone(ax, ay, az, [.215, 1.45, .005], [.219, 1.27, .003], .087, .076);
  d = U(.045, d, cut(sleeve, 1.292 - ay, .012));
  // Cloth pulls into folds at the tuck, across the ribs and under the arm.
  d += .0042 * sin(74 * y + 17 * x + 9 * sin(11 * z)) * bump(y, 1.07, .075);
  d += .0032 * sin(46 * (y - .7 * x) + 13 * z) * bump(y, 1.22, .08) * clamp((x - .05) * 9, 0, 1);
  d += .0028 * sin(95 * ay + 21 * az) * clamp((x - .22) * 14, 0, 1);
  d = cut(d, 1.0 - y);
  return cut(d, -(hypot(x * .92, (z + .012)) - .077 - max(0, y - 1.5) * .25) * (y > 1.4 ? 1 : 0) - (y > 1.4 ? 0 : 1), .012);
}
function pants(x, y, z) {
  x = abs(x);
  const hip = U(.05, ell(x, y, z, [0, .95, .004], [.158, .1, .114]), ell(x, y, z, [.075, .905, .058], [.088, .098, .082]));
  const thigh = U(.05,
    cone(x, y, z, [.102, .87, 0], [.1, .47, 0], .095, .061),
    ell(x, y, z, [.108, .73, -.03], [.076, .155, .07]),
    ell(x, y, z, [.1, .7, .034], [.066, .14, .06]));
  let d = U(.04, hip, thigh);
  d = U(.025, d, ell(x, y, z, [.112, .7, -.082], [.04, .075, .022]), ell(x, y, z, [.1, .472, -.045], [.043, .056, .024]));
  d += .0034 * sin(88 * y + 20 * x) * bump(y, .855, .045) * clamp(-z * 12, 0, 1);
  d += .0034 * sin(110 * y) * bump(y, .5, .06) * clamp(z * 18, 0, 1);
  return cut(cut(d, y - 1.03), .4 - y, .01);
}
function socks(x, y, z) {
  x = abs(x);
  const d = U(.035, cone(x, y, z, [.1, .45, 0], [.1, .1, .014], .05, .034), ell(x, y, z, [.103, .325, .026], [.049, .1, .049]));
  return cut(cut(d, y - .425), .1 - y);
}
function skin(x, y, z) {
  x = abs(x);
  const [ax, ay, az] = unswing(x, y, z);
  const arm = U(.03,
    cone(ax, ay, az, [.215, 1.42, .005], [.215, 1.15, .005], .061, .046),
    ell(ax, ay, az, [.213, 1.265, -.018], [.048, .08, .044]),
    ell(ax, ay, az, [.219, 1.285, .028], [.047, .085, .041]),
    cone(ax, ay, az, [.215, 1.15, .005], [.215, .9, .003], .045, .029),
    ell(ax, ay, az, [.221, 1.09, -.004], [.049, .08, .046]));
  const neck = U(.04, cone(x, y, z, [0, 1.44, .012], [0, 1.64, -.004], .066, .057), cone(x, y, z, [.12, 1.47, .02], [.02, 1.56, .02], .03, .035));
  const face = U(.02,
    ell(x, y, z, [0, 1.705, -.012], [.076, .105, .092]), ell(x, y, z, [0, 1.632, -.062], [.045, .034, .042]),
    ell(x, y, z, [0, 1.69, -.112], [.012, .022, .018]), ell(x, y, z, [.034, 1.692, -.082], [.022, .018, .018]));
  return min(cut(cut(arm, ay - 1.34), .925 - ay), U(.03, neck, face));
}
function helmet(x, y, z) {
  x = abs(x);
  let d = U(.05, ell(x, y, z, [0, 1.752, .012], [.124, .13, .153]), ell(x, y, z, [.05, 1.675, -.004], [.07, .082, .112]));
  d = cut(d, 1.612 + z * .12 - y, .015);
  // Face opening, then hollow it out.
  const open = max(z + .052 + (y - 1.7) * .1, y - 1.768 + (z + .1) * .15, -(z + .4));
  d = cut(d, -open, .014);
  return cut(d, -(U(.05, ell(x, y, z, [0, 1.752, .012], [.106, .112, .135]), ell(x, y, z, [.04, 1.66, -.004], [.066, .095, .097]))), .006);
}
function glove(x, y, z) {
  const p = unswing(abs(x), y, z), a = p[0] - .215, b = p[1] - .895, c = p[2] - .003;
  let d = U(.022, ell(a, b, c, [0, -.045, 0], [.021, .055, .042]), cone(a, b, c, [0, .035, 0], [0, -.01, 0], .031, .028));
  for (const f of [-.029, -.0095, .0105, .029]) {
    const len = f > .02 ? .82 : 1;
    d = U(.011, d, U(.006, cone(a, b, c, [0, -.08, f], [-.012, -.08 - .043 * len, f * 1.12], .0118, .0108),
      cone(a, b, c, [-.012, -.08 - .043 * len, f * 1.12], [-.036, -.08 - .07 * len, f * 1.08], .0108, .009)));
  }
  d = U(.014, d, cone(a, b, c, [-.004, -.022, -.032], [-.02, -.062, -.058], .0145, .0125), cone(a, b, c, [-.02, -.062, -.058], [-.032, -.09, -.06], .0125, .0105));
  return cut(d, b - .045);
}
function shoe(x, y, z) {
  x = abs(x);
  const o = .1 - z * .06 - .0; // Slight toe-out.
  let d = U(.035, ell(x, y, z, [o, .047, .03], [.036, .045, .05]), ell(x, y, z, [o + .003, .036, -.095], [.045, .036, .092]),
    cone(x, y, z, [o, .055, -.03], [o, .05, -.02], .041, .041), cone(x, y, z, [.1, .13, .014], [.1, .07, .018], .038, .038));
  return cut(cut(d, y - .135), .004 - y, .006);
}
const belt = (x, y, z) => cut(cut(min(jersey(x, y, z), pants(x, y, z)) - .007, y - 1.036, .006), 1.004 - y, .006);
const tape = (x, y, z) => { const p = unswing(abs(x), y, z); return cut(cut(cone(...p, [.215, 1.0, .004], [.215, .9, .003], .0375, .0335), p[1] - .975, .005), .925 - p[1], .005); };
const band = (x, y, z) => { const p = unswing(abs(x), y, z); return cut(cut(cone(...p, [.215, 1.2, .004], [.215, 1.1, .003], .053, .054), p[1] - 1.105, .004), 1.082 - p[1], .004); };
const chin = (x, y, z) => ell(x, y, z, [0, 1.624, -.098], [.036, .024, .02]);
const ALL = (x, y, z) => min(jersey(x, y, z), pants(x, y, z), socks(x, y, z), skin(x, y, z), helmet(x, y, z), glove(x, y, z), shoe(x, y, z));

// ---------- Meshing ----------
const grad = (f, x, y, z, h) => {
  const g = [f(x + h, y, z) - f(x - h, y, z), f(x, y + h, z) - f(x, y - h, z), f(x, y, z + h) - f(x, y, z - h)];
  const l = hypot(...g) || 1; return [g[0] / l, g[1] / l, g[2] / l];
};
function surfaceNet(f, lo, hi, step) {
  const n = lo.map((v, i) => Math.ceil((hi[i] - v) / step) + 1);
  const at = (i, j, k) => i + n[0] * (j + n[1] * k);
  const val = new Float32Array(n[0] * n[1] * n[2]);
  for (let k = 0; k < n[2]; k++) for (let j = 0; j < n[1]; j++) for (let i = 0; i < n[0]; i++)
    val[at(i, j, k)] = f(lo[0] + i * step, lo[1] + j * step, lo[2] + k * step);
  const cell = new Int32Array(val.length).fill(-1), pos = [], tri = [];
  for (let k = 0; k < n[2] - 1; k++) for (let j = 0; j < n[1] - 1; j++) for (let i = 0; i < n[0] - 1; i++) {
    let sx = 0, sy = 0, sz = 0, c = 0;
    for (let e = 0; e < 12; e++) {
      const axis = e >> 2, u = e & 1, v = (e >> 1) & 1;
      const a = [0, 0, 0]; a[(axis + 1) % 3] = u; a[(axis + 2) % 3] = v;
      const b = [...a]; b[axis] = 1;
      const va = val[at(i + a[0], j + a[1], k + a[2])], vb = val[at(i + b[0], j + b[1], k + b[2])];
      if ((va < 0) === (vb < 0)) continue;
      const t = va / (va - vb);
      sx += a[0] + (b[0] - a[0]) * t; sy += a[1] + (b[1] - a[1]) * t; sz += a[2] + (b[2] - a[2]) * t; c++;
    }
    if (!c) continue;
    cell[at(i, j, k)] = pos.length;
    let p = [lo[0] + (i + sx / c) * step, lo[1] + (j + sy / c) * step, lo[2] + (k + sz / c) * step];
    for (let r = 0; r < 3; r++) { // Settle onto the true surface.
      const g = grad(f, ...p, step * .25), d = clamp(f(...p), -step * .3, step * .3);
      p = p.map((q, m) => q - g[m] * d);
    }
    pos.push(p);
  }
  for (let k = 1; k < n[2] - 1; k++) for (let j = 1; j < n[1] - 1; j++) for (let i = 1; i < n[0] - 1; i++) for (let axis = 0; axis < 3; axis++) {
    const o = [i, j, k], q = [...o]; q[axis]++;
    const a = val[at(...o)] < 0, b = val[at(...q)] < 0;
    if (a === b) continue;
    const u = [0, 0, 0], v = [0, 0, 0]; u[(axis + 1) % 3] = 1; v[(axis + 2) % 3] = 1;
    const c = (m, w) => cell[at(i - u[0] * m - v[0] * w, j - u[1] * m - v[1] * w, k - u[2] * m - v[2] * w)];
    const r = [c(0, 0), c(1, 0), c(1, 1), c(0, 1)];
    if (r.includes(-1)) continue;
    if (!a) r.reverse();
    const d02 = hypot(...pos[r[0]].map((s, m) => s - pos[r[2]][m])), d13 = hypot(...pos[r[1]].map((s, m) => s - pos[r[3]][m]));
    if (d02 < d13) tri.push(r[0], r[1], r[2], r[0], r[2], r[3]); else tri.push(r[1], r[2], r[3], r[1], r[3], r[0]);
  }
  return { pos, tri };
}

// ---------- Skin weights ----------
const seg = {};
const both = (name, a, b) => { seg[name + "R"] = [a, b]; seg[name + "L"] = [a, b].map(p => [-p[0], p[1], p[2]]); };
seg.Pelvis = [[-.06, .95, 0], [.06, .95, 0]]; seg.Spine = [[0, 1.05, 0], [0, 1.2, 0]]; seg.Chest = [[0, 1.27, 0], [0, 1.45, 0]];
seg.Neck = [[0, 1.5, .01], [0, 1.57, 0]]; seg.Head = [[0, 1.62, 0], [0, 1.8, 0]];
both("Clavicle", [.08, 1.46, 0], [.17, 1.46, 0]);
both("Arm", swing([.215, 1.4, .005]), swing([.215, 1.17, .005])); both("Forearm", swing([.215, 1.13, .005]), swing([.215, .92, .005]));
both("Hand", swing([.215, .88, 0]), swing([.2, .77, 0])); both("Thigh", [.1, .85, 0], [.1, .51, 0]);
both("Shin", [.1, .45, 0], [.1, .13, .01]); both("Foot", [.1, .06, .03], [.1, .04, -.09]); both("Toe", [.1, .03, -.13], [.1, .03, -.17]);
function weigh(p, names) {
  const side = p[0] < 0 ? "L" : "R";
  const w = names.map(n => {
    const key = seg[n] ? n : n + side, [a, b] = seg[key];
    return [ID[key], 1 / (max(.004, cone(...p, a, b, 0, 0)) ** 4)];
  }).sort((a, b) => b[1] - a[1]).slice(0, 4);
  const t = w.reduce((s, q) => s + q[1], 0);
  while (w.length < 4) w.push([0, 0]);
  return [w.map(q => q[0]), w.map(q => q[1] / t)];
}

// ---------- Assembly ----------
const surfaces = Array.from({ length: 6 }, () => ({ pos: [], nor: [], uv: [], col: [], jnt: [], wgt: [], idx: [] }));
function occlusion(p, n) {
  let o = 0;
  for (const [h, w] of [[.012, 1], [.03, .8], [.065, .55], [.12, .32]]) o += w * max(0, h - ALL(p[0] + n[0] * h, p[1] + n[1] * h, p[2] + n[2] * h)) / h;
  return clamp(1 - o * .4, .28, 1) * (.88 + .12 * n[1]);
}
function sculpt(surface, f, lo, hi, step, bones, { color = () => [1, 1, 1], stripe = () => 9, seam = () => 1, mirror = true, detail = .3 } = {}) {
  const { pos, tri } = surfaceNet(f, lo, hi, step);
  for (const s of mirror ? [1, -1] : [1]) {
    const out = surfaces[surface], base = out.pos.length;
    for (const q of pos) {
      const p = [q[0] * s, q[1], q[2]], n = grad(f, ...p, step * detail);
      const [j, w] = weigh(p, bones), ao = occlusion(p, n);
      out.pos.push(p); out.nor.push(n); out.uv.push([stripe(...p), seam(...p)]);
      out.col.push([...color(...p, n).map(c => c * ao), 1]); out.jnt.push(j); out.wgt.push(w);
    }
    for (let i = 0; i < tri.length; i += 3) out.idx.push(base + tri[i], base + tri[i + (s > 0 ? 1 : 2)], base + tri[i + (s > 0 ? 2 : 1)]);
  }
}
function tube(points, r, color, sides = 6) {
  const out = surfaces[3], base = out.pos.length;
  points.forEach((p, i) => {
    const a = points[max(0, i - 1)], b = points[min(points.length - 1, i + 1)];
    const t = b.map((v, k) => v - a[k]), l = hypot(...t); t.forEach((v, k) => t[k] = v / l);
    let u = abs(t[1]) > .9 ? [1, 0, 0] : [0, 1, 0];
    const cross = (m, n) => [m[1] * n[2] - m[2] * n[1], m[2] * n[0] - m[0] * n[2], m[0] * n[1] - m[1] * n[0]];
    const v = cross(t, u), vl = hypot(...v); v.forEach((q, k) => v[k] = q / vl); u = cross(v, t);
    for (let k = 0; k < sides; k++) {
      const c = cos(k / sides * 2 * PI), s = sin(k / sides * 2 * PI), n = [0, 1, 2].map(m => u[m] * c + v[m] * s);
      out.pos.push(p.map((q, m) => q + n[m] * r)); out.nor.push(n); out.uv.push([9, 0]); out.col.push([...color, 1]);
      out.jnt.push([ID.Head, 0, 0, 0]); out.wgt.push([1, 0, 0, 0]);
      if (i) { const A = base + (i - 1) * sides + k, B = base + (i - 1) * sides + (k + 1) % sides; out.idx.push(A, A + sides, B, B, A + sides, B + sides); }
    }
  });
}
const TORSO = ["Pelvis", "Spine", "Chest", "Neck", "Clavicle", "Arm"];
sculpt(0, jersey, [-.46, .97, -.2], [.46, 1.6, .2], .0185, TORSO, { mirror: false, stripe: (x, y, z) => { const a = unswing(abs(x), y, z); return a[1] - 1.292; }, seam: (x, y, z) => unswing(abs(x), y, z)[0] - .125 });
sculpt(4, pants, [-.24, .37, -.17], [.24, 1.06, .2], .0185, ["Pelvis", "Spine", "Thigh", "Shin"], { mirror: false, stripe: (x, y, z) => z - .002, seam: x => abs(x) - .1 });
sculpt(5, socks, [0, .08, -.09], [.2, .45, .11], .0165, ["Shin", "Foot", "Thigh"], { stripe: (x, y) => .42 - y });
sculpt(2, skin, [.1, .85, -.1], [.56, 1.42, .11], .0155, ["Arm", "Forearm", "Hand"]);
sculpt(2, (x, y, z) => max(skin(x, y, z), abs(x) - .11, 1.47 - y), [-.13, 1.44, -.15], [.13, 1.84, .1], .0145, ["Chest", "Neck", "Head"], { mirror: false, color: (x, y, z) => {
  const eye = hypot(abs(x) - .031, y - 1.712) < .012 && z < -.07; return eye ? [.12, .1, .1] : [1, 1, 1]; } });
sculpt(1, helmet, [-.16, 1.58, -.18], [.16, 1.91, .2], .0145, ["Head"], { mirror: false, stripe: x => x });
const WHITE = [.93, .93, .94], BLACK = [.05, .05, .06], STEEL = [.5, .52, .56];
sculpt(3, glove, [.3, .7, -.1], [.7, 1.1, .08], .0105, ["Hand", "Forearm"], { color: (x, y, z) => { const p = unswing(abs(x), y, z); return p[0] < .2 ? BLACK : WHITE; } });
sculpt(3, shoe, [.02, -.01, -.21], [.2, .16, .11], .015, ["Foot", "Toe", "Shin"], { color: (x, y) => y < .016 ? WHITE : BLACK });
sculpt(3, belt, [-.2, .985, -.15], [.2, 1.05, .16], .0125, ["Pelvis", "Spine"], { mirror: false, color: (x, y, z) => abs(x) < .025 && z < 0 ? STEEL : BLACK });
sculpt(3, tape, [.3, .9, -.06], [.52, 1.16, .07], .011, ["Forearm", "Hand"], { color: () => WHITE });
sculpt(3, band, [.3, 1.08, -.07], [.5, 1.26, .08], .011, ["Forearm", "Arm"], { color: () => WHITE });
sculpt(3, chin, [-.05, 1.59, -.13], [.05, 1.66, -.06], .0105, ["Head"], { mirror: false, color: () => WHITE });
// Facemask: bars bowed around the chin, tied together by two uprights.
const bow = (y, front, wide, back) => Array.from({ length: 13 }, (_, i) => { const a = (i / 12 - .5) * PI; return [sin(a) * wide, y + .012 * (1 - cos(a)), back - (back + front) * cos(a) ** .8]; });
for (const [y, f] of [[1.768, .163], [1.682, .196], [1.65, .192], [1.618, .172]]) tube(bow(y, f, .118, -.045), .0066, WHITE);
for (const s of [-1, 1]) {
  tube([[.034 * s, 1.69, -.186], [.033 * s, 1.655, -.185], [.031 * s, 1.622, -.166]], .006, WHITE);
  tube([[.1 * s, 1.77, -.098], [.107 * s, 1.72, -.112], [.105 * s, 1.67, -.115], [.09 * s, 1.625, -.112]], .006, WHITE);
  tube([[.116 * s, 1.69, -.03], [.092 * s, 1.655, -.072], [.03 * s, 1.63, -.112]], .007, WHITE);
}

// ---------- Animation ----------
const qx = ([x, y, z]) => { // Rotate about X, then Y, then Z in the parent's frame.
  const [a, b, c] = [x, y, z].map(v => v * PI / 360), [X, Y, Z] = [sin(a), sin(b), sin(c)], [p, q, r] = [cos(a), cos(b), cos(c)];
  return [X * q * r - p * Y * Z, p * Y * r + X * q * Z, p * q * Z - X * Y * r, p * q * r + X * Y * Z];
};
const qmul = (a, b) => [a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1], a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0], a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3], a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]];
const turn = (q, v) => { const u = qmul(qmul(q, [...v, 0]), [-q[0], -q[1], -q[2], q[3]]); return [u[0], u[1], u[2]]; };
// Everything that can rest on the turf: offset from a joint, and flesh radius.
const CONTACT = [["Head", [0, .15, 0], .14], ["Pelvis", [0, 0, .02], .125], ["Chest", [0, .1, 0], .135], ["Spine", [0, 0, 0], .115]];
for (const L of ["L", "R"]) CONTACT.push(["Foot" + L, [0, -.065, .045], .025], ["Toe" + L, [0, -.01, -.05], .025], ["Shin" + L, [0, 0, -.01], .058],
  ["Arm" + L, [0, 0, 0], .085], ["Forearm" + L, [0, 0, 0], .045], ["Hand" + L, [0, -.06, 0], .03]);
function lowest(rot) {
  const q = [], p = [];
  BONES.forEach((b, i) => {
    if (parentOf[i] < 0) { q[i] = rot[i]; p[i] = [0, 0, 0]; return; }
    const o = turn(q[parentOf[i]], local[i]); p[i] = p[parentOf[i]].map((v, k) => v + o[k]); q[i] = qmul(q[parentOf[i]], rot[i]);
  });
  return min(...CONTACT.map(([n, o, r]) => p[ID[n]][1] + turn(q[ID[n]], o)[1] - r));
}
const CHANNEL = { root: "Root", pel: "Pelvis", sp: "Spine", ch: "Chest", nk: "Neck", hd: "Head", c: "Clavicle", a: "Arm", f: "Forearm", h: "Hand", t: "Thigh", k: "Shin", ft: "Foot", toe: "Toe" };
function channels(pose) {
  const out = {};
  for (const [key, v] of Object.entries(pose)) {
    if (key === "lift" || key === "x" || key === "z") { out[key] = [v]; continue; }
    const side = /[LR]$/.test(key) ? key.slice(-1) : "", bone = CHANNEL[side ? key.slice(0, -1) : key];
    if (!bone) throw Error("Unknown channel " + key);
    const [x, y = 0, z = 0] = [v].flat();
    out[bone + side] = side === "L" ? [x, -y, -z] : [x, y, z];
  }
  return out;
}
function bake({ name, keys, loop }) {
  const t = keys.map(k => k[0]); let last = {};
  const poses = keys.map(k => last = { ...last, ...channels(k[1]) });
  if (loop) poses[poses.length - 1] = poses[0];
  const names = [...new Set(poses.flatMap(p => Object.keys(p)))], end = t.at(-1), frames = max(2, Math.round(end * 30) + 1);
  const get = (i, n) => poses[i][n] ?? [0, 0, 0];
  const slope = (i, n, k) => {
    const N = t.length - 1; let a = i - 1, b = i + 1, ta, tb;
    if (loop && (i === 0 || i === N)) { a = N - 1; b = 1; ta = t[a] - end; tb = t[b]; }
    else if (i === 0 || i === N) return 0; else { ta = t[a]; tb = t[b]; }
    const y0 = get(a, n)[k] ?? 0, y1 = get(i, n)[k] ?? 0, y2 = get(b, n)[k] ?? 0;
    if ((y1 - y0) * (y2 - y1) <= 0) return 0; // No overshoot at extremes.
    return (y2 - y0) / (tb - ta);
  };
  const times = [], rot = BONES.map(() => []), move = [];
  for (let f = 0; f < frames; f++) {
    const s = f / (frames - 1) * end; times.push(s);
    let i = 0; while (i < t.length - 2 && s > t[i + 1]) i++;
    const h = t[i + 1] - t[i], u = clamp((s - t[i]) / h, 0, 1), v = {};
    for (const n of names) v[n] = [0, 1, 2].map(k => {
      const a = get(i, n)[k] ?? 0, b = get(i + 1, n)[k] ?? 0;
      return a * (2 * u ** 3 - 3 * u * u + 1) + b * (3 * u * u - 2 * u ** 3) + h * (slope(i, n, k) * (u ** 3 - 2 * u * u + u) + slope(i + 1, n, k) * (u ** 3 - u * u));
    });
    const r = BONES.map(b => qx(v[b[0]] ?? [0, 0, 0]));
    r.forEach((q, b) => { const prev = rot[b].at(-1); rot[b].push(prev && prev.reduce((m, c, k) => m + c * q[k], 0) < 0 ? q.map(c => -c) : q); });
    move.push([v.x?.[0] ?? 0, (v.lift?.[0] ?? 0) - lowest(r), v.z?.[0] ?? 0]);
  }
  return { name, times, rot, move };
}

// ---------- GLB ----------
const chunks = []; let size = 0; const views = [], accessors = [];
function push(array, type, comp, target, bounds) {
  const flat = array.flat(), T = { 5126: Float32Array, 5123: Uint16Array, 5121: Uint8Array }[comp];
  let buf = Buffer.from(T.from(flat).buffer); const pad = (4 - buf.length % 4) % 4; if (pad) buf = Buffer.concat([buf, Buffer.alloc(pad)]);
  views.push({ buffer: 0, byteOffset: size, byteLength: buf.length, ...(target ? { target } : {}) }); chunks.push(buf); size += buf.length;
  const a = { bufferView: views.length - 1, componentType: comp, count: array.length, type };
  if (bounds) { const w = [array[0]].flat().length; a.min = Array.from({ length: w }, (_, k) => array.reduce((m, v) => min(m, Math.fround([v].flat()[k])), Infinity)); a.max = Array.from({ length: w }, (_, k) => array.reduce((m, v) => max(m, Math.fround([v].flat()[k])), -Infinity)); }
  return accessors.push(a) - 1;
}
const NAMES = ["Jersey", "Helmet", "Skin", "Gear", "Pants", "Socks"];
const primitives = surfaces.map((s, i) => {
  if (s.pos.length > 65535) throw Error("Too many vertices in " + NAMES[i]);
  console.log(NAMES[i].padEnd(8), s.pos.length, "vertices", s.idx.length / 3, "triangles");
  return { attributes: { POSITION: push(s.pos, "VEC3", 5126, 34962, true), NORMAL: push(s.nor, "VEC3", 5126, 34962), TEXCOORD_0: push(s.uv, "VEC2", 5126, 34962), COLOR_0: push(s.col, "VEC4", 5126, 34962), JOINTS_0: push(s.jnt, "VEC4", 5123, 34962), WEIGHTS_0: push(s.wgt, "VEC4", 5126, 34962) }, indices: push(s.idx, "SCALAR", 5123, 34963), material: i };
});
// Inverse bind: undo the raised arms so rest rotations stay at identity.
const inverse = BONES.map(([name, , p]) => {
  const side = /^(Arm|Forearm|Hand)[LR]$/.test(name) ? (name.endsWith("R") ? 1 : -1) : 0;
  if (!side) return [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -p[0], -p[1], -p[2], 1];
  const b = swing([abs(p[0]), p[1], p[2]]); b[0] *= side; const s = SS * side;
  return [SC, -s, 0, 0, s, SC, 0, 0, 0, 0, 1, 0, -(SC * b[0] + s * b[1]), s * b[0] - SC * b[1], -b[2], 1];
});
const ibm = push(inverse, "MAT4", 5126);
const nodes = BONES.map(([name], i) => { const kids = parentOf.flatMap((p, k) => p === i ? [k] : []); return { name, translation: local[i], ...(kids.length ? { children: kids } : {}) }; });
nodes.push({ name: "PlayerMesh", mesh: 0, skin: 0 }, { name: "GridironPlayer", children: [0, BONES.length] });
const animations = CLIPS.map(bake).map(c => {
  const input = push(c.times, "SCALAR", 5126, null, true), samplers = [], chans = [];
  const add = (node, p, data, type) => { samplers.push({ input, interpolation: "LINEAR", output: push(data, type, 5126) }); chans.push({ sampler: samplers.length - 1, target: { node, path: p } }); };
  c.rot.forEach((q, i) => add(i, "rotation", q, "VEC4")); add(0, "translation", c.move, "VEC3");
  return { name: c.name, samplers, channels: chans };
});
const gltf = { asset: { version: "2.0", generator: "build_player_model.mjs" }, scene: 0, scenes: [{ nodes: [BONES.length + 1] }], nodes, meshes: [{ name: "PlayerMesh", primitives }], skins: [{ inverseBindMatrices: ibm, joints: BONES.map((_, i) => i), skeleton: 0 }], materials: NAMES.map(name => ({ name, pbrMetallicRoughness: { baseColorFactor: name === "Skin" ? [.45, .27, .18, 1] : [1, 1, 1, 1], metallicFactor: 0, roughnessFactor: .7 } })), animations, buffers: [{ byteLength: size }], bufferViews: views, accessors };
let json = Buffer.from(JSON.stringify(gltf)); json = Buffer.concat([json, Buffer.alloc((4 - json.length % 4) % 4, 32)]);
const u32 = (...v) => { const b = Buffer.alloc(v.length * 4); v.forEach((n, i) => b.writeUInt32LE(n, i * 4)); return b; };
fs.writeFileSync(OUT, Buffer.concat([u32(0x46546C67, 2, 28 + json.length + size, json.length, 0x4E4F534A), json, u32(size, 0x004E4942), ...chunks]));
console.log(animations.length, "clips,", Math.round(fs.statSync(OUT).size / 1024), "KB");
