"""덩어리를 이어 붙여 인형의 몸을 빚는 도구.

덩어리(Clay)는 만나는 곳이 부드럽게 이어지고, blend를 작게 주면 따로 빚어 붙인 듯 이음새가 또렷하다.
얼굴은 Clay.face가 돌려주는 겉면(Gaze)에 그리며(faces.py), 고개를 돌리거나 기울인 얼굴에도 눈, 코, 입을 앞에서 본 (x, z)로 놓을 수 있다.
다 빚은 인형은 settle로 바닥에 닿는 곳을 누르고 shade로 맞닿은 곳에 그늘을 넣는다.
"""
import math

import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

import lib
from lib import Skin, smooth


def _turn(rot):
    return Euler([math.radians(a) for a in rot]).to_matrix()


def _round_max(a, b, round_):
    """둘 가운데 큰 값. 만나는 모서리를 round_만큼 둥글린다."""
    return np.maximum(a, b) + np.maximum(round_ - np.abs(a - b), 0) ** 2 / (4 * max(round_, 1e-6))


class Clay:
    """부드럽게 이어지는 덩어리들. blend는 이음매가 번지는 폭, cell은 겉면을 나누는 간격이다.
    blend가 작은 덩어리는 따로 빚어 붙인 듯 이음새가 또렷하고, 색이 다른 덩어리의 경계도 칼로 자른 듯 또렷하다."""

    def __init__(self, color, blend=0.06, cell=0.021):
        self.color, self.blend, self.cell = color, blend, cell
        self._lumps = []
        self._cuts = []
        self._low, self._high = np.full(3, 9.0), np.full(3, -9.0)

    def _put(self, distance, low, high, color, blend, carve=False, trim=None, edge=0.03):
        blend = self.blend if blend is None else blend
        low, high = np.array(low, dtype=float), np.array(high, dtype=float)
        margin = blend + 0.07

        def near(p, total):
            # 멀리 떨어진 점은 상자까지의 거리만 어림한다.
            gap = np.linalg.norm(np.maximum(np.maximum(low - p, p - high), 0), axis=1)
            close = gap < margin
            result = gap + margin
            if close.any():
                there = p[close]
                result[close] = distance(there) if trim is None else _round_max(distance(there), trim(there), edge)
            return result

        self._lumps.append((near, color or self.color, blend, carve))
        if not carve:
            self._low, self._high = np.minimum(self._low, low), np.maximum(self._high, high)
        return self

    def cut(self, function):
        """function(점들)이 양수인 쪽을 칼로 자르듯 잘라 낸다."""
        self._cuts.append(function)
        return self

    def layer(self, regions, color, lift=0.012, edge=None):
        """지금까지 빚은 겉면을 regions 안에서만 lift만큼 도톰하게 덮는다. 줄무늬, 배, 얼굴 무늬처럼 겉에 붙인 조각에 쓴다.
        regions는 안쪽이 음수인 거리 함수(oval 등) 하나 또는 여럿이다."""
        regions = regions if isinstance(regions, (list, tuple)) else [regions]
        edge = lift * 1.6 if edge is None else edge

        def near(p, total):
            region = regions[0](p)
            for other in regions[1:]:
                region = np.minimum(region, other(p))
            return _round_max(total - lift, region, edge)

        self._lumps.append((near, color, 0.0, False))
        return self

    def egg(self, pos, radii, color=None, rot=(0, 0, 0), blend=None, taper=0.0, carve=False, power=2.0, trim=None, edge=0.03):
        """타원체. taper가 양수면 위쪽이, 음수면 아래쪽이 굵어진다. carve면 그만큼 파낸다. power가 2보다 크면 네모에 가깝게 통통해진다.
        trim(점들)이 양수인 쪽은 edge만큼 둥근 모서리로 잘라 낸다."""
        radii = (radii,) * 3 if isinstance(radii, (int, float)) else radii
        center, size, turn = np.array(pos), np.array(radii), np.array(_turn(rot))

        def distance(p):
            local = (p - center) @ turn
            if taper:
                wide = np.clip(1 + taper * local[:, 2] / size[2], 0.25, 2.0)
                local = local / np.stack([wide, wide, np.ones_like(wide)], axis=1)
            part = np.maximum(1e-6, np.abs(local / size))
            near = (part ** power).sum(axis=1) ** (1 / power)
            slope = np.linalg.norm((part / near[:, None]) ** (power - 1) / size, axis=1)
            return (near - 1) / np.maximum(1e-6, slope)

        # 돌린 덩어리도 모두 들어가는 상자
        reach = np.abs(turn) @ (size * np.array([1 + abs(taper), 1 + abs(taper), 1.0]))
        return self._put(distance, center - reach, center + reach, color, blend, carve, trim, edge)

    def limb(self, points, radii, color=None, blend=None, steps=12, flat=None, trim=None, edge=0.03):
        """점들을 잇는 팔, 다리, 꼬리. radii는 점마다의 굵기(하나면 모두 같게)다. flat(x, y, z)은 납작하게 누르는 배율이다."""
        radii = [radii] * len(points) if isinstance(radii, (int, float)) else list(radii)
        line = [np.array(p) for p in (smooth(points, steps) if len(points) > 2 else points)]
        # 굵기도 꺾이지 않고 부드럽게 바뀐다.
        bends = [p.x for p in smooth([(r, 0, 0) for r in radii], 8)] if len(radii) > 2 else radii
        sizes = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(bends)), bends)
        press = np.array(flat or (1.0, 1.0, 1.0))
        middle = line[0]

        def distance(p):
            p = middle + (p - middle) / press
            best = None
            for a, b, ra, rb in zip(line, line[1:], sizes, sizes[1:]):
                a, b = middle + (a - middle) / press, middle + (b - middle) / press
                way = b - a
                t = np.clip((p - a) @ way / max(1e-9, way @ way), 0, 1)
                d = np.linalg.norm(p - a - t[:, None] * way, axis=1) - (ra + (rb - ra) * t)
                best = d if best is None else np.minimum(best, d)
            return best * press.min()

        reach = max(radii) * max(1.0, press.max())
        return self._put(distance, np.min(line, axis=0) - reach, np.max(line, axis=0) + reach, color, blend, trim=trim, edge=edge)

    def box(self, pos, size, color=None, radius=0.08, rot=(0, 0, 0), blend=None, taper=0.0, carve=False, trim=None):
        """모서리가 둥근 상자. size는 전체 길이다."""
        center, half, turn = np.array(pos), np.array(size) / 2, np.array(_turn(rot))

        def distance(p):
            local = (p - center) @ turn
            if taper:
                wide = np.clip(1 + taper * local[:, 2] / half[2], 0.3, 2.0)
                local = local / np.stack([wide, wide, np.ones_like(wide)], axis=1)
            gap = np.abs(local) - (half - radius)
            return np.linalg.norm(np.maximum(gap, 0), axis=1) + np.minimum(gap.max(axis=1), 0) - radius

        reach = float(np.linalg.norm(half)) * (1 + abs(taper))
        return self._put(distance, center - reach, center + reach, color, blend, carve, trim)

    def turned(self, pos, radii, profile, color=None, rot=(0, 0, 0), blend=None, trim=None, edge=0.03):
        """세로축을 돌려 깎은 모양. profile(z)은 높이(-1~1)마다의 굵기다(Skin과 같다)."""
        center, size, turn = np.array(pos), np.array(radii), np.array(_turn(rot))
        levels = np.linspace(-1, 1, 400)
        table = np.array([profile(z) for z in levels])
        wide = min(size[0], size[1])
        # 비스듬한 옆면에서도 거리가 맞도록 기울기로 나눈다.
        slopes = np.sqrt(1 + np.clip(np.gradient(table, levels) * wide / size[2], -6, 6) ** 2)

        def distance(p):
            local = (p - center) @ turn / size
            around = np.hypot(local[:, 0], local[:, 1]) - np.interp(local[:, 2], levels, table)
            return np.maximum(around * wide / np.interp(local[:, 2], levels, slopes), (np.abs(local[:, 2]) - 1) * size[2])

        reach = np.abs(turn) @ (size * max(1.0, table.max()))
        return self._put(distance, center - reach, center + reach, color, blend, trim=trim, edge=edge)

    def donut(self, pos, radius, thick, color=None, blend=None, carve=False, trim=None):
        """구멍이 앞을 보는 도넛"""
        center = np.array(pos)

        def distance(p):
            local = p - center
            return np.hypot(np.hypot(local[:, 0], local[:, 2]) - radius, local[:, 1]) - thick

        reach = np.array([radius + thick, thick, radius + thick])
        return self._put(distance, center - reach, center + reach, color, blend, carve, trim)

    def _field(self, p):
        """겉면까지의 거리와, 덩어리마다 그때까지 쌓은 겉면보다 얼마나 안쪽에 있는지(음수면 그 덩어리가 겉에 드러난다)"""
        total, leads = None, []
        for part, _, blend, carve in self._lumps:
            d = part(p, total)
            if total is None:
                total = d
                leads.append(np.full(len(p), -1.0))
            elif carve:
                total = _round_max(total, -d, blend)
            else:
                leads.append(d - total)
                total = np.minimum(total, d) - np.maximum(blend - np.abs(total - d), 0) ** 2 / (4 * max(blend, 1e-6))
        for function in self._cuts:
            # 잘린 가장자리는 둥글다.
            total = _round_max(total, function(p), 0.024)
        return total, np.stack(leads, axis=1)

    def distance(self, p):
        """겉면까지의 거리"""
        return self._field(p)[0]

    def _slope(self, p, step=0.004):
        result = np.stack([self.distance(p + np.eye(3)[i] * step) - self.distance(p - np.eye(3)[i] * step) for i in range(3)], axis=1)
        return result / (2 * step)

    def _settle(self, points, times=3):
        """점들을 겉면 위로 옮긴다."""
        for _ in range(times):
            slope = self._slope(points)
            size = np.maximum(0.3, (slope ** 2).sum(axis=1))
            points = points - slope * np.clip(self.distance(points) / size, -self.cell, self.cell)[:, None]
        return points

    def _even(self, points, faces, times=4):
        """겉면을 벗어나지 않게 점들의 간격을 고르게 하여 빛이 얼룩지지 않게 한다."""
        a = np.concatenate([[face[i] for face in faces] for i in range(4)])
        b = np.concatenate([[face[(i + 1) % 4] for face in faces] for i in range(4)])
        count = np.maximum(1, np.bincount(a, minlength=len(points)) + np.bincount(b, minlength=len(points)))[:, None]
        for _ in range(times):
            total = np.zeros_like(points)
            np.add.at(total, a, points[b])
            np.add.at(total, b, points[a])
            points = self._settle(points * 0.5 + total / count * 0.5, 1)
        return self._settle(points, 2)

    def _trace(self, points, rims, step=0.002):
        """색의 경계 위에 있는 점(rims: 점의 번호 → 경계를 이루는 덩어리)을 경계와 겉면이 만나는 선 위로 옮긴다."""
        where, late = np.array(list(rims.keys()), dtype=int), np.array(list(rims.values()), dtype=int)
        lead = lambda p: self._field(p)[1][np.arange(len(late)), late]
        for _ in range(4 if len(where) else 0):
            spots = points[where]
            way = np.stack([lead(spots + np.eye(3)[i] * step) - lead(spots - np.eye(3)[i] * step) for i in range(3)], axis=1) / (2 * step)
            move = -way * (lead(spots) / np.maximum(0.05, (way ** 2).sum(axis=1)))[:, None]
            far = np.linalg.norm(move, axis=1, keepdims=True)
            points[where] = self._settle(spots + move * np.minimum(1, self.cell * 0.3 / np.maximum(far, 1e-9)), 1)
        return self._settle(points, 1)

    def build(self, gloss=False, paint=None):
        """겉면을 만든다. paint(점들)로 점마다의 색(#rrggbb)을 직접 정할 수도 있다."""
        points, faces = _net(self.distance, self._low - 0.08, self._high + 0.08, self.cell)
        points = self._even(self._settle(points), faces)
        solid = [(color, blend) for _, color, blend, carve in self._lumps if not carve]
        # 같은 색으로 넓게 이어진 덩어리는 한 조각으로 보고, 나머지는 경계를 따라 면을 나눈다.
        piece = np.array([0 if i == 0 or color == solid[0][0] and blend >= 0.03 else i for i, (color, blend) in enumerate(solid)])
        points, faces, owners, rims = _carve_up(points, faces, self._field(points)[1], piece, self.cell, lambda p: self._field(p)[1])
        points = self._trace(points, rims)
        if paint:
            shades = np.array([lib.linear(color) for color in paint(points)])
            colors = [tuple(shades[list(face)].mean(axis=0)) for face in faces]
        else:
            colors = [lib.linear(solid[owner][0]) for owner in owners]
        bm = bmesh.new()
        verts = [bm.verts.new(p) for p in points]
        self._faces = []
        shown = []
        for face, color in zip(faces, colors):
            try:
                bm.faces.new([verts[i] for i in face])
            except ValueError:
                continue
            self._faces.append(tuple(face))
            shown.append(color)
        bm.verts.index_update()
        self.part = lib._add(bm, None, gloss, colors=shown)
        self._read()
        return self

    def _read(self):
        """만든 겉면을 얼굴을 놓을 수 있게 읽어 둔다."""
        vertices = self.part.data.vertices
        self._points = [v.co.copy() for v in vertices]
        self._normals = [v.normal.copy() for v in vertices]
        self.tree = BVHTree.FromPolygons(self._points, self._faces)

    def press(self, spots):
        """겉면을 누른다. spots는 [자리, 바깥 방향, 반지름, 깊이]들이다. 깊이가 음수면 부풀린다."""
        points = np.array(self._points)
        normals = np.array(self._normals)
        for spot, out, radius, depth in spots:
            out = np.array(out)
            near = np.linalg.norm(points - np.array(spot), axis=1) / radius
            fall = np.where((near < 1) & (normals @ out > 0.1), (1 - np.minimum(near, 1) ** 2) ** 2, 0)
            points = points - out * (depth * fall)[:, None]
        self.part.data.vertices.foreach_set("co", points.astype(np.float32).ravel())
        self.part.data.update()
        self._read()

    def dye(self, spot, out, right, up, wide, high, color, much=1.0):
        """겉면을 가운데가 짙고 가장자리로 번지는 색으로 물들인다."""
        away = np.array(self._points) - np.array(spot)
        near = np.hypot(away @ np.array(right) / wide, away @ np.array(up) / high)
        fall = np.where((np.array(self._normals) @ np.array(out) > 0.1) & (np.abs(away @ np.array(out)) < max(wide, high)), np.clip(1.25 - near * 1.25, 0, 1), 0)
        fall = (fall * fall * (3 - 2 * fall) * much)[corners(self.part.data)][:, None]
        data = self.part.data.color_attributes["Col"].data
        values = np.empty(len(data) * 4, dtype=np.float32)
        data.foreach_get("color", values)
        values = values.reshape(-1, 4)
        values[:, :3] = values[:, :3] * (1 - fall) + np.array(lib.linear(color)) * fall
        data.foreach_set("color", values.ravel())

    def face(self, center, yaw=0.0, pitch=0.0, roll=0.0):
        """center에서 yaw(양수면 오른쪽), pitch(양수면 아래)만큼 돌고 roll만큼 기울인 얼굴의 겉면."""
        return Gaze(self, center, (pitch, roll, yaw))


