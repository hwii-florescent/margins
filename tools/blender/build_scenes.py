#!/usr/bin/env python3
"""Build THE MARGINS 3D concept scenes in Blender and render them.

Runs with Blender's Python module (pip package `bpy`) or inside Blender:

    python3 -m venv .venv-blender && .venv-blender/bin/pip install bpy
    .venv-blender/bin/python tools/blender/build_scenes.py --scene ch1
    .venv-blender/bin/python tools/blender/build_scenes.py --scene lineup

Every color comes from design/palettes.json, so the 3D look stays in sync
with the design tokens. Output: a .blend in art-source/blender/ and a PNG
render in design/renders/.
"""
import argparse
import json
import math
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
PALETTE = json.loads((ROOT / "design" / "palettes.json").read_text())


# ---------------------------------------------------------------------------
# Colors
# ---------------------------------------------------------------------------
def _token_index():
    idx = {}
    for group in ("core", "players"):
        for s in PALETTE[group]["swatches"]:
            idx[s["token"]] = s["hex"]
    for ch in PALETTE["chapters"]:
        for s in ch["swatches"]:
            idx[f'{ch["id"]}.{s["name"]}'] = s["hex"]
    return idx


TOKENS = _token_index()


def c(token):
    """Look up a palette token, e.g. c('wren') or c('ch1.Grass Crayon')."""
    return TOKENS[token]


def srgb_to_linear(hex_color):
    h = hex_color.lstrip("#")
    out = []
    for i in (0, 2, 4):
        v = int(h[i:i + 2], 16) / 255
        out.append(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4)
    return out


def shade(hex_color, factor):
    """Lighten (>1) or darken (<1) a hex color, returned as linear RGB."""
    lin = srgb_to_linear(hex_color)
    if factor >= 1:
        return [v + (1 - v) * (factor - 1) for v in lin]
    return [v * factor for v in lin]


# ---------------------------------------------------------------------------
# Materials
# ---------------------------------------------------------------------------
_MATS = {}


def _principled(m):
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def _enable_nodes(idblock):
    """Blender < 5 needs use_nodes; 5.x always uses nodes and warns about the flag."""
    if bpy.app.version < (5, 0, 0):
        idblock.use_nodes = True


