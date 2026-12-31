"""Grip & Grow 모델 생성용 공용 도형 모음.

좌표는 Blender 기준(Z가 위, -Y가 정면)이며 glTF로 내보내면 Godot에서 +Z를 바라본다.
모든 색은 정점 색으로 저장한다. 알파 값은 재질을 뜻한다(1 = 보송한 천, 0 = 반짝이는 플라스틱).
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
_parts = []
# 옷을 입힐 자리: 눈의 점들과 목 [높이, 가로 반지름, 앞뒤 반지름, 앞뒤 자리]. finish가 모델에 적어 둔다.
_eyes = []
_neck = []
_material = None


def chosen():
    """명령줄에서 고른 [모델 이름들, 확인용 그림 경로]."""
    words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    sheets = [word for word in words if word.endswith(".png")]
    return [word for word in words if word not in sheets], sheets[0] if sheets else ""


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _parts.clear()
    global _material
    _material = bpy.data.materials.new("soft")
    _material.use_nodes = True


def linear(color):
    if isinstance(color, str):
        color = color.lstrip("#")
        color = tuple(int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in color)


def mix(a, b, t):
    """두 색(#rrggbb)을 t만큼 섞는다."""
    first, second = ([int(c.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)] for c in (a, b))
    return tuple(x + (y - x) * min(1.0, max(0.0, t)) for x, y in zip(first, second))


def _add(bm, color, gloss=False, matrix=None, flat=False, colors=None):
    """colors를 주면 점마다 다른 색을 칠한다."""
    if matrix is not None:
        bm.transform(matrix)
        if matrix.determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new("part")
    for face in bm.faces:
        face.smooth = not flat
    bm.to_mesh(mesh)
    bm.free()
    attribute = mesh.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    alpha = 0.0 if gloss else 1.0
    if colors:
        for item, one in zip(attribute.data, colors):
            item.color = (*linear(one), alpha)
    else:
        rgba = (*linear(color), alpha)
        for item in attribute.data:
            item.color = rgba
    mesh.materials.append(_material)
    obj = bpy.data.objects.new("part", mesh)
    bpy.context.scene.collection.objects.link(obj)
    _parts.append(obj)
    return obj


def _matrix(pos, rot=(0, 0, 0), scale=(1, 1, 1)):
    if isinstance(scale, (int, float)):
        scale = (scale,) * 3
    euler = Euler([math.radians(a) for a in rot])
    return Matrix.LocRotScale(Vector(pos), euler, Vector(scale))


def ball(pos, radii, color, rot=(0, 0, 0), gloss=False, seg=16):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(6, int(seg * 0.65)), radius=1.0)
    return _add(bm, color, gloss, _matrix(pos, rot, radii))