def corners(mesh):
    """면의 모서리마다 그 자리에 있는 점의 번호"""
    result = np.empty(len(mesh.loops), dtype=np.int32)
    mesh.loops.foreach_get("vertex_index", result)
    return result


# ---------------------------------------------------------------- 겉에 덮는 조각의 모양(Clay.layer)
def oval(x, z, wide, high, power=2.0, y=0.02):
    """앞에서 본 (x, z)에 놓은 타원. y보다 앞쪽만 덮는다. power가 2보다 크면 네모에 가깝다."""
    size = np.array([wide, high])

    def region(p):
        part = np.maximum(1e-6, np.abs((p[:, (0, 2)] - np.array([x, z])) / size))
        near = (part ** power).sum(axis=1) ** (1 / power)
        slope = np.linalg.norm((part / near[:, None]) ** (power - 1) / size, axis=1)
        return np.maximum((near - 1) / np.maximum(1e-6, slope), p[:, 1] - y)

    return region


def scatter(count):
    """공 위에 고르게 흩어진 방향들"""
    golden = math.pi * (3 - math.sqrt(5))
    result = []
    for i in range(count):
        z = 1 - (i + 0.5) / count * 2
        r = math.sqrt(1 - z * z)
        result.append((math.cos(i * golden) * r, math.sin(i * golden) * r, z))
    return result


