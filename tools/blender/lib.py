"""Grip & Grow 모델 생성용 공용 도형 모음.

좌표는 Blender 기준(Z가 위, -Y가 정면)이며 glTF로 내보내면 Godot에서 +Z를 바라본다.
모든 색은 정점 색으로 저장한다. 알파 값은 재질을 뜻한다(1 = 보송한 천, 0.5 = 매끈하고 은은한 비닐, 0 = 반짝이는 플라스틱).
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
# 옷을 입힐 자리: 눈의 점들과 목 [높이, 가로 반지름, 앞뒤 반지름, 앞뒤 자리, 좌우 자리, 정수리의 (x, y)]. finish가 모델에 적어 둔다.
_eyes = []
_neck = []
_material = None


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
    """두 색(#rrggbb 또는 섞은 색)을 t만큼 섞는다."""
    first, second = ([int(c.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4)] if isinstance(c, str) else c for c in (a, b))
    return tuple(x + (y - x) * min(1.0, max(0.0, t)) for x, y in zip(first, second))


def _add(bm, color, gloss=False, matrix=None, flat=False, colors=None):
    """colors(linear로 바꾼 색들)를 주면 면마다 다른 색을 칠한다. 색은 면의 모서리마다 따로 적어 색의 경계가 번지지 않는다."""
    if matrix is not None:
        bm.transform(matrix)
        if matrix.determinant() < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    mesh = bpy.data.meshes.new("part")
    for face in bm.faces:
        face.smooth = not flat
    bm.to_mesh(mesh)
    bm.free()
    attribute = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    alpha = 0.0 if gloss else 1.0
    if colors:
        values = [value for polygon in mesh.polygons for value in (*colors[polygon.index], alpha) * polygon.loop_total]
    else:
        values = (*linear(color), alpha) * len(mesh.loops)
    attribute.data.foreach_set("color", values)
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

    def dent(self, spots):
        """빚은 겉면(Gaze)만 누를 수 있다."""

    def dye(self, x, z, wide, high, color, much=1.0):
        """빚은 겉면(Gaze)만 물들일 수 있다. 물들이지 못하면 False를 돌려준다."""
        return False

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


def _fan(bm, center, loops):
    """가운데 점에서 고리들을 차례로 이어 면을 채운다."""
    seg = len(loops[0])
    for k in range(seg):
        bm.faces.new((center, loops[0][k], loops[0][(k + 1) % seg]))
    for a, b in zip(loops, loops[1:]):
        for k in range(seg):
            bm.faces.new((a[k], b[k], b[(k + 1) % seg], a[(k + 1) % seg]))


def patch(skin, x, z, w, h, color, lift=0.01, turn=0.0, gloss=False, seg=22, rings=3, outline=None, at=(0, 0), base=0.0, floating=False):
    """겉면을 따라 휘는 둥근 조각. w와 h는 반지름이고 lift만큼 가운데가 도톰하다.
    outline(각도)은 다른 모양의 테두리, at은 조각 안에서 옮긴 거리, base는 다른 조각 위에 얹을 때의 높이다.
    테두리는 겉면 아래로 묻는다. floating은 base 높이까지 도톰한 조각으로, 옆면이 겉면까지 곧게 내려와 옆에서 보아도 뜨지 않는다."""
    middle = skin.front(x, z)
    origin = skin.at(*middle)
    right, up, _ = skin.frame(*middle)
    tilt = math.radians(turn)
    right, up = right * math.cos(tilt) + up * math.sin(tilt), up * math.cos(tilt) - right * math.sin(tilt)
    bm = bmesh.new()

    def vert(u, v, t, sunk=0.0):
        a, b = at[0] + u * w * t, at[1] + v * h * t
        way = skin.wrap(origin + right * a + up * b)
        height = (base(a, b) if callable(base) else base) + lift * math.sqrt(max(0.0, 1 - t * t))
        if sunk:
            height = -sunk
        return bm.verts.new(skin.at(*way) + skin.frame(*way)[2] * height)

    center = vert(0, 0, 0)
    loops = []
    # 몸이 울퉁불퉁한 곳에서도 틈이 보이지 않게 테두리를 한 번 더 깊이 묻는다.
    steps = [(math.sin(i / rings * math.pi / 2), 0.0) for i in range(1, rings)] + ([(1.0, 0.0)] if floating else []) + [(1.0, 0.006), (1.0, 0.014)]
    for t, sunk in steps:
        loop = []
        for k in range(seg):
            angle = k / seg * math.tau
            u, v = outline(angle) if outline else (math.cos(angle), math.sin(angle))
            loop.append(vert(u, v, t, sunk))
        loops.append(loop)
    _fan(bm, center, loops)
    return _add(bm, color, gloss)


def plate(skin, x, z, wide, high, color, lift=0.012, turn=0.0, power=2.0, gloss=False, seg=48, rings=7, outline=None):
    """앞에서 본 모양 그대로 겉면에 얹은 도톰한 판. 배, 주둥이, 귓속처럼 넓은 무늬에 쓴다. patch와 달리 가운데가 평평하고 테두리만 둥글다.
    power가 2보다 크면 네모에 가깝고, outline(각도)으로 다른 모양을 정할 수 있다."""
    tilt = math.radians(turn)
    bm = bmesh.new()

    def vert(u, v, lifted):
        a, b = u * wide, v * high
        way = skin.front(x + a * math.cos(tilt) - b * math.sin(tilt), z + a * math.sin(tilt) + b * math.cos(tilt))
        return bm.verts.new(skin.at(*way) + skin.frame(*way)[2] * lifted)

    def rim(angle):
        if outline:
            return outline(angle)
        u, v = math.cos(angle), math.sin(angle)
        size = (abs(u) ** power + abs(v) ** power) ** (-1 / power)
        return u * size, v * size

    center = vert(0, 0, lift)
    soft = lift * 1.6 / min(wide, high)
    steps = [(i / rings * (1 - soft), lift) for i in range(1, rings + 1)] + [(1 - soft + soft * math.sin(math.radians(a)), lift * math.cos(math.radians(a))) for a in (30, 55, 75)] + [(1.0, -0.004), (1.0, -0.014)]
    loops = [[vert(u * t, v * t, lifted) for u, v in (rim(k / seg * math.tau) for k in range(seg))] for t, lifted in steps]
    _fan(bm, center, loops)
    return _add(bm, color, gloss)


def stroke(skin, points, thickness, color=INK, out=0.001, gloss=False, high=0.6):
    """겉면에 얹은 도톰한 선. points는 앞면의 (x, z)이고, (x, y, z)를 주면 그 자리에서 가까운 겉면에 놓는다.
    가장자리는 겉면 아래로 파묻히고 가운데만 굵기의 high배만큼 도톰하다. thickness에 여러 값을 주면 굵기가 고르게 바뀐다."""
    widths = thickness if isinstance(thickness, (list, tuple)) else [thickness, thickness]
    placed = len(points[0]) == 3
    points = [Vector(p) if placed else Vector((p[0], 0, p[1])) for p in points]
    longest = max((b - a).length for a, b in zip(points, points[1:]))
    steps = max(1, math.ceil(longest / 0.018))
    if len(points) > 2 or steps > 1:
        points = smooth(points, steps)
    line = [Vector(skin.at(*(skin.wrap(p) if placed else skin.front(p.x, p.z)))) for p in points]
    def width(t):
        place = min(max(t, 0.0), 0.9999) * (len(widths) - 1)
        return widths[int(place)] + (widths[int(place) + 1] - widths[int(place)]) * (place - int(place))

    first, final = widths[0], widths[-1]
    ways = [(line[min(i + 1, len(line) - 1)] - line[max(i - 1, 0)]).normalized() for i in range(len(line))]
    # 양끝은 둥글게 오므린다.
    rows = [(line[0] - ways[0] * first * far, ways[0], size * first) for far, size in ((1.0, 0.12), (0.8, 0.6), (0.45, 0.89))]
    rows += [(p, way, width(i / max(1, len(line) - 1))) for i, (p, way) in enumerate(zip(line, ways))]
    rows += [(line[-1] + ways[-1] * final * far, ways[-1], size * final) for far, size in ((0.45, 0.89), (0.8, 0.6), (1.0, 0.12))]
    bm = bmesh.new()
    loops = []
    for middle, way, size in rows:
        normal = skin.frame(*skin.wrap(middle))[2]
        side = way.cross(normal).normalized()
        loop = []
        for k in (-1.0, -0.72, 0.0, 0.72, 1.0):
            spot = skin.wrap(middle + side * size * k * 1.12)
            lift = -0.004 if abs(k) == 1 else out + size * high * math.sqrt(1 - k * k)
            loop.append(bm.verts.new(skin.at(*spot) + skin.frame(*spot)[2] * lift))
        loops.append(loop)
    for a, b in zip(loops, loops[1:]):
        for k in range(4):
            bm.faces.new((a[k], a[k + 1], b[k + 1], b[k]))
    return _add(bm, color, gloss)


def neck_at(z, wide, deep=None, y=0.0, x=0.0, head=None):
    """목도리를 두를 자리를 정한다. head는 모자를 쓸 정수리의 (x, y)다."""
    _neck[:] = [z, wide, deep or wide * 0.95, y, x, head or (x, y)]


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


def crown(meshes, x, y):
    """(x, y)에서 위에서 내려다본 정수리의 높이"""
    hits = []
    for mesh in meshes:
        tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [tuple(p.vertices) for p in mesh.polygons])
        hits.append(tree.ray_cast(Vector((x, y, 9.0)), Vector((0, 0, -1)))[0])
    return max(hit.z for hit in hits if hit)