def box(pos, size, color, radius=0.05, rot=(0, 0, 0), gloss=False, seg=3):
    """모서리가 둥근 상자. radius가 0이면 각진 상자."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts[:])
    radius = min(radius, min(size) * 0.499)
    if radius > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:] + bm.verts[:], offset=radius, segments=seg,
                        profile=0.5, affect="EDGES", clamp_overlap=True)
    obj = _add(bm, color, gloss, _matrix(pos, rot))
    _weighted(obj)
    return obj


def cyl(pos, radius, height, color, rot=(0, 0, 0), top=None, bevel=0.0, gloss=False, seg=20):
    bm = bmesh.new()
    top = radius if top is None else top
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=radius, radius2=max(top, 0.0001), depth=height)
    if bevel > 0:
        caps = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5]
        bmesh.ops.bevel(bm, geom=caps, offset=bevel, segments=3, profile=0.5, affect="EDGES", clamp_overlap=True)
    obj = _add(bm, color, gloss, _matrix(pos, rot))
    _weighted(obj)
    return obj


def _weighted(obj):
    """면 크기에 따라 법선을 정리해 넓은 면이 울퉁불퉁해 보이지 않게 한다."""
    bpy.context.view_layer.objects.active = obj
    modifier = obj.modifiers.new("normals", "WEIGHTED_NORMAL")
    modifier.keep_sharp = False
    modifier.weight = 80
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def ring(pos, radius, thickness, color, rot=(0, 0, 0), scale=(1, 1, 1), gloss=False, seg=24, sides=8):
    points = [(math.cos(i / seg * math.tau) * radius, math.sin(i / seg * math.tau) * radius, 0) for i in range(seg)]
    return tube(points, thickness, color, closed=True, matrix=_matrix(pos, rot, scale), gloss=gloss, sides=sides)


def tube(points, thickness, color, closed=False, matrix=None, gloss=False, sides=8, taper=None):
    """점들을 잇는 둥근 관. taper(t)로 굵기를 바꾼다."""
    points = [Vector(p) for p in points]
    count = len(points)
    bm = bmesh.new()
    rings = []
    normal = None
    for i, point in enumerate(points):
        if closed:
            tangent = (points[(i + 1) % count] - points[i - 1]).normalized()
        else:
            tangent = (points[min(i + 1, count - 1)] - points[max(i - 1, 0)]).normalized()
        if normal is None:
            normal = tangent.orthogonal().normalized()
        normal = (normal - tangent * normal.dot(tangent)).normalized()
        side = tangent.cross(normal)
        size = thickness * (taper(i / max(1, count - 1)) if taper else 1.0)
        rings.append([bm.verts.new(point + (normal * math.cos(a) + side * math.sin(a)) * size)
                      for a in (k / sides * math.tau for k in range(sides))])
    for i in range(count if closed else count - 1):
        a, b = rings[i], rings[(i + 1) % count]
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
    if not closed:
        # 끝을 반구로 둥글게 막는다.
        for loop, tip, outward in ((rings[0], points[0], points[0] - points[1]), (rings[-1], points[-1], points[-1] - points[-2])):
            size = thickness * (taper(0 if loop is rings[0] else 1) if taper else 1.0)
            outward = outward.normalized()
            arms = [vert.co - tip for vert in loop]
            for bend in (35, 65) if sides > 6 else (45,):
                angle = math.radians(bend)
                inner = [bm.verts.new(tip + arm * math.cos(angle) + outward * size * math.sin(angle)) for arm in arms]
                for k in range(sides):
                    bm.faces.new((loop[k], loop[(k + 1) % sides], inner[(k + 1) % sides], inner[k]))
                loop = inner
            center = bm.verts.new(tip + outward * size)
            for k in range(sides):
                bm.faces.new((loop[k], loop[(k + 1) % sides], center))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return _add(bm, color, gloss, matrix)


def smooth(points, steps=5):
    """점들을 부드러운 곡선으로 잇는다."""
    points = [Vector(p) for p in points]
    result = []
    for i in range(len(points) - 1):
        a, b, c, d = points[max(0, i - 1)], points[i], points[i + 1], points[min(len(points) - 1, i + 2)]
        for k in range(steps):
            t = k / steps
            result.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return result + [points[-1]]


def prism(outline, depth, color, pos=(0, 0, 0), rot=(0, 0, 0), scale=1.0, bevel=0.02, gloss=False, all_edges=False):
    """XZ 평면의 윤곽선을 Y 방향으로 두껍게 만든 도형(별, 하트, 귀 등)."""
    bm = bmesh.new()
    front = [bm.verts.new((x, -depth / 2, z)) for x, z in outline]
    back = [bm.verts.new((x, depth / 2, z)) for x, z in outline]
    count = len(outline)
    faces = [bm.faces.new(front), bm.faces.new(list(reversed(back)))]
    for i in range(count):
        bm.faces.new((front[(i + 1) % count], front[i], back[i], back[(i + 1) % count]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    if bevel > 0:
        edges = bm.edges[:] if all_edges else [e for f in faces for e in f.edges]
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=3, profile=0.5, affect="EDGES", clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    obj = _add(bm, color, gloss, _matrix(pos, rot, scale))
    _weighted(obj)
    return obj


def star_outline(outer=1.0, inner=0.55, points=5):
    return [(math.sin(i / (points * 2) * math.tau) * (outer if i % 2 == 0 else inner),
             math.cos(i / (points * 2) * math.tau) * (outer if i % 2 == 0 else inner)) for i in range(points * 2)]


def heart_outline(size=1.0, count=24):
    result = []
    for i in range(count):
        t = i / count * math.tau
        result.append((size * 16 * math.sin(t) ** 3 / 17,
                       size * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)) / 17))
    return result


def arc(pos, radius, thickness, color, start=200, end=340, rot=(0, 0, 0), count=8):
    points = []
    for i in range(count + 1):
        angle = math.radians(start + (end - start) * i / count)
        points.append((math.cos(angle) * radius, 0, math.sin(angle) * radius))
    return tube(points, thickness, color, matrix=_matrix(pos, rot), gloss=True, sides=5)


INK = "#3a2f3d"
BLUSH = "#ff9fb2"
# 눈 아래쪽에 어리는 빛.
EYE_GLOW = "#9a6a80"


# ---------------------------------------------------------------- 그림을 붙이는 겉면
def egg(cheek=0.08, low=-0.35, wide=0.5):
    """아래쪽 볼이 통통한 공."""
    return lambda z: math.sqrt(max(0.0, 1 - z * z)) * (1 + cheek * math.exp(-((z - low) / wide) ** 2))


def puffy(power=3.0):
    """네모에 가까운 공. power가 클수록 원기둥에 가깝다."""
    return lambda z: max(0.0, 1 - abs(z) ** power) ** (1 / power)


def cone(bottom, top, power=8.0):
    """모서리가 둥근 원뿔대. bottom과 top은 아래와 위의 굵기다."""
    return lambda z: (bottom + (top - bottom) * (z + 1) / 2) * max(0.0, 1 - abs(z) ** power) ** (1 / power)


def drop(tip=0.55):
    """위로 갈수록 가늘어지는 물방울. 귀나 꼬리 끝에 쓴다."""
    return lambda z: math.sqrt(max(0.0, 1 - z * z)) * (1 - tip * (z + 1) / 2)


class Skin:
    """세로축을 돌려 만든 둥근 겉면. 눈, 볼, 배 무늬를 곡면에 꼭 맞게 붙일 수 있다.
    profile(z)은 높이(-1~1)마다의 굵기이고, 비우면 타원체다. x와 z는 가운데에서 잰 거리다."""

    def __init__(self, center, radii, profile=None, rot=(0, 0, 0)):
        self.center, self.radii = Vector(center), radii
        self.profile = profile or egg(0.0)
        self.turn = Euler([math.radians(a) for a in rot]).to_matrix()

    def at(self, angle, z):
        z = max(-1.0, min(1.0, z))
        size = self.profile(z)
        return self.center + self.turn @ Vector((math.cos(angle) * size * self.radii[0], math.sin(angle) * size * self.radii[1], z * self.radii[2]))

    def front(self, x, z):
        """앞면의 (x, z)에 해당하는 [각도, 높이]."""
        z = max(-0.985, min(0.985, z / self.radii[2]))
        return -math.acos(max(-0.99, min(0.99, x / max(1e-4, self.profile(z) * self.radii[0])))), z

    def wrap(self, point):
        """가까운 점을 겉면으로 끌어당긴 [각도, 높이]."""
        local = self.turn.transposed() @ (point - self.center)
        return math.atan2(local.y / self.radii[1], local.x / self.radii[0]), max(-0.99, min(0.99, local.z / self.radii[2]))

    def frame(self, angle, z):
        """그 자리의 [오른쪽, 위, 바깥] 방향."""
        z = max(-0.98, min(0.98, z))
        right = (self.at(angle + 0.01, z) - self.at(angle - 0.01, z)).normalized()
        out = right.cross(self.at(angle, z + 0.01) - self.at(angle, z - 0.01)).normalized()
        return right, out.cross(right), out

    def on(self, x, z, out=0.0):
        """앞면의 (x, z)에서 out만큼 떨어진 점."""
        way = self.front(x, z)
        return tuple(self.at(*way) + self.frame(*way)[2] * out)

    def build(self, color, seg=26, gloss=False):
        bm = bmesh.new()
        count = max(8, int(seg * 0.62))
        rings = [[bm.verts.new(self.at(k / seg * math.tau, -math.cos(i / count * math.pi))) for k in range(seg)] for i in range(1, count)]
        for low, high in zip(rings, rings[1:]):
            for k in range(seg):
                bm.faces.new((low[k], low[(k + 1) % seg], high[(k + 1) % seg], high[k]))
        for loop, z in ((rings[0], -1), (rings[-1], 1)):
            tip = bm.verts.new(self.at(0, z))
            for k in range(seg):
                bm.faces.new((loop[k], loop[(k + 1) % seg], tip))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        _add(bm, color, gloss)
        return self


class Relief(Skin):
    """앞에서 본 (x, z)마다 튀어나온 정도 height(x, z)로 정한 겉면. 별이나 도넛처럼 돌려 만들 수 없는 모양에 쓴다."""

    def __init__(self, center, height):
        super().__init__(center, (1, 1, 1))
        self.height = height

    def at(self, x, z):
        return self.center + Vector((x, -self.height(x, z), z))

    def front(self, x, z):
        return x, z

    def wrap(self, point):
        return point.x - self.center.x, point.z - self.center.z

    def frame(self, x, z):
        right = (self.at(x + 0.01, z) - self.at(x - 0.01, z)).normalized()
        out = right.cross(self.at(x, z + 0.01) - self.at(x, z - 0.01)).normalized()
        return right, out.cross(right), out


def soft_star(center, outer, inner, depth, color, gloss=False, seg=60, rings=9):
    """솜을 채운 듯 통통한 별. 얼굴을 붙일 수 있게 겉면을 돌려준다."""
    reach = lambda angle: inner + (outer - inner) * ((1 + math.cos(angle * 5)) / 2) ** 1.15
    skin = Relief(center, lambda x, z: depth * math.sqrt(max(0.0, 1 - (math.hypot(x, z) / reach(math.atan2(x, z))) ** 2)))
    bm = bmesh.new()
    loops = []
    for i in range(1, rings * 2):
        slant = i / (rings * 2) * math.pi
        loops.append([bm.verts.new(skin.center + Vector((math.sin(a) * reach(a) * math.sin(slant), -math.cos(slant) * depth, math.cos(a) * reach(a) * math.sin(slant))))
                      for a in (k / seg * math.tau for k in range(seg))])
    for a, b in zip(loops, loops[1:]):
        for k in range(seg):
            bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    for loop, y in ((loops[0], -depth), (loops[-1], depth)):
        tip = bm.verts.new(skin.center + Vector((0, y, 0)))
        for k in range(seg):
            bm.faces.new((loop[k], loop[(k + 1) % seg], tip))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    _add(bm, color, gloss)
    return skin


def belt(skin, z, height, color, lift=0.02, gloss=False, seg=36, rows=6):
    """겉면을 한 바퀴 두르는 도톰한 띠. z는 가운데에서 잰 높이, height는 띠 폭의 절반이다."""
    bm = bmesh.new()
    loops = []
    for i in range(rows + 1):
        t = -math.cos(i / rows * math.pi)
        level = (z + t * height) / skin.radii[2]
        out = lift * math.sqrt(max(0.0, 1 - t * t)) if 0 < i < rows else -0.006
        loops.append([bm.verts.new(skin.at(a, level) + skin.frame(a, level)[2] * out) for a in (k / seg * math.tau for k in range(seg))])
    for a, b in zip(loops, loops[1:]):
        for k in range(seg):
            bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    return _add(bm, color, gloss)


def cap(skin, hem, color, lift=0.04, locks=9, seg=72, rows=12):
    """겉면의 위쪽을 덮는 머리털. hem(각도)은 아랫단의 높이(-1~1)이고, locks는 한 바퀴에 있는 털 뭉치의 수다."""
    bm = bmesh.new()
    loops = []
    for i in range(1, rows + 1):
        t = i / rows
        loop = []
        for k in range(seg):
            a = k / seg * math.tau - math.pi / 2
            lock = abs(math.cos(a * locks / 2 + math.pi * locks / 4))
            level = 1 + (hem(a) - 0.13 * lock - 1) * (1 - math.cos(t * math.pi / 2)) ** 0.6
            out = lift * (1 - 0.45 * (1 - lock) * t) * math.sqrt(max(0.0, 1 - t ** 5)) if i < rows else -0.006
            loop.append(bm.verts.new(skin.at(a, level) + skin.frame(a, level)[2] * out))
        loops.append(loop)
    tip = bm.verts.new(skin.at(0, 1) + skin.turn @ Vector((0, 0, lift)))
    for k in range(seg):
        bm.faces.new((loops[0][k], loops[0][(k + 1) % seg], tip))
    for a, b in zip(loops, loops[1:]):
        for k in range(seg):
            bm.faces.new((a[k], b[k], b[(k + 1) % seg], a[(k + 1) % seg]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return _add(bm, color)


def patch(skin, x, z, w, h, color, lift=0.01, turn=0.0, gloss=False, seg=22, rings=3, shade=None, outline=None, at=(0, 0), base=0.0, floating=False, way=None):
    """겉면을 따라 휘는 둥근 조각. w와 h는 반지름이고 lift만큼 가운데가 도톰하다.
    outline(각도)은 다른 모양의 테두리, at은 조각 안에서 옮긴 거리, base는 다른 조각 위에 얹을 때의 높이다.
    way로 [각도, 높이(-1~1)]를 주면 앞면이 아닌 곳에도 붙인다."""
    middle = way or skin.front(x, z)
    origin = skin.at(*middle)
    right, up, _ = skin.frame(*middle)
    tilt = math.radians(turn)
    right, up = right * math.cos(tilt) + up * math.sin(tilt), up * math.cos(tilt) - right * math.sin(tilt)
    bm = bmesh.new()
    colors = []

    def vert(u, v, t):
        a, b = at[0] + u * w * t, at[1] + v * h * t
        way = skin.wrap(origin + right * a + up * b)
        height = (base(a, b) if callable(base) else base) + lift * math.sqrt(max(0.0, 1 - t * t))
        if t >= 1.0 and not floating:
            height = -0.006
        colors.append(shade(u * t, v * t) if shade else color)
        return bm.verts.new(skin.at(*way) + skin.frame(*way)[2] * height)

    center = vert(0, 0, 0)
    loops = []
    for ring_index in range(1, rings + 1):
        t = math.sin(ring_index / rings * math.pi / 2)
        loop = []
        for k in range(seg):
            angle = k / seg * math.tau
            u, v = outline(angle) if outline else (math.cos(angle), math.sin(angle))
            loop.append(vert(u, v, 1.0 if ring_index == rings else t))
        loops.append(loop)
    for k in range(seg):
        bm.faces.new((center, loops[0][k], loops[0][(k + 1) % seg]))
    for a, b in zip(loops, loops[1:]):
        for k in range(seg):
            bm.faces.new((a[k], b[k], b[(k + 1) % seg], a[(k + 1) % seg]))
    bm.verts.index_update()
    return _add(bm, color, gloss, colors=colors)


def stroke(skin, points, thickness, color=INK, out=0.002, gloss=True, sides=6):
    """겉면을 따라 그은 선. points는 앞면의 (x, z)다."""
    return tube([skin.on(x, z, out) for x, z in points], thickness, color, gloss=gloss, sides=sides)


def neck_at(z, wide, deep=None, y=0.0):
    """목도리를 두를 자리를 정한다. 정하지 않으면 얼굴 바로 아래에 두른다."""
    _neck[:] = [z, wide, deep or wide * 0.95, y]


def eye_on(skin, x, z, size, ink=INK, glow=EYE_GLOW, base=0.0, turn=0.0, wide=0.86, lash=0):
    """반짝이는 큰 눈. size는 세로 반지름이다. lash가 -1이나 1이면 그쪽에 속눈썹을 단다."""
    w, h, lift = size * wide, size, size * 0.14
    _eyes.append(Vector(skin.on(x, z, base + lift)))

    def dome(a, b):
        return base + 0.003 + lift * math.sqrt(max(0.0, 1 - (a / w) ** 2 - (b / h) ** 2))

    patch(skin, x, z, w, h, ink, lift=lift, turn=turn, gloss=True, seg=24, rings=5, base=base,
          shade=lambda u, v: mix(ink, glow, max(0.0, -v - 0.25) * 0.95))
    for spot, r in (((-0.27, 0.36), 0.33), ((0.32, -0.4), 0.16)):
        patch(skin, x, z, r * size * 0.95, r * size * 1.05, "#ffffff", lift=size * 0.035, turn=turn, gloss=True, seg=14, rings=2,
              at=(spot[0] * size, spot[1] * size), base=dome, floating=True)
    if lash:
        for angle, reach in ((28, 0.42), (55, 0.36)):
            a = math.radians(angle)
            stroke(skin, [(x + lash * math.cos(a) * w * 0.9, z + math.sin(a) * h * 0.9), (x + lash * math.cos(a - 0.12) * (w + size * reach), z + math.sin(a) * h + size * reach * 0.62)],
                   size * 0.075, ink)


def cheek_on(skin, x, z, size, color=BLUSH, base=0.0):
    patch(skin, x, z, size, size * 0.64, color, lift=0.006, seg=18, rings=2, base=base)


def mouth_on(skin, z, size, kind="w", ink=INK, x=0.0, out=0.002, line=0.24):
    """입. size는 고양이 입의 한쪽 반원 반지름이다."""
    thick = size * line
    if kind == "w":
        points = [(x - size + math.cos(math.radians(a)) * size, z + math.sin(math.radians(a)) * size * 0.9) for a in range(190, 361, 17)]
        points += [(x + size + math.cos(math.radians(a)) * size, z + math.sin(math.radians(a)) * size * 0.9) for a in range(180, 351, 17)]
        stroke(skin, points, thick, ink, out)
    elif kind == "smile":
        stroke(skin, [(x + math.cos(math.radians(a)) * size * 1.7, z + size * 0.95 + math.sin(math.radians(a)) * size * 1.7) for a in range(212, 329, 12)], thick, ink, out)
    elif kind == "open":
        # 활짝 웃는 입과 혀
        half = lambda a: (math.cos(a), math.sin(a) if math.sin(a) < 0 else math.sin(a) * 0.16)
        w, h = size * 1.45, size * 1.7
        patch(skin, x, z + size * 0.35, w, h, "#b5405e", lift=0.004, seg=24, outline=half, base=out, gloss=True)
        patch(skin, x, z + size * 0.35, w * 0.6, h * 0.36, "#ff8fa3", lift=0.004, seg=16, rings=2, at=(0, -h * 0.6), base=out + 0.005, floating=True, gloss=True)


def face(center, radii=None, spread=0.15, height=0.0, eye=0.045, mouth="w", blush=True, mouth_drop=0.1, nose=None,
         ink=INK, blush_color=BLUSH, base=0.0, lash=False, glow=EYE_GLOW):
    """겉면에 얼굴을 그린다. center에는 Skin을 넣거나, 타원체의 가운데와 반지름을 따로 넣는다. eye는 눈의 크기다."""
    skin = center if isinstance(center, Skin) else Skin(center, radii)
    size = eye * 1.5
    for side in (-1, 1):
        eye_on(skin, side * spread, height, size, ink, glow, base, lash=side if lash else 0)
        if blush:
            cheek_on(skin, side * (spread + size * 1.1), height - size * 1.42, size * 0.7, blush_color, base)
    if not _neck and max(skin.radii) < 1:
        low = max(-0.8 * skin.radii[2], height - max(mouth_drop, 0.07) - 0.1)
        wide = skin.profile(low / skin.radii[2])
        neck_at(skin.center.z + low, wide * skin.radii[0], wide * skin.radii[1], skin.center.y)
    if nose:
        patch(skin, 0, height - mouth_drop + size * 0.42, size * 0.4, size * 0.27, nose, lift=size * 0.18, gloss=True, seg=16, rings=3)
    if mouth:
        mouth_on(skin, height - mouth_drop, size * 0.36, mouth, ink)


def star_at(pos, size=1.0, smile=True, color="#ffd04f"):
    """웃는 별(스타)."""
    x, y, z = pos
    prism(star_outline(0.55 * size, 0.33 * size), 0.26 * size, color, pos=pos, bevel=0.085 * size, all_edges=True, gloss=True)
    if smile:
        # 별의 앞면은 납작하다.
        face(Skin((x, y + size, z), (9 * size, 1.131 * size, 9 * size)), spread=0.135 * size, height=0.01 * size, eye=0.05 * size, mouth="smile", mouth_drop=0.095 * size)


def finish(name, folder, normalize=None):
    """지금까지 만든 도형을 하나로 합쳐 glb로 저장한다."""
    obj = join(name)
    vertices = obj.data.vertices
    low = Vector([min(v.co[i] for v in vertices) for i in range(3)])
    high = Vector([max(v.co[i] for v in vertices) for i in range(3)])
    if normalize:
        size = high - low
        wide = max(size.x, size.y * 0.8)
        scale = min(normalize * 0.98 / math.sqrt(size.z * wide), normalize * 1.2 / size.z, normalize * 1.12 / wide)
        middle = Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z))
        for vertex in vertices:
            vertex.co = (vertex.co - middle) * scale
        if folder == "dolls" and _eyes and _neck:
            _write_fit(obj, middle, scale)
    _eyes.clear()
    _neck.clear()
    export([obj], name, folder)
    return obj


def _write_fit(obj, middle, scale):
    """안경, 목도리, 모자를 맞출 자리를 게임의 좌표(Y가 위, +Z가 정면)로 적는다."""
    z, wide, deep, y = _neck
    eyes = [(eye - middle) * scale for eye in _eyes]
    obj["eyes"] = [max(abs(eye.x) for eye in eyes), sum(eye.z for eye in eyes) / len(eyes), -sum(eye.y for eye in eyes) / len(eyes)]
    obj["neck"] = [(z - middle.z) * scale, wide * scale, deep * scale, (middle.y - y) * scale]
    mesh = obj.data
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [tuple(p.vertices) for p in mesh.polygons])
    at = ((-middle.x) * scale, (y - middle.y) * scale)
    hit = tree.ray_cast(Vector((*at, 9.0)), Vector((0, 0, -1)))[0]
    obj["top"] = [hit.z, -at[1]]


def join(name):
    bpy.ops.object.select_all(action="DESELECT")
    for part in _parts:
        part.select_set(True)
    bpy.context.view_layer.objects.active = _parts[0]
    if len(_parts) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    _parts.clear()
    return obj


def export(objects, name, folder):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    path = os.path.join(MODELS, folder)
    os.makedirs(path, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(path, name + ".glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                              export_active_vertex_color_when_no_material=True, export_texcoords=False,
                              export_animations=False, export_apply=False, export_extras=True)
    print("saved", folder, name, sum(len(o.data.polygons) for o in objects))


def contact_sheet(objects, path, columns=8, spacing=1.35, size=(1600, 900), angle=(72, 0, 18)):
    """결과를 한눈에 확인하기 위한 그림을 만든다."""
    scene = bpy.context.scene
    rows = math.ceil(len(objects) / columns)
    for index, obj in enumerate(objects):
        obj.hide_render = False
        obj.location = ((index % columns - (columns - 1) / 2) * spacing, 0, ((rows - 1) / 2 - index // columns) * spacing)
        obj.rotation_euler = (math.radians(8), 0, math.radians(22))
    scene.render.engine = "BLENDER_WORKBENCH"
    shading = scene.display.shading
    shading.light = "STUDIO"
    shading.color_type = "VERTEX"
    shading.show_cavity = True
    shading.show_shadows = False
    shading.background_type = "VIEWPORT"
    shading.background_color = (0.95, 0.9, 0.93)
    camera = bpy.data.cameras.new("sheet")
    camera.type = "ORTHO"
    camera.ortho_scale = columns * spacing * 1.02
    camera_object = bpy.data.objects.new("sheet", camera)
    camera_object.location = (0, -30, spacing * 0.42)
    camera_object.rotation_euler = (math.radians(90), 0, 0)
    scene.collection.objects.link(camera_object)
    scene.camera = camera_object
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