def lean(rot, pivot=(0, 0, 0), start=0):
    """지금까지 만든 것을 통째로 기울인다. start를 주면 그 번호 뒤에 만든 것만 기울인다."""
    turn = _turn(rot).to_4x4()
    move = Matrix.Translation(Vector(pivot)) @ turn @ Matrix.Translation(-Vector(pivot))
    for part in lib._parts[start:]:
        part.data.transform(move)
    if not start:
        lib._eyes[:] = [move @ eye for eye in lib._eyes]


def _smoothstep(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def settle(parts, tilt=0.0, sag=0.6):
    """고개를 tilt도 기울이고, 바닥에 닿는 곳을 무게로 누른다. 붙어 있는 눈과 옷도 함께 움직인다.
    sag는 눌리는 정도다."""
    clouds = [np.empty(len(part.data.vertices) * 3, dtype=np.float32) for part in parts]
    for part, cloud in zip(parts, clouds):
        part.data.vertices.foreach_get("co", cloud)
    low = min(cloud[2::3].min() for cloud in clouds)
    z, wide, deep, y, x, head = lib._neck
    neck = np.array([x, y, z])
    top = np.array([[*head, lib.crown([part.data for part in parts], *head)]])

    def move(p):
        # 목에서부터 고개를 기울인다. 목이 없는 인형은 몸이 통째로 기운다.
        angle = math.radians(tilt) * _smoothstep((p[:, 2] - z + 0.08) / 0.24)
        away = p - neck
        p = np.stack([neck[0] + away[:, 0] * np.cos(angle) + away[:, 2] * np.sin(angle), p[:, 1], neck[2] - away[:, 0] * np.sin(angle) + away[:, 2] * np.cos(angle)], axis=1)
        # 바닥에 닿는 곳은 납작하게 퍼진다.
        up = p[:, 2] - low - 0.012 * sag
        press = _smoothstep(1 - up / 0.16) * 0.035 * sag
        flat = low + (up + np.sqrt(up * up + (0.02 * sag) ** 2)) / 2
        return np.stack([p[:, 0] + (p[:, 0] - x) * press, p[:, 1] + (p[:, 1] - y) * press, np.where(up < 0.2, flat, p[:, 2])], axis=1)

    for part, cloud in zip(parts, clouds):
        part.data.vertices.foreach_set("co", move(cloud.reshape(-1, 3).astype(float)).astype(np.float32).ravel())
        part.data.update()
    if lib._eyes:
        lib._eyes[:] = [Vector(eye) for eye in move(np.array(lib._eyes))]
    spot, over = move(neck[None])[0], move(top)[0]
    lib._neck[:] = [spot[2], wide, deep, spot[1], spot[0], (over[0], over[1])]


def shade(parts, reach=0.24, rays=36, power=1.55, floor=True):
    """점마다 주위가 막힌 정도를 재어 맞닿은 곳에 그늘을 넣는다(앰비언트 오클루전). 그늘은 회색이 아니라 그 색이 짙어진 색이다.
    floor가 거짓이면 바닥에 놓이지 않은 것(머리카락, 옷)으로 보고 바닥이 드리우는 그늘을 빼 준다."""
    points, faces, spans = [], [], []
    for part in parts:
        start = len(points)
        spans.append(start)
        points += [v.co.copy() for v in part.data.vertices]
        faces += [tuple(start + i for i in p.vertices) for p in part.data.polygons]
    tree = BVHTree.FromPolygons(points, faces)
    golden = math.pi * (3 - math.sqrt(5))
    rays_at = [(math.sqrt((i + 0.5) / rays), i * golden) for i in range(rays)]
    rays_at = np.array([(math.cos(a) * r, math.sin(a) * r, math.sqrt(1 - r * r)) for r, a in rays_at])
    ground = min(p.z for p in points) if floor else -9.0
    for part, start in zip(parts, spans):
        mesh = part.data
        count = len(mesh.vertices)
        out = np.empty(count * 3, dtype=np.float32)
        mesh.vertices.foreach_get("normal", out)
        out = out.reshape(-1, 3).astype(float)
        side = np.cross(out, np.where(np.abs(out[:, 2:3]) < 0.9, [[0.0, 0.0, 1.0]], [[1.0, 0.0, 0.0]]))
        side /= np.maximum(1e-6, np.linalg.norm(side, axis=1, keepdims=True))
        other = np.cross(out, side)
        ways = rays_at[None, :, 0:1] * side[:, None] + rays_at[None, :, 1:2] * other[:, None] + rays_at[None, :, 2:3] * out[:, None]
        open_to = np.empty(count)
        for i in range(count):
            origin = points[start + i] + Vector(out[i]) * 0.011
            shut_by = 0.0
            for way in ways[i].tolist():
                hit = tree.ray_cast(origin, way, reach)[3]
                if hit is not None:
                    shut_by += 1 - (hit / reach) ** 1.5
                elif way[2] < 0 and origin.z - ground < -way[2] * 0.2:
                    # 바닥도 조금 가린다.
                    shut_by += 0.45
            open_to[i] = 1 - shut_by / rays
        # 이웃한 점과 고르게 섞어 얼룩을 없앤다.
        edges = np.empty(len(mesh.edges) * 2, dtype=np.int32)
        mesh.edges.foreach_get("vertices", edges)
        a, b = edges.reshape(-1, 2).T
        for _ in range(4):
            total, times = open_to * 1.0, np.ones(count)
            np.add.at(total, a, open_to[b])
            np.add.at(total, b, open_to[a])
            np.add.at(times, a, 1)
            np.add.at(times, b, 1)
            open_to = total / times
        light = np.clip(open_to, 0.12, 1)[corners(mesh)][:, None] ** power
        data = mesh.color_attributes["Col"].data
        values = np.empty(len(data) * 4, dtype=np.float32)
        data.foreach_get("color", values)
        values = values.reshape(-1, 4)
        tone = np.clip(values[:, :3], 0, 1)
        bounce = ((light * (2.0404 * tone - 0.3324) - 4.7951 * tone + 0.6417) * light + 2.7552 * tone + 0.6903) * light
        # 여러 번 튕긴 빛을 흉내 내어 밝은 색의 그늘은 덜 어둡게 한다.
        values[:, :3] = tone * (light * 0.5 + np.maximum(light, bounce) * 0.5)
        data.foreach_set("color", values.ravel())


def _net(function, low, high, cell):
    """거리 함수의 0인 곳을 네모 그물로 만든다."""
    count = np.ceil((high - low) / cell).astype(int) + 1
    axes = [low[i] + np.arange(count[i]) * cell for i in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)
    values = function(grid.reshape(-1, 3)).reshape(count)
    corners = [(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)]
    size = tuple(count - 1)
    at = lambda c: values[c[0]:c[0] + size[0], c[1]:c[1] + size[1], c[2]:c[2] + size[2]]
    total, hits = np.zeros((*size, 3)), np.zeros(size)
    for a in corners:
        for axis in range(3):
            if a[axis]:
                continue
            b = tuple(1 if i == axis else a[i] for i in range(3))
            va, vb = at(a), at(b)
            cross = (va < 0) != (vb < 0)
            t = np.where(cross, va / np.where(cross, va - vb, 1), 0)
            for i in range(3):
                total[..., i] += np.where(cross, a[i] + (t if i == axis else 0), 0)
            hits += cross
    live = hits > 0
    index = np.full(size, -1)
    index[live] = np.arange(live.sum())
    base = np.stack(np.meshgrid(*[np.arange(s) for s in size], indexing="ij"), axis=-1)
    points = low + (base[live] + total[live] / hits[live][:, None]) * cell
    faces = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        first = np.take(values, range(count[axis] - 1), axis=axis) < 0
        second = np.take(values, range(1, count[axis]), axis=axis) < 0
        for flip, where in ((False, first & ~second), (True, ~first & second)):
            for spot in np.argwhere(where):
                if spot[u] == 0 or spot[v] == 0 or spot[u] >= size[u] or spot[v] >= size[v]:
                    continue
                quad = []
                for du, dv in ((1, 1), (0, 1), (0, 0), (1, 0)):
                    cell_at = list(spot)
                    cell_at[u] -= du
                    cell_at[v] -= dv
                    quad.append(int(index[tuple(cell_at)]))
                faces.append(quad[::-1] if flip else quad)
    return points, faces


def _carve_up(points, faces, leads, piece, cell, field):
    """덩어리의 경계가 지나는 면을 경계를 따라 나눈다. [점들, 면들, 면마다 겉에 드러난 덩어리, 경계 위의 점들]을 돌려준다."""
    def top(leads):
        shown = leads < 0
        return leads.shape[1] - 1 - np.argmax(shown[:, ::-1], axis=1)

    owner = top(leads)
    if len(set(piece)) == 1:
        return points, faces, owner[[face[0] for face in faces]], {}
    # 경계에 아주 가까운 점은 경계 위로 옮겨 가느다란 조각이 생기지 않게 한다.
    step = 0.002
    slopes = np.stack([field(points + np.eye(3)[i] * step) - field(points - np.eye(3)[i] * step) for i in range(3)], axis=2) / (2 * step)
    edges = {tuple(sorted((a, b))) for face in faces for a, b in zip(face, face[1:] + face[:1]) if piece[owner[a]] != piece[owner[b]]}
    near, rims = {}, {}
    for a, b in edges:
        late = max(owner[a], owner[b])
        for i in (a, b):
            way = slopes[i, late]
            size = way @ way
            if size < 1e-4:
                continue
            move = -way * leads[i, late] / size
            far = math.sqrt(move @ move)
            if far < cell * 0.3 and (i not in near or far < near[i][0]):
                near[i] = (far, move)
                rims[i] = late
    points = points.copy()
    for i, (_, move) in near.items():
        points[i] += move
    extra, cuts = [], {}

    def crossing(a, b):
        key = (min(a, b), max(a, b))
        if key not in cuts:
            late = max(owner[a], owner[b])
            fa, fb = leads[key[0], late], leads[key[1], late]
            t = min(0.9, max(0.1, fa / (fa - fb))) if abs(fa - fb) > 1e-9 else 0.5
            cuts[key] = len(points) + len(extra)
            rims[cuts[key]] = late
            extra.append(points[key[0]] * (1 - t) + points[key[1]] * t)
        return cuts[key]

    result, owners = [], []
    for face in faces:
        kinds = {piece[owner[i]] for i in face}
        if len(kinds) == 1:
            result.append(face)
            owners.append(owner[face[0]])
            continue
        # 면의 둘레를 돌며 경계 위의 점(None)을 끼워 넣는다.
        loop = []
        for a, b in zip(face, face[1:] + face[:1]):
            loop.append((a, None if a in near else owner[a]))
            if a not in near and b not in near and piece[owner[a]] != piece[owner[b]]:
                loop.append((crossing(a, b), None))
        marks = [i for i, (_, kind) in enumerate(loop) if kind is None]
        inside = {piece[kind] for _, kind in loop if kind is not None}
        if len(inside) < 2:
            if inside:
                kind = next(kind for _, kind in loop if kind is not None)
            else:
                kind = top(field(points[list(face)].mean(axis=0)[None]))[0]
            result.append([i for i, _ in loop])
            owners.append(kind)
            continue
        if len(marks) > 2:
            middle = len(points) + len(extra)
            extra.append(points[list(face)].mean(axis=0))
        for first, last in zip(marks, marks[1:] + [marks[0] + len(loop)]):
            part = [loop[i % len(loop)] for i in range(first, last + 1)]
            shown = [kind for _, kind in part if kind is not None]
            corners_ = [i for i, _ in part] + ([middle] if len(marks) > 2 else [])
            if len(corners_) < 3:
                continue
            result.append(corners_)
            owners.append(shown[0] if shown else owner[part[0][0]] if part[0][0] < len(owner) else owner[face[0]])
    return np.concatenate([points, np.array(extra)]) if extra else points, result, owners, rims


class Gaze(Skin):
    """빚은 몸의 겉면을 얼굴이 보는 쪽에서 본 것. 자리는 겉면 위의 점으로 나타낸다."""

    def __init__(self, clay, center, rot):
        super().__init__(center, (1, 1, 1), rot=rot)
        self.clay = clay

    def front(self, x, z):
        start = self.center + self.turn @ Vector((x, -3, z))
        hit = self.clay.tree.ray_cast(start, self.turn @ Vector((0, 1, 0)))[0]
        return tuple(hit or self.clay.tree.find_nearest(self.center + self.turn @ Vector((x, 0, z)))[0])

    def at(self, *point):
        return Vector(point)

    def dent(self, spots):
        """얼굴의 (x, z, 반지름, 깊이)들을 눌러 눈, 코, 입이 들어앉을 자리를 만든다."""
        places = []
        for x, z, radius, depth in spots:
            way = self.front(x, z)
            places.append((way, self.frame(*way)[2], radius, depth))
        self.clay.press(places)

    def dye(self, x, z, wide, high, color, much=1.0):
        way = self.front(x, z)
        right, up, out = self.frame(*way)
        self.clay.dye(way, out, right, up, wide, high, color, much)
        return True

    def wrap(self, point):
        return tuple(self.clay.tree.find_nearest(point)[0])

    def frame(self, *point):
        point = Vector(point)
        near, _, index, _ = self.clay.tree.find_nearest(point)
        corners = self.clay._faces[index]
        weights = poly_3d_calc([self.clay._points[i] for i in corners], near)
        out = Vector()
        for i, weight in zip(corners, weights):
            out += self.clay._normals[i] * weight
        out.normalize()
        up = self.turn @ Vector((0, 0, 1))
        if abs(up.dot(out)) > 0.97:
            up = self.turn @ Vector((0, 1, 0))
        right = up.cross(out).normalized()
        return right, out.cross(right), out
