"""Adapted from xiao-dong-xi/build_desk_props.py in Blender. Coordinates are X right, -Y front, Z up."""
from math import atan, cos, pi, sin
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2] / "assets"
INK, PURPLE, YELLOW, RED, BLUE, GREEN, WHITE = (
    "171321", "364358", "efac30", "c92939", "76aa9c", "dc9651", "FFF3DE")
FRONT = (pi/2, 0, 0)
SIDE = (0, pi/2, 0)
parts = []


def material(code):
    name = "mat_" + code.lower()
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    rgb = [v / 255 for v in bytes.fromhex(code)]
    color = [v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4 for v in rgb] + [1]
    mat.diffuse_color = color
    mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = color
    return mat


def finish(color, bevel, rotation):
    obj = bpy.context.object
    obj.data.materials.append(material(color))
    if bevel:
        mod = obj.modifiers.new("InkEdge", 'BEVEL')
        mod.width, mod.segments = bevel, 3
        mod.harden_normals = True
        obj.modifiers.new("Normals","WEIGHTED_NORMAL")
    obj.rotation_euler = rotation
    parts.append(obj)
    return obj


def box(pos, size, color, bevel=.04, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos)
    bpy.context.object.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(color, min(bevel, min(size)*.45), rot)


def drum(pos, radius, depth, color, rot=(0, 0, 0), top=None, sides=40):
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius,
        radius2=radius if top is None else top, depth=depth, location=pos)
    return finish(color, min(.055, depth*.2, radius*.25,(top if top is not None else radius)*.17), rot)


def rod(a, b, r, color):
    delta = Vector(b) - Vector(a)
    drum(Vector(a)+delta/2, r, delta.length, color, delta.to_track_quat('Z', 'Y').to_euler(), sides=12)


def ring(pos, radius, wire, color, rot=FRONT):
    bpy.ops.mesh.primitive_torus_add(location=pos, major_radius=radius,
        minor_radius=wire, major_segments=48, minor_segments=10)
    obj=finish(color, 0, rot)
    for poly in obj.data.polygons: poly.use_smooth=True


def group(name, pivot=(0, 0, 0)):
    # Bake bevels and batch by material while retaining separate moving pivots.
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.convert(target='MESH')
    if len(parts)>1: bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    obj.name = obj.data.name = name
    parts.clear()


def keyboard():
    tilt = atan(.14)
    box((0,0,.55), (13,6.7,.64), "ceac8a",.23,(tilt,0,0))
    # A sloped wrist rest brings the first key row down to desk level.
    box((0,-3.65,.22), (13,2.13,.42), BLUE,.11,(tilt,0,0))
    box((0,2.62,.55), (12.6,.65,1.1), INK,.15)
    for j in range(6):
        y = (j-2.5)*.94
        for i in range(13):
            if j == 0 and 4 <= i <= 8:
                continue
            space = j == 0 and i == 3
            color = YELLOW if space else WHITE
            if i in (0,12):
                color = RED if j == 5 else "bda487"
            if (j == 2 and 2 <= i <= 4) or (j == 3 and i == 3):
                color = WHITE
            box((0 if space else (i-6)*.96,y,1.05+y*.14),
                (5.65 if space else .87,.95,.53),color,.11,(tilt,0,0))
    group("Keyboard")


def lamp():
    drum((0,0,.35), 2.4,.7,RED,top=2.1)
    for x,z in ((0,1),(-3,10),(2,19)):
        drum((x,0,z),.66,1.4,INK,FRONT)
        drum((x,-.74,z),.36,.19,YELLOW,FRONT)
    for y in (-.42,.42):
        rod((0,y,1),(-3,y,10),.21,BLUE)
        rod((-3,y,10),(2,y,19),.21,RED)
    drum((2,0,17.6),2.6,2.8,RED,top=.9)
    drum((2,0,16.17),2.4,.15,YELLOW)
    ring((2,0,16.2),2.56,.14,INK,(0,0,0))
    group("Lamp")
