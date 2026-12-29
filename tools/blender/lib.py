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

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
_parts = []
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


def _add(bm, color, gloss=False, matrix=None, flat=False):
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
    rgba = (*linear(color), 0.0 if gloss else 1.0)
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
        for loop, tip, outward in ((rings[0], points[0], points[0] - points[1]), (rings[-1], points[-1], points[-1] - points[-2])):
            size = thickness * (taper(0 if loop is rings[0] else 1) if taper else 1.0)
            center = bm.verts.new(tip + outward.normalized() * size * 0.7)
            for k in range(sides):
                bm.faces.new((loop[k], loop[(k + 1) % sides], center))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    return _add(bm, color, gloss, matrix)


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


def surface(center, radii, x, z, out=0.0):
    """타원체 앞면에서 (x, z)에 해당하는 점. x와 z는 중심에서 잰 거리."""
    inside = max(0.0, 1 - (x / radii[0]) ** 2 - (z / radii[2]) ** 2)
    return (center[0] + x, center[1] - radii[1] * math.sqrt(inside) - out, center[2] + z)


INK = "#3a2f3d"
BLUSH = "#ff9fb2"


def face(center, radii, spread=0.15, height=0.0, eye=0.045, mouth="w", blush=True, mouth_drop=0.1, nose=None,
         ink=INK, blush_color=BLUSH, tilt=0):
    for side in (-1, 1):
        x, y, z = surface(center, radii, side * spread, height)
        ball((x, y, z), (eye, eye * 0.55, eye * 1.2), ink, gloss=True, seg=12)
        ball((x - eye * 0.3, y - eye * 0.48, z + eye * 0.5), (eye * 0.32,) * 3, "#ffffff", gloss=True, seg=8)
        if blush:
            px, py, pz = surface(center, radii, side * (spread + eye * 1.9), height - eye * 1.9)
            yaw = math.degrees(math.atan2(px - center[0], center[1] - py))
            ball((px, py, pz), (eye * 1.05, eye * 0.3, eye * 0.7), blush_color, rot=(0, 0, yaw), seg=10)
    x, y, z = surface(center, radii, 0, height - mouth_drop, 0.004)
    if nose:
        ball((0, y, z + eye * 0.9), (eye * 0.75, eye * 0.5, eye * 0.5), nose, gloss=True, seg=10)
    width = eye * 0.62
    if mouth == "w":
        for side in (-1, 1):
            arc((side * width, y, z), width, eye * 0.16, ink, 190, 350)
    elif mouth == "smile":
        arc((0, y, z + width), width * 1.6, eye * 0.17, ink, 205, 335)
    elif mouth == "open":
        ball((0, y, z), (eye * 0.7, eye * 0.35, eye * 0.85), "#c4506a", gloss=True, seg=12)
    elif mouth == "line":
        tube([(-width, y, z), (width, y, z)], eye * 0.16, ink, gloss=True, sides=5)


def star_at(pos, size=1.0, smile=True, color="#ffd04f"):
    """웃는 별(스타)."""
    x, y, z = pos
    prism(star_outline(0.55 * size, 0.33 * size), 0.26 * size, color, pos=pos, bevel=0.085 * size, all_edges=True, gloss=True)
    if smile:
        face((x, y, z), (0.6 * size, 0.135 * size, 0.6 * size), spread=0.12 * size, height=0.0, eye=0.042 * size, mouth="smile", mouth_drop=0.1 * size)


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
    export([obj], name, folder)
    return obj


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
                              export_animations=False, export_apply=False)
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
