"""찰흙처럼 덩어리를 이어 붙여 인형의 몸을 빚는 도구.

덩어리(Clay)는 만나는 곳이 부드럽게 이어진다. 얼굴은 Clay.face가 돌려주는 겉면(Gaze)에 그리며(faces.py),
고개를 돌리거나 기울인 얼굴에도 눈, 코, 입을 앞에서 본 (x, z)로 놓을 수 있다.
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


class Clay:
    """부드럽게 이어지는 덩어리들. blend는 이음매가 번지는 폭, cell은 겉면을 나누는 간격이다."""

    def __init__(self, color, blend=0.06, cell=0.025):
        self.color, self.blend, self.cell = color, blend, cell
        self._lumps = []
        self._bump = None
        self._low, self._high = np.full(3, 9.0), np.full(3, -9.0)

    def _put(self, distance, low, high, color, blend, carve=False):
        self._lumps.append((distance, color or self.color, self.blend if blend is None else blend, carve))
        if not carve:
            self._low, self._high = np.minimum(self._low, low), np.maximum(self._high, high)
        return self

    def egg(self, pos, radii, color=None, rot=(0, 0, 0), blend=None, taper=0.0, carve=False):
        """타원체. taper가 양수면 위쪽이, 음수면 아래쪽이 굵어진다. carve면 그만큼 파낸다."""
        radii = (radii,) * 3 if isinstance(radii, (int, float)) else radii
        center, size, turn = np.array(pos), np.array(radii), np.array(_turn(rot))

        def distance(p):
            local = (p - center) @ turn
            if taper:
                wide = np.clip(1 + taper * local[:, 2] / size[2], 0.25, 2.0)
                local = local / np.stack([wide, wide, np.ones_like(wide)], axis=1)
            near = np.linalg.norm(local / size, axis=1)
            return near * (near - 1) / np.maximum(1e-6, np.linalg.norm(local / size ** 2, axis=1))

        reach = max(radii) * (1 + abs(taper))
        return self._put(distance, center - reach, center + reach, color, blend, carve)

    def limb(self, points, radii, color=None, blend=None, steps=4, flat=None):
        """점들을 잇는 팔, 다리, 꼬리. radii는 점마다의 굵기(하나면 모두 같게)다. flat(x, y, z)은 납작하게 누르는 배율이다."""
        radii = [radii] * len(points) if isinstance(radii, (int, float)) else list(radii)
        line = [np.array(p) for p in (smooth(points, steps) if len(points) > 2 else points)]
        sizes = np.interp(np.linspace(0, len(radii) - 1, len(line)), range(len(radii)), radii)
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

        reach = max(radii)
        return self._put(distance, np.min(line, axis=0) - reach, np.max(line, axis=0) + reach, color, blend)

    def box(self, pos, size, color=None, radius=0.08, rot=(0, 0, 0), blend=None, taper=0.0, carve=False):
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
        return self._put(distance, center - reach, center + reach, color, blend, carve)

    def shape(self, distance, low, high, color=None, blend=None, carve=False):
        """거리 함수를 직접 준 덩어리"""
        return self._put(distance, np.array(low), np.array(high), color, blend, carve)

    def donut(self, pos, radius, thick, color=None, blend=None, carve=False):
        """구멍이 앞을 보는 도넛"""
        center = np.array(pos)

        def distance(p):
            local = p - center
            return np.hypot(np.hypot(local[:, 0], local[:, 2]) - radius, local[:, 1]) - thick

        reach = np.array([radius + thick, thick, radius + thick])
        return self._put(distance, center - reach, center + reach, color, blend, carve)

    def bump(self, function):
        """겉면을 밀어내는 정도. function(점들)은 바깥으로 나오는 거리의 배열이다."""
        self._bump = function
        return self

    def distance(self, p):
        total = None
        for part, _, blend, carve in self._lumps:
            d = part(p)
            if total is None:
                total = d
            elif carve:
                total = np.maximum(total, -d) + np.maximum(blend - np.abs(total + d), 0) ** 2 / (4 * max(blend, 1e-6))
            else:
                total = np.minimum(total, d) - np.maximum(blend - np.abs(total - d), 0) ** 2 / (4 * max(blend, 1e-6))
        return total - self._bump(p) if self._bump else total

    def _slope(self, p, step=0.004):
        result = np.stack([self.distance(p + np.eye(3)[i] * step) - self.distance(p - np.eye(3)[i] * step) for i in range(3)], axis=1)
        return result / (2 * step)

    def build(self, gloss=False, soft=0.008, paint=None):
        """겉면을 만든다. soft는 색이 다른 덩어리 사이에서 색이 번지는 폭이다. paint(점들)로 점마다의 색(#rrggbb)을 직접 정할 수도 있다."""
        points, faces = _net(self.distance, self._low - 0.08, self._high + 0.08, self.cell)
        for _ in range(3):
            slope = self._slope(points)
            size = np.maximum(0.3, (slope ** 2).sum(axis=1))
            points = points - slope * np.clip(self.distance(points) / size, -self.cell, self.cell)[:, None]
        parts = [(part, color) for part, color, _, carve in self._lumps if not carve]
        gaps = np.stack([part(points) for part, _ in parts], axis=1)
        weights = np.exp(-(gaps - gaps.min(axis=1, keepdims=True)) / soft)
        shades = np.array([lib.linear(color) for _, color in parts])
        colors = (weights[:, :, None] * shades[None]).sum(axis=1) / weights.sum(axis=1, keepdims=True)
        if paint:
            colors = [lib.linear(color) for color in paint(points)]
        bm = bmesh.new()
        verts = [bm.verts.new(p) for p in points]
        for face in faces:
            bm.faces.new([verts[i] for i in face])
        bm.verts.index_update()
        bm.normal_update()
        self._points = [v.co.copy() for v in bm.verts]
        self._normals = [v.normal.copy() for v in bm.verts]
        self._faces = [tuple(f) for f in faces]
        self.tree = BVHTree.FromPolygons(self._points, self._faces)
        lib._add(bm, None, gloss, colors=[tuple(c) for c in colors])
        return self

    def face(self, center, yaw=0.0, pitch=0.0, roll=0.0):
        """center에서 yaw(양수면 오른쪽), pitch(양수면 아래)만큼 돌고 roll만큼 기울인 얼굴의 겉면."""
        return Gaze(self, center, (pitch, roll, yaw))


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