def fan():
    drum((0,0,.47),2.4,.94,BLUE,top=2)
    rod((0,0,.7),(0,0,7),.54,INK)
    drum((0,.7,7),1.6,2.1,PURPLE,FRONT)
    for y in (-.86,.35):
        ring((0,y,7),4.8,.2,BLUE)
    for r in (1.8,3.35,4.4):
        ring((0,-.93,7),r,.054,"b49874")
    for i in range(24):
        a = i*pi/12
        rod((0,-.94,7),(4.8*cos(a),-.94,7+4.8*sin(a)),.05,"b49874")
        rod((4.8*cos(a),-.94,7+4.8*sin(a)),(4.8*cos(a),.4,7+4.8*sin(a)),.08,BLUE)
    drum((0,-1,7),.92,.47,BLUE,FRONT)
    group("FanFrame")
    for i in range(5):
        a = i*2*pi/5
        box((2.47*cos(a),-.55,7+2.47*sin(a)),(3.74,.37,1.55),"375b59",.18,(.14,-a+.23,0))
        box((3.82*cos(a),-.55,7+3.82*sin(a)),(.32,.42,1.57),BLUE,.09,(.14,-a+.23,0))
    group("FanBlades",(0,-.55,7))


def soda_cup():
    drum((0,0,2.2),1.53,4.4,WHITE,top=2)
    drum((0,0,1.1),1.55,2.2,RED,top=1.8)
    for z in (2.35,2.73):
        drum((0,0,z),1.59+z*.107,.19,BLUE)
    drum((0,0,4.5),2.15,.31,RED)
    drum((0,0,4.72),1.1,.16,WHITE)
    rod((0,0,4.7),(.44,0,6),.16,RED)
    rod((.44,0,6),(1.35,0,6.52),.16,RED)
    drum((0,-1.78,1.31),.75,.22,YELLOW,FRONT,sides=10)
    group("SodaCup")


def speaker():
    box((0,0,3),(4,3.6,6),INK,.33)
    box((0,-1.79,3),(3.73,.23,5.6),PURPLE,.1)
    for z,r in ((2,1.53),(4.65,.8)):
        drum((0,-1.1,z),r,.36,INK,FRONT)
        ring((0,-2.17,z),r*.89,.1,BLUE)
        drum((0,-2.19,z),r*.42,.22,WHITE,FRONT,top=r*.29)
    drum((-1.1,-1.96,5),.58,.11,GREEN,FRONT,sides=9)
    for a in (-.7,.7):
        box((-1.1,-2.04,5),(.17,.09,.78),INK,.03,(0,a,0))
    group("Speaker")


METAL="bbb7c4"
CREAM="f4c38e"
NAVY="244570"
TEAL="237080"
WINE="a42d49"
MINT="73b39e"
SUN="ffb718"
BOLT=[(-.45,.02),(.12,.5),(.46,.5),(.1,.12),(.49,.14),(-.22,-.5),(.03,-.06)]
CROWN=[(-.52,.27),(-.25,.04),(-.15,.36),(.01,.07),(.36,.39),(.31,.02),(.55,.24),(.39,-.23),(-.39,-.23)]

def oval(pos,radii,color,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12 if color=="939053" else 24,ring_count=7 if color=="939053" else 14,location=pos)
    obj=bpy.context.object
    obj.scale=radii
    for poly in obj.data.polygons: poly.use_smooth=True
    return finish(color,0,rot)

def glyph(points,pos,width,height,color,depth=.014,tilt=0):
    n=len(points)
    mesh=bpy.data.meshes.new("Print")
    verts=[(x*width,y,z*height) for y in (-depth/2,depth/2) for x,z in points]
    faces=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    faces.extend((i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n))
    mesh.from_pydata(verts,[],faces)
    import bmesh
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    obj=bpy.data.objects.new("Print",mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.location=pos
    return finish(color,min(.004,depth*.2),(tilt,0,0))

def crown(x,y,z,w,c):
    glyph(CROWN,(x,y,z),w,w,c)
    box((x,y,z-w*.32),(w*.82,.018,w*.066),c,.003)

def export(name,build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build()
    if parts: group("Body")
    bpy.ops.export_scene.gltf(filepath=str(ROOT/"models"/(name+".glb")),
        export_format='GLB',export_yup=True,export_apply=True, export_texcoords=False)