def _write_fit(obj, middle, scale):
    """안경, 목도리, 모자를 맞출 자리를 게임의 좌표(Y가 위, +Z가 정면)로 적는다."""
    z, wide, deep, y, x, head = _neck
    eyes = sorted(((eye - middle) * scale for eye in _eyes), key=lambda eye: eye.x)
    between, center = eyes[-1] - eyes[0], sum(eyes, Vector()) / len(eyes)
    obj["eyes"] = [between.length / 2, center.z, -center.y, center.x,
                   math.atan2(between.y, between.x), math.atan2(between.z, math.hypot(between.x, between.y))]
    obj["neck"] = [(z - middle.z) * scale, wide * scale, deep * scale, (middle.y - y) * scale, (x - middle.x) * scale]
    at = ((head[0] - middle.x) * scale, (head[1] - middle.y) * scale)
    obj["top"] = [crown([obj.data], *at), -at[1], at[0]]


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


def build(jobs, fit=1.15, normalize=None, **sheet):
    """jobs의 [이름, 만드는 함수, 폴더]들을 만들어 저장한다. 명령줄에 이름을 적으면 그것만 만들고, 그림 경로를 적으면 크기를 fit에 맞추어 한 장에 그린다."""
    reset()
    words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    pictures = [word for word in words if word.endswith(".png")]
    # 이름이 hair_, hat_처럼 밑줄로 끝나면 그 종류를 모두 만든다.
    names = [word for word in words if word not in pictures]
    results = []
    for name, maker, folder in jobs:
        if names and not any(name == word or word.endswith("_") and name.startswith(word) for word in names):
            continue
        maker()
        obj = finish(name, folder, normalize)
        if not normalize:
            obj.scale = (fit / max(obj.dimensions),) * 3
        results.append(obj)
    for path in pictures:
        contact_sheet(results, path, **sheet)


def contact_sheet(objects, path, columns=8, spacing=1.35, size=(1600, 900)):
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