def material(name, hex_color, crayon=True, emission=0.0, rough=0.95, stroke_scale=14.0, swirl=None):
    """Matte 'crayon' material: wax-stroke bands of slightly lighter/darker color."""
    key = (name, hex_color, crayon, emission, swirl)
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(name)
    _enable_nodes(m)
    nt, nodes, links = m.node_tree, m.node_tree.nodes, m.node_tree.links
    bsdf = _principled(m)
    bsdf.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.15

    if crayon or swirl:
        coords = nodes.new("ShaderNodeTexCoord")
        wave = nodes.new("ShaderNodeTexWave")
        if swirl:
            wave.wave_type = "RINGS"
            wave.rings_direction = "SPHERICAL"
            wave.inputs["Scale"].default_value = 2.5
            wave.inputs["Distortion"].default_value = 2.0
        else:
            wave.wave_type = "BANDS"
            wave.bands_direction = "DIAGONAL"
            wave.inputs["Scale"].default_value = stroke_scale
            wave.inputs["Distortion"].default_value = 7.0
            wave.inputs["Detail"].default_value = 4.0
        links.new(coords.outputs["Object"], wave.inputs["Vector"])
        ramp = nodes.new("ShaderNodeValToRGB")
        lo = ramp.color_ramp.elements[0]
        hi = ramp.color_ramp.elements[1]
        if swirl:
            ramp.color_ramp.interpolation = "CONSTANT"
            lo.position, hi.position = 0.0, 0.5
            lo.color = (*srgb_to_linear(hex_color), 1)
            hi.color = (*srgb_to_linear(swirl), 1)
        else:
            lo.color = (*shade(hex_color, 0.82), 1)
            hi.color = (*shade(hex_color, 1.12), 1)
        links.new(wave.outputs["Fac"], ramp.inputs["Fac"])
        links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
        if emission:
            links.new(ramp.outputs["Color"], bsdf.inputs["Emission Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*srgb_to_linear(hex_color), 1)
        if emission:
            bsdf.inputs["Emission Color"].default_value = (*srgb_to_linear(hex_color), 1)
    if emission:
        bsdf.inputs["Emission Strength"].default_value = emission
    _MATS[key] = m
    return m


def invisible_material():
    """Fully transparent: the object only shows up as Freestyle (dotted) lines."""
    if "Outline-Only" in bpy.data.materials:
        return bpy.data.materials["Outline-Only"]
    m = bpy.data.materials.new("Outline-Only")
    _enable_nodes(m)
    nodes, links = m.node_tree.nodes, m.node_tree.links
    out = next(n for n in nodes if n.type == "OUTPUT_MATERIAL")
    for n in list(nodes):
        if n.type != "OUTPUT_MATERIAL":   # bpy wrappers aren't identity-stable; compare by type
            nodes.remove(n)
    transparent = nodes.new("ShaderNodeBsdfTransparent")
    links.new(transparent.outputs["BSDF"], out.inputs["Surface"])
    return m


# ---------------------------------------------------------------------------
# Primitive helpers (each returns the new object, already in `collection`)
# ---------------------------------------------------------------------------
_COLLECTION = None


def use_collection(name):
    global _COLLECTION
    coll = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if coll.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(coll)
    _COLLECTION = coll
    return coll


def _finish(obj, mat, smooth=False, parent=None):
    if _COLLECTION is not None:
        for coll in list(obj.users_collection):
            coll.objects.unlink(obj)
        _COLLECTION.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    if parent is not None:
        obj.parent = parent
    return obj


def sphere(loc, r, mat, scale=(1, 1, 1), parent=None, segments=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=segments // 2, radius=r, location=loc)
    obj = bpy.context.active_object
    obj.scale = scale
    return _finish(obj, mat, smooth=True, parent=parent)


def cylinder(loc, r, depth, mat, rot=(0, 0, 0), parent=None, verts=32, smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    return _finish(bpy.context.active_object, mat, smooth=smooth, parent=parent)


def cone(loc, r1, r2, depth, mat, rot=(0, 0, 0), parent=None, verts=32, smooth=True):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    return _finish(bpy.context.active_object, mat, smooth=smooth, parent=parent)


def box(loc, size, mat, bevel=0.08, rot=(0, 0, 0), parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 3
    return _finish(obj, mat, parent=parent)


def text(body, loc, size, mat, rot=(math.radians(90), 0, 0), extrude=0.02):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.data.body = body
    obj.data.size = size
    obj.data.extrude = extrude
    obj.data.align_x = "CENTER"
    return _finish(obj, mat)


def empty(name, loc=(0, 0, 0), yaw_deg=0.0):
    obj = bpy.data.objects.new(name, None)
    (_COLLECTION or bpy.context.scene.collection).objects.link(obj)
    obj.location = loc
    obj.rotation_euler = (0, 0, math.radians(yaw_deg))
    return obj


def place(root, loc, yaw_deg):
    root.location = loc
    root.rotation_euler = (0, 0, math.radians(yaw_deg))


# ---------------------------------------------------------------------------
# Characters. Built facing +X at the origin, then moved via their root empty.
# Shape language: Wren = triangles, Ollie = circles (see docs/03-art-direction.md).
# ---------------------------------------------------------------------------
def legs_and_eyes(root, eye_z, ink, skin_eye):
    for y in (-0.09, 0.09):
        cylinder((0, y, 0.16), 0.035, 0.32, ink, parent=root)
        sphere((0.02, y, 0.03), 0.06, ink, scale=(1.6, 1, 0.6), parent=root)
    for y in (-0.08, 0.08):
        sphere((0.215, y, eye_z), 0.032, skin_eye, parent=root)


def build_wren(holding_crayon=True):
    root = empty("Wren")
    ink = material("Graphite", c("graphite"), crayon=False)
    skin = material("Head Paper", c("paper"), stroke_scale=6)
    body = material("Wren Tangerine", c("wren"))
    hair = material("Wren Ember", c("wrenDeep"))
    legs_and_eyes(root, 1.27, ink, ink)
    cone((0, 0, 0.67), 0.31, 0.05, 0.7, body, parent=root)                 # triangle body
    sphere((0, 0, 1.24), 0.24, skin, parent=root)                         # head
    for (x, y, z, rx, ry) in [(-0.04, -0.11, 1.42, -0.5, -0.3), (-0.02, 0, 1.47, 0, -0.35), (-0.04, 0.11, 1.42, 0.5, -0.3)]:
        cone((x, y, z), 0.085, 0.0, 0.24, hair, rot=(rx, ry, 0), parent=root)  # pointy bangs
    cylinder((0.02, 0.23, 0.74), 0.03, 0.42, ink, rot=(-0.55, 0, 0), parent=root)   # left arm
    cylinder((0.12, -0.2, 0.78), 0.03, 0.42, ink, rot=(0.35, 0.9, 0), parent=root)  # right arm, reaching
    if holding_crayon:
        crayon_mat = material("Crayon Wax", c("wren"))
        cylinder((0.33, -0.27, 0.66), 0.05, 0.3, crayon_mat, rot=(0, 1.9, 0), parent=root)
        cone((0.48, -0.27, 0.61), 0.05, 0.0, 0.1, crayon_mat, rot=(0, 1.9, 0), parent=root)
    return root


def build_ollie(holding_kazoo=True):
    root = empty("Ollie")
    ink = material("Graphite", c("graphite"), crayon=False)
    skin = material("Head Paper", c("paper"), stroke_scale=6)
    body = material("Ollie Ballpoint", c("ollie"))
    hair = material("Ollie Hair", "#4A3426")
    legs_and_eyes(root, 1.21, ink, ink)
    sphere((0, 0, 0.66), 0.34, body, scale=(1, 1, 1.05), parent=root)     # round body
    sphere((0, 0, 1.18), 0.24, skin, parent=root)                         # head
    for (x, y, z) in [(-0.05, -0.12, 1.36), (-0.02, 0.0, 1.4), (-0.05, 0.12, 1.36), (-0.15, -0.06, 1.3), (-0.15, 0.07, 1.3)]:
        sphere((x, y, z), 0.1, hair, parent=root)                          # curly hair
    cylinder((0.0, 0.3, 0.68), 0.03, 0.4, ink, rot=(-0.45, 0, 0), parent=root)
    cylinder((0.1, -0.24, 0.86), 0.03, 0.36, ink, rot=(0.9, 0.9, 0), parent=root)
    if holding_kazoo:
        kazoo = material("Kazoo", c("ollieLight"), crayon=False, rough=0.5)
        cylinder((0.33, 0.0, 1.1), 0.045, 0.26, kazoo, rot=(0, math.radians(90), 0), parent=root)
        cone((0.5, 0.0, 1.1), 0.075, 0.04, 0.1, kazoo, rot=(0, math.radians(90), 0), parent=root)
    return root


def build_sir_bonk():
    """Crayon knight drawn by 7-year-old Ollie. Only his top half is colored in."""
    root = empty("Sir Bonk")
    ink = material("Graphite", c("graphite"), crayon=False)
    uncolored = material("Uncolored Paper", "#FFFFFF", crayon=False, rough=1.0)
    tunic = material("Bonk Tunic", c("ch1.Apple Red"))
    helmet = material("Bonk Helmet", "#B9BEC6", rough=0.6)
    plume = material("Bonk Plume", c("ch1.Sun Crayon"))
    cardboard = material("Cardboard Sword", c("ch2.Kraft"), stroke_scale=40)
    tape = material("Tape", c("ch2.Packing Tape"), crayon=False, rough=0.4)
    # bottom half: never colored in (white paper, outline only)
    for y in (-0.11, 0.11):
        cylinder((0, y, 0.22), 0.07, 0.44, uncolored, parent=root)
        sphere((0.03, y, 0.04), 0.08, uncolored, scale=(1.5, 1, 0.6), parent=root)
    cylinder((0, 0, 0.6), 0.3, 0.36, uncolored, parent=root)
    # top half: colored in
    cylinder((0, 0, 0.98), 0.31, 0.42, tunic, parent=root)
    sphere((0, 0, 1.2), 0.31, tunic, scale=(1, 1, 0.35), parent=root)
    cylinder((0, 0, 1.45), 0.26, 0.38, helmet, parent=root)                # bucket helmet
    box((0.25, 0, 1.47), (0.04, 0.3, 0.06), ink, bevel=0.01, parent=root)  # visor slit
    sphere((-0.02, 0, 1.75), 0.13, plume, scale=(1.6, 0.6, 1), parent=root)
    cylinder((0.05, 0.36, 1.0), 0.04, 0.42, ink, rot=(-0.4, 0, 0), parent=root)
    cylinder((0.12, -0.32, 1.06), 0.04, 0.36, ink, rot=(0.6, 0.6, 0), parent=root)
    box((0.34, -0.42, 1.55), (0.07, 0.16, 1.0), cardboard, bevel=0.015, rot=(0.25, 0.1, 0), parent=root)
    box((0.34, -0.36, 1.12), (0.09, 0.2, 0.08), tape, bevel=0.01, rot=(0.25, 0.1, 0), parent=root)
    return root


def music_note(loc, scale, mat, tilt=0.2):
    root = empty("Music Note", loc)
    sphere((0, 0, 0), 0.11 * scale, mat, scale=(1.3, 0.6, 1), parent=root)
    cylinder((0.12 * scale, 0, 0.28 * scale), 0.018 * scale, 0.56 * scale, mat, parent=root)
    box((0.2 * scale, 0, 0.5 * scale), (0.16 * scale, 0.03 * scale, 0.1 * scale), mat, bevel=0.01, rot=(0, 0.5, 0), parent=root)
    root.rotation_euler = (0, tilt, math.radians(-40))
    return root


# ---------------------------------------------------------------------------
# Render setup
# ---------------------------------------------------------------------------
def setup_render(res, samples, world_hex, world_strength=0.7):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.transparent_max_bounces = 128
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"   # keep palette colors true
    scene.view_settings.look = "None"

    world = bpy.data.worlds.new("World")
    scene.world = world
    _enable_nodes(world)
    bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*srgb_to_linear(world_hex), 1)
    bg.inputs["Strength"].default_value = world_strength


def setup_freestyle(outline_collection=None):
    """Hand-drawn ink outlines; optional orange dotted outlines for 'Wren's cue' objects."""
    scene = bpy.context.scene
    scene.render.use_freestyle = True
    scene.render.line_thickness_mode = "ABSOLUTE"
    scene.render.line_thickness = 1.0
    vl = scene.view_layers[0]
    vl.use_freestyle = True
    fs = vl.freestyle_settings
    fs.crease_angle = math.radians(120)
    for ls in list(fs.linesets):
        fs.linesets.remove(ls)

    ink = fs.linesets.new("Ink")
    ink.select_by_visibility = True
    ink.select_by_edge_types = True
    ink.select_silhouette = True
    ink.select_border = True
    ink.select_crease = True
    style = ink.linestyle
    style.color = srgb_to_linear(c("graphite"))
    style.thickness = 2.6
    style.caps = "ROUND"
    wobble = style.geometry_modifiers.new(name="Wobble", type="PERLIN_NOISE_1D")
    wobble.frequency = 12.0
    wobble.amplitude = 1.2
    pressure = style.thickness_modifiers.new(name="Pressure", type="NOISE")
    pressure.amplitude = 1.2
    pressure.period = 30.0

    if outline_collection is not None:
        ink.select_by_collection = True
        ink.collection = outline_collection
        ink.collection_negation = "EXCLUSIVE"
        dots = fs.linesets.new("Wren Dotted Outline")
        dots.select_by_visibility = True
        dots.select_by_edge_types = True
        dots.select_silhouette = True
        dots.select_border = True
        dots.select_by_collection = True
        dots.collection = outline_collection
        dstyle = dots.linestyle
        dstyle.color = srgb_to_linear(c("wrenDeep"))
        dstyle.thickness = 5.0
        dstyle.caps = "ROUND"
        dstyle.use_dashed_line = True
        dstyle.dash1 = 10
        dstyle.gap1 = 8


def add_camera(loc, target, lens):
    cam_data = bpy.data.cameras.new("Camera")
    cam_data.lens = lens
    cam = bpy.data.objects.new("Camera", cam_data)
    bpy.context.scene.collection.objects.link(cam)
    cam.location = loc
    direction = Vector(target) - Vector(loc)
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    return cam


def add_sun(rot_deg, strength, hex_color="#FFF4DE", angle_deg=6):
    light = bpy.data.lights.new("Sun", type="SUN")
    light.energy = strength
    light.color = srgb_to_linear(hex_color)
    light.angle = math.radians(angle_deg)
    obj = bpy.data.objects.new("Sun", light)
    bpy.context.scene.collection.objects.link(obj)
    obj.rotation_euler = [math.radians(a) for a in rot_deg]
    return obj


# ---------------------------------------------------------------------------
# Scene: Chapter 1 caterpillar bridge (the storyboard moment, in 3D)
# ---------------------------------------------------------------------------
def lollipop_tree(x, y, height, candy_hex, yaw=-0.6):
    stick = material("Lollipop Stick", c("paper"), stroke_scale=4)
    candy = material(f"Lollipop {candy_hex}", candy_hex, swirl=c("paper"))
    cylinder((x, y, height / 2), 0.07, height, stick)
    cylinder((x, y, height + 0.45), 0.6, 0.18, candy, rot=(math.radians(90), 0, yaw), verts=48)


def build_ch1():
    world_hex = "#9ED8F2"  # Sky Crayon softened toward paper
    setup_render(ARGS.res, ARGS.samples, world_hex, world_strength=0.75)

    use_collection("Terrain")
    kraft = material("Cliff Crayon", c("ch2.Kraft"), stroke_scale=6)
    grass = material("Grass Crayon", c("ch1.Grass Crayon"), stroke_scale=10)
    box((-7.75, 17, -2.6), (12.5, 46, 5.0), kraft, bevel=0.15)
    box((-7.72, 17, -0.12), (12.65, 46.1, 0.3), grass, bevel=0.1)
    box((7.75, 17, -2.6), (12.5, 46, 5.0), kraft, bevel=0.15)
    box((7.72, 17, -0.12), (12.65, 46.1, 0.3), grass, bevel=0.1)
    # high ledge (where the next drawing, a bird, will take them)
    box((5.4, 4.6, 1.5), (2.6, 2.6, 3.0), kraft, bevel=0.12)
    box((5.4, 4.6, 2.9), (2.75, 2.75, 0.3), grass, bevel=0.1)

    # lava (it's Tuesday)
    lava = material("Lava", c("ch1.Apple Red"), emission=2.5, swirl=c("ch1.Sun Crayon"))
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, -2.4))
    plane = bpy.context.active_object
    plane.scale = (3.4, 60, 1)
    plane.location.y = 14
    _finish(plane, lava)
    for (x, y, r) in [(-0.6, 3.5, 0.3), (0.5, 7.0, 0.22), (0.1, 12.0, 0.35), (-0.4, 18.0, 0.3), (0.6, 2.0, 0.2)]:
        sphere((x, y, -2.35), r, lava)

    # the caterpillar bridge: colored in by Wren, frozen by Ollie's kazoo
    use_collection("Caterpillar")
    green = material("Caterpillar", c("ch1.Grass Crayon"), stroke_scale=9)
    ink = material("Graphite", c("graphite"), crayon=False)
    white = material("Eye White", "#FFFFFF", crayon=False)
    yellow = material("Antenna Tip", c("ch1.Sun Crayon"))
    xs = [-2.5 + i * 0.56 for i in range(10)]
    for i, x in enumerate(xs):
        sphere((x, 0, 0.42 + 0.03 * math.sin(i * 1.3)), 0.42, green)
    hx = xs[-1] + 0.62
    sphere((hx, 0, 0.55), 0.5, green)
    for y in (-0.2, 0.2):
        sphere((hx + 0.34, y, 0.72), 0.15, white)
        sphere((hx + 0.46, y, 0.73), 0.07, ink)
        cylinder((hx + 0.05, y * 1.3, 1.2), 0.03, 0.55, ink, rot=(y * 1.5, -0.3, 0))
        sphere((hx - 0.02, y * 1.9, 1.47), 0.08, yellow)
    sphere((hx + 0.47, 0, 0.48), 0.09, material("Cheek", c("ch1.Apple Red")), scale=(0.6, 1.8, 0.6))

    # players
    use_collection("Characters")
    wren = build_wren()
    place(wren, (-0.4, 0.05, 0.83), yaw_deg=8)
    ollie = build_ollie()
    place(ollie, (-3.35, -0.55, 0.0), yaw_deg=18)
    note_mat = material("Note Blue", c("ollie"), crayon=False)
    music_note((-2.55, -0.55, 1.75), 1.0, note_mat, tilt=0.25)
    music_note((-2.05, -0.2, 2.25), 0.8, note_mat, tilt=-0.2)

    # next cue: a dotted orange outline of a bird (Wren's job) + her ▲ marker
    outlines = use_collection("Wren Outlines")
    hidden = invisible_material()
    bird = empty("Bird Outline", (2.3, 2.4, 2.85), yaw_deg=-20)
    bird.scale = (1.5, 1.5, 1.5)
    sphere((0, 0, 0), 0.45, hidden, scale=(1.35, 0.9, 0.85), parent=bird)
    sphere((0.62, 0, 0.3), 0.27, hidden, parent=bird)
    cone((0.95, 0, 0.3), 0.09, 0.0, 0.25, hidden, rot=(0, math.radians(90), 0), parent=bird)
    sphere((-0.05, -0.55, 0.32), 0.32, hidden, scale=(1.2, 0.9, 0.25), parent=bird)
    sphere((-0.72, 0, 0.12), 0.2, hidden, scale=(1.5, 0.6, 0.5), parent=bird)
    for obj in outlines.all_objects:
        for attr in ("visible_camera", "visible_diffuse", "visible_glossy",
                     "visible_transmission", "visible_volume_scatter", "visible_shadow"):
            if hasattr(obj, attr):
                setattr(obj, attr, False)
    use_collection("Markers")
    cone((2.3, 2.4, 3.95), 0.3, 0.0, 0.08, material("Wren Marker", c("wren"), crayon=False, emission=0.6),
         rot=(math.radians(90), 0, math.radians(-5)), verts=3, smooth=False)

    # dressing
    use_collection("Dressing")
    flag = material("Goal Flag", c("highlight"))
    cylinder((4.6, 1.3, 1.1), 0.045, 2.2, ink)
    cone((4.95, 1.3, 1.9), 0.38, 0.0, 0.04, flag, rot=(math.radians(90), math.radians(90), 0), verts=3, smooth=False)
    for (x, y, h, col) in [(-5.2, 2.8, 1.9, c("ch1.Apple Red")), (-3.2, 5.8, 2.4, c("ch1.Grape")),
                           (-7.0, 7.5, 2.1, c("ch1.Sun Crayon")), (-4.8, 13.0, 2.6, c("ch1.Apple Red")),
                           (7.8, 7.4, 2.2, c("ch1.Apple Red")), (4.2, 11.0, 2.0, c("ch1.Sun Crayon")),
                           (9.5, 13.5, 2.6, c("ch1.Grape"))]:
        lollipop_tree(x, y, h, col, yaw=0.0)

    sun_mat = material("Sun Crayon", c("ch1.Sun Crayon"), emission=1.2)
    shades = material("Sunglasses", c("graphite"), crayon=False, rough=0.25)
    sun = empty("Scribble Sun", (16.6, 26.1, 3.9), yaw_deg=-25)
    sphere((0, 0, 0), 2.4, sun_mat, parent=sun)
    for k in range(12):
        th = k * math.tau / 12
        cone((3.5 * math.sin(th), 0, 3.5 * math.cos(th)), 0.38, 0.0, 1.3, sun_mat, rot=(0, th, 0), parent=sun)
    for dx in (-0.75, 0.75):
        cylinder((dx, -2.25, 0.45), 0.62, 0.15, shades, rot=(math.radians(90), 0, 0), parent=sun)
    box((0, -2.3, 0.6), (0.5, 0.1, 0.1), shades, bevel=0.03, parent=sun)

    cloud = material("Cloud", "#FFFFFF", stroke_scale=5)
    for (cx, cy, cz) in [(-9.0, 26, 5.4), (4.0, 34, 7.2)]:
        for (dx, dz, r) in [(0, 0, 1.6), (1.6, -0.3, 1.2), (-1.6, -0.3, 1.25), (0.7, 0.8, 1.1)]:
            sphere((cx + dx, cy, cz + dz), r, cloud)
    for (x, y, sx, col) in [(-30, 70, 26, c("ch1.Grape")), (6, 78, 30, c("ch1.Grass Crayon")), (40, 72, 24, c("ch1.Grape"))]:
        sphere((x, y, -3), 1.0, material(f"Hill {col}", col, stroke_scale=9), scale=(sx, 8, 9))

    add_sun((52, -8, -38), 3.2)
    add_camera((-0.6, -10.0, 3.0), (0.4, 0.6, 0.9), lens=32)
    setup_freestyle(outline_collection=outlines)


# ---------------------------------------------------------------------------
# Scene: character lineup (Wren, Ollie, Sir Bonk) on sketchbook paper
# ---------------------------------------------------------------------------
def build_lineup():
    setup_render(ARGS.res, ARGS.samples, c("paper"), world_strength=0.9)
    use_collection("Stage")
    paper = material("Sketchbook Paper", c("paper"), crayon=False, rough=1.0)
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, 0))
    _finish(bpy.context.active_object, paper)

    use_collection("Characters")
    place(build_wren(), (-1.55, 0, 0), yaw_deg=-62)
    place(build_ollie(), (0.0, 0, 0), yaw_deg=-75)
    place(build_sir_bonk(), (1.65, 0, 0), yaw_deg=-105)
    note_mat = material("Note Blue", c("ollie"), crayon=False)
    music_note((0.55, -0.55, 1.55), 0.8, note_mat, tilt=0.2)

    use_collection("Labels")
    up = (math.radians(68), 0, 0)
    text("WREN", (-1.55, -0.85, 0.0), 0.24, material("Wren Label", c("wrenDeep"), crayon=False), rot=up, extrude=0.03)
    text("OLLIE", (0.0, -0.85, 0.0), 0.24, material("Ollie Label", c("ollie"), crayon=False), rot=up, extrude=0.03)
    text("SIR BONK", (1.65, -0.85, 0.0), 0.2, material("Bonk Label", c("ch1.Apple Red"), crayon=False), rot=up, extrude=0.03)

    add_sun((48, 10, -30), 2.6)
    add_camera((0.15, -6.2, 3.3), (0.1, 0, 0.72), lens=40)
    setup_freestyle()


# ---------------------------------------------------------------------------
def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    {"ch1": build_ch1, "lineup": build_lineup}[ARGS.scene]()
    names = {"ch1": "ch1_caterpillar_bridge", "lineup": "character_lineup"}
    blend = Path(ARGS.save) if ARGS.save else ROOT / "art-source" / "blender" / f"{names[ARGS.scene]}.blend"
    png = Path(ARGS.render) if ARGS.render else ROOT / "design" / "renders" / f"{names[ARGS.scene]}.png"
    blend.parent.mkdir(parents=True, exist_ok=True)
    png.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(blend), compress=True)
    print(f"saved {blend}")
    if not ARGS.no_render:
        bpy.context.scene.render.filepath = str(png)
        bpy.ops.render.render(write_still=True)
        print(f"rendered {png}")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--scene", choices=["ch1", "lineup"], default="ch1")
    p.add_argument("--res", type=lambda s: tuple(int(v) for v in s.split("x")), default=(1600, 900))
    p.add_argument("--samples", type=int, default=48)
    p.add_argument("--save", help="output .blend path")
    p.add_argument("--render", help="output .png path")
    p.add_argument("--no-render", action="store_true")
    import sys
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    ARGS = p.parse_args(argv)
    main()
