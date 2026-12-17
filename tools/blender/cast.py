"""Adapted from xiao-dong-xi/build_enemies.py — editable comic rigs. Run with blender -b -P tools/blender/cast.py."""
from math import pi, cos, sin
from pathlib import Path

import bpy
from mathutils import Color, Matrix

ASSETS = Path(__file__).resolve().parents[2] / "assets"
COLORS = dict(ink="171321", paper="FFF3DE", red="cf1829", yellow="ffb718",
              blue="24D8FF", cyan="bfffff", fire="ff4725", green="B8F538", purple="264278", steel="bbb7c4", tan="e7b878")
SIDES = ((-1, "L"), (1, "R"))
FRONT = (pi / 2, 0, 0)


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version = 0
    for key, code in COLORS.items():
        mat = bpy.data.materials.new("mat_" + code.lower())
        if not mat.node_tree:
            mat.use_nodes = True
        rgb = Color([v / 255 for v in bytes.fromhex(code)]).from_srgb_to_scene_linear()
        mat.diffuse_color = (*rgb, 1)
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        shader.inputs["Roughness"].default_value = .43
    return pivot(None, "Rig", (0, 0, 0))


def pivot(parent, name, pos):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.parent, obj.location = parent, pos
    obj.empty_display_size = .06
    return obj


def part(parent, name, color, pos, size, rot=(0, 0, 0), bevel=.012, shape="box"):
    if shape == "oval":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=.5)
    elif shape == "disc":
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=.5, depth=1)
    elif shape == "ring":
        bpy.ops.mesh.primitive_torus_add(major_radius=.36, minor_radius=.14,
                                        major_segments=24, minor_segments=8)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    obj = bpy.context.object
    obj.name, obj.parent, obj.location, obj.rotation_euler = name, parent, pos, rot
    obj.data.transform(Matrix.Diagonal((*size, 1)))
    obj.data.materials.append(bpy.data.materials["mat_" + COLORS[color].lower()])
    if shape in ("oval", "ring"):
        for face in obj.data.polygons:
            face.use_smooth = True
    elif bevel:
        mod = obj.modifiers.new("Edge", "BEVEL")
        mod.width, mod.segments = bevel, 2
    return obj


def blade(parent, name, color, points, depth, y):
    """Extrude a counterclockwise ink silhouette in the front plane."""
    n = len(points)
    vertices = [(x, plane, z) for plane in (y - depth / 2, y + depth / 2) for x, z in points]
    faces = [tuple(range(n)), tuple(reversed(range(n, 2*n)))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((j, i, i+n, j+n))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(bpy.data.materials["mat_" + COLORS[color].lower()])
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    mod = obj.modifiers.new("Edge", "BEVEL")
    mod.width, mod.segments = .008, 2
    return obj


def face(root, depth, height, scale, kind):
    # Shared local coordinates for the stepped poses. Pupil follows the eyelid.
    mask = pivot(root, "FaceRoot", (0, -depth, height))
    mask.scale = (scale,) * 3
    boss = kind in ("clock","overlord")
    for s, side in SIDES:
        scope = kind=="sniper" and s<0
        w,h = {"note":(.42,.44+s*.08),"can":(.424-s*.053,.37-s*.149),
               "clip":(.43,.26),"sniper":(.46,.46) if scope else (.36,.138),
               "cell":(.406,.337)}.get(kind,(.43,.39))
        eye = pivot(mask,"Eye"+side,(.239*s,0,.128))
        part(eye,"White","ink" if scope or kind=="cell" else "paper",(0,0,0),(w,.24,h),shape="oval")
        pupil = pivot(eye,"Pupil"+side,(0 if scope else -s*.055,-.13,0))
        tint = "fire" if boss or scope else "cyan" if kind=="cell" else "ink"
        part(pupil,"Iris",tint,(0,0,0),(.29 if scope else .116,.071,h*.56),shape="oval")
        if scope:
            part(eye,"Bezel","steel",(0,-.09,0),(.47,.47,.24),FRONT,shape="ring")
            for angle in (0,pi/2):
                part(eye,"Reticle","ink",(0,-.18,0),(.34,.016,.019),(0,angle,0))
        else:
            part(pupil,"Glint","paper",(-.022,-.034,h*.11),(.044,.018,h*.16),shape="oval")
        brow = pivot(mask,"Brow"+side,(s*.245,-.176,.128+h*.35+(.08 if scope else 0)))
        brow.rotation_euler.y = -s*{"clip":.045,"note":.47+.18*s,"can":.4+.21*s,
                                     "sniper":.11 if scope else .26}.get(kind,.42)
        points = [(-.25,-.048),(.19,-.084),(.29,.073),(-.25,.046)]
        if boss:
            points=[(-.26,-.084),(.18,-.105),(.395,.208),(.112,.081),(-.26,.065)]
        elif kind=="clip":
            points=[(-.25,-.068),(.32,-.068),(.32,.084),(-.25,.084)]
        elif kind=="cell":
            points=[(-.25,-.06),(.09,-.083),(.056,0),(.35,.088),(-.05,.092),(-.024,.02),(-.25,.065)]
        elif kind=="can":
            points=[(-.25,-.05),(.21,-.071),(.32,.15),(.135,.067),(.13,.17),(-.04,.052),(-.25,.08)]
        blade(brow,"Stroke"+side,"ink",points if s>0 else [(-x,z) for x,z in reversed(points)],.075,0)
    upper = pivot(mask,"UpperJaw",(0,-.06,-.127))
    upper.rotation_euler.y = {"can":-.206,"note":.182,"sniper":-.24}.get(kind,0)
    upper.scale = (1.18,1,1.27) if boss else (1,1,1)
    jaw = pivot(upper,"Jaw",(0,0,0))
    if kind=="sniper":
        blade(jaw,"Smirk","ink",[(-.21,.029),(.1,-.081),(.352,.096),(.11,.003)],.045,0)
        return
    if kind in ("clip","cell","note"):
        n = {"clip":7,"cell":10,"note":5}[kind]
        part(jaw,"Gape","ink",(0,0,-.102),(.93,.105,.29),bevel=.04)
        for i in range(n):
            x = (i-(n-1)/2)*.82/n
            part(upper,"Tooth","steel" if kind=="cell" else "paper",(x,-.076,-.052),
                 (.71/n,.047,.187 if kind=="cell" else .096))
            if kind=="clip":
                part(jaw,"Chomp","paper",(x,-.073,-.16),(.69/n,.045,.087))
        if kind=="note":
            part(jaw,"Tongue","red",(.164,-.073,-.198),(.297,.076,.17),shape="oval")
        return
    blade(jaw, "Lip", "ink", [(-.421,.045),(-.31,-.19),(-.09,-.254),(.222,-.23),
                              (.36,-.136),(.427,.069),(.12,.007),(-.21,.008)], .09, 0)
    blade(jaw, "Throat", "red", [(-.32,-.009),(-.215,-.17),(.09,-.216),(.283,-.14),(.36,.016)], .03, -.055)
    for i in range(5):
        x = (i-2)*.138
        z = .022 if abs(i-2)==2 else -.004
        blade(upper, f"Fang{i}", "paper", [(x-.067,z),(x,z-(.157 if z>0 else .099)),(x+.068,z)], .045, -.105)
    for i, x in enumerate((-.14, .135)):
        blade(jaw, f"LowerFang{i}", "paper", [(x-.064,-.202),(x+.065,-.202),(x,-.117)], .036, -.089)


def limbs(root, width, shoulder, hip, glove, mass):
    for s, side in SIDES:
        arm = pivot(root, "Arm"+side, (s*width, 0, shoulder))
        arm.scale = (mass,) * 3
        part(arm, "Sleeve"+side, "ink", (s*.145,-.073,-.207), (.157,.16,.58), (.35,-s*.61,0), shape="disc")
        part(arm, "Cuff"+side, "paper", (s*.273,-.139,-.372), (.32,.32,.129), (.35,-s*.61,0), shape="disc")
        part(arm, "Glove"+side, "paper", (s*.36,-.2,-.51), (.461,.47,.418), (0,-s*.32,0), .11)
        part(arm, "Thumb"+side, "paper", (s*.241,-.365,-.461), (.212,.202,.255), shape="oval")
        for j in range(3):
            part(arm,"Finger","paper",(s*(.24+.117*j),-.398,-.55),(.154,.165,.23),shape="oval")
        leg = pivot(root, "Leg"+side, (s*width*.53, 0, hip))
        leg.scale = (hip,) * 3
        part(leg, "Shin"+side, "ink", (0,0,-.31), (.34,.34,.87), shape="disc")
        part(leg, "Boot"+side, "red", (0,-.18,-.7), (.751,1.09,.53), (0,0,s*.16), .138)
        part(leg,"Toe","paper",(0,-.56,-.74),(.7,.46,.34),shape="oval")
        for j in range(2):
            part(leg,"Lace","paper",(0,-.29+.13*j,-.434),(.46,.071,.061))
        part(leg, "Sole"+side, "paper", (0,-.18,-.927), (.79,1.12,.146), (0,0,s*.16), .06)


def export(root, name):
    bpy.ops.object.select_all(action="DESELECT")
    # Batch stationary pieces into one mesh per articulated pivot.
    bpy.context.view_layer.update()
    groups={}
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH": continue
        p=obj.parent
        while p != root and not p.name.startswith(("Arm","Leg","Bell","Clapper","Spring","Eye","Brow","Pupil","Jaw")):
            p=p.parent
        groups.setdefault(p,[]).append(obj)
    for p,items in groups.items():
        bpy.ops.object.select_all(action="DESELECT")
        for item in items:
            m=item.matrix_world.copy()
            item.parent=p
            item.matrix_world=m
            item.select_set(True)
        bpy.context.view_layer.objects.active=items[0]
        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.join()
    for obj in list(bpy.context.scene.objects)[::-1]:
        if obj.type=="EMPTY" and not obj.children: bpy.data.objects.remove(obj,do_unlink=True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(ASSETS / "models" / (name+".glb")),
                              export_format="GLB", export_yup=True, export_apply=True)


def battery():
    root = start()
    for name, color, z, diameter, height in (
        ("Cell","ink",.99,1,1.17), ("Contact","blue",.466,1.03,.099),
        ("Cap","yellow",1.46,1.023,.43), ("Seal","red",1.673,.77,.071),
        ("Terminal","paper",1.765,.435,.176)):
        part(root, name, color, (0,0,z), (diameter,diameter,height), shape="disc")
    for i in range(2):
        part(root, f"Plus{i}", "red", (0,-.222,1.766), (.166,.032,.047), (0,i*pi/2,0))
    for s, side in SIDES:
        bolt = pivot(root, "Arc"+side, (s*.41,0,1.57))
        bolt.rotation_euler.y = .46*s
        blade(bolt, "Spark"+side, "blue", [(-.07,0),(.116,.199),(.023,.199),(.094,.37),(-.115,.137),(-.04,.137)], .088, 0)
    face(root,.519,1.035,1,"cell")
    limbs(root,.439,1.119,.46,"red",.85)
    export(root,"enemy_battery")


def note():
    root = start()
    blade(root,"Sheet","yellow",[(-.69,.51),(.372,.51),(.69,.841),(.69,1.917),(-.69,1.917)],.095,0)
    blade(root,"Fold","paper",[(.372,.51),(.333,.88),(.69,.841)][::-1],.075,-.074)
    part(root,"Glue","green",(0,-.047,1.825),(1.39,.047,.18))
    for i in range(3):
        part(root,f"Scrawl{i}","purple",(-.577+i*.104,-.081,1.827),(.052,.027,.129),(0,.47,0))
    face(root,.122,1.187,1.231,"note")
    limbs(root,.654,1.238,.556,"purple",.652)
    export(root,"enemy_sticky_note")


def can():
    root = start()
    n=36
    rings=[(.56,.56),(.69,.66),(.87,.69),(1.02,.57),(1.14,.69),(1.64,.68),(1.85,.65),(1.99,.57)]
    mesh=bpy.data.meshes.new("Crushed")
    pts=[]
    for j,(z,r) in enumerate(rings):
        for i in range(n):
            a=2*pi*i/n
            dent=.09*sin(4*a+j) if j in (2,3,4,6) else 0
            pts.append(((r+dent)*cos(a),(r+dent)*sin(a),z+dent))
    mesh.from_pydata(pts,[],[(i+j*n,(i+1)%n+j*n,(i+1)%n+(j+1)*n,i+(j+1)*n) for j in range(len(rings)-1) for i in range(n)])
    obj=bpy.data.objects.new("Can",mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent=root
    mesh.materials.append(bpy.data.materials["mat_cf1829"])
    for z in (.55,2):
        part(root,"Rim","steel",(0,0,z),(1.26,1.26,.12),shape="disc")
        part(root,"Seal","ink",(0,0,z+.04),(1.12,1.12,.066),shape="disc")
    for i in range(-3,4):
        bpy.ops.mesh.primitive_cone_add(vertices=7,radius1=.225,depth=.71,location=(i*.165,0,2.27-abs(i)*.067),rotation=(.19,i*.34,0))
        spike=bpy.context.object
        spike.parent=root
        spike.data.materials.append(bpy.data.materials["mat_cf1829"])
    part(root,"PullTab","steel",(0,-.45,2.15),(.38,.51,.31),(.62,0,.23),shape="ring")
    for s in (-1,1):
        part(root,"Stripe","paper",(s*.37,-.52,.84),(.56,.073,.115),(0,-.18,s*.64))
    face(root,.702,1.308,1.055,"can")
    limbs(root,.608,1.467,.655,"green",.96)
    export(root,"enemy_soda_can")


def clock():
    root = start()
    for name, color, y, diameter, depth in (
        ("Drum","red",0,3.5,1.36),("Bezel","ink",-.681,3.277,.181),("Dial","yellow",-.769,3.087,.133)):
        part(root,name,color,(0,y,2.606),(diameter,diameter,depth),FRONT,.052,"disc")
    for i in range(12):
        a = i*pi/6
        part(root,f"Hour{i}","ink",(1.419*sin(a),-.853,2.606+1.419*cos(a)),(.081,.047,.193),(0,a,0))
    key = pivot(root,"WindKey",(0,.68,2.606))
    part(key,"Axle","ink",(0,.305,0),(.315,.315,.695),FRONT,shape="disc")
    for s, side in SIDES:
        part(key,"Loop"+side,"yellow",(s*.371,.631,0),(.952,.892,.88),FRONT,shape="ring")
        bell = pivot(root,"Bell"+side,(s*.876,0,3.878))
        bell.rotation_euler.y = s*.49
        part(bell,"Stem"+side,"ink",(0,0,.333),(.225,.225,.768),shape="disc")
        part(bell,"Dome"+side,"yellow",(0,0,.821),(1.55,1.55,1.235),shape="oval")
        part(bell,"Brim"+side,"ink",(0,0,.69),(1.682,1.682,.171),shape="disc")
        part(bell,"Rivet"+side,"red",(0,0,1.438),(.312,.312,.154),shape="disc")
    hammer = pivot(root,"Clapper",(0,0,4.229))
    part(hammer,"Rod","ink",(0,0,.414),(.175,.175,.89),shape="disc")
    part(hammer,"Striker","blue",(0,0,.803),(.719,.521,.483),bevel=.11)
    face(root,.921,2.527,2.859,"clock")
    limbs(root,1.607,2.738,1.252,"purple",2.698)
    export(root,"boss_alarm_clock")


def clip():
    root=start()
    spring=pivot(root,"Spring",(0,0,1.38))
    part(root,"Fold","ink",(0,0,1.01),(1.48,.78,.99),bevel=.12)
    part(root,"Clip","yellow",(0,-.012,1.02),(1.46,.82,.95),bevel=.11)
    for s,side in SIDES:
        part(root,"Foot","yellow",(0,s*.4,.57),(1.56,.14,.14),(0,0,0),shape="oval")
        for d in (-1,1):
            part(spring,"Handle","steel",(d*.22,s*.17,.26),(.074,.074,.65),(0,d*.31,0),shape="disc")
        part(spring,"HandleLoop","steel",(0,s*.17,.62),(.68,.61,.21),FRONT,shape="ring")
    face(root,.434,1,.95,"clip")
    limbs(root,.66,1,.56,"paper",.66)
    export(root,"clip")

def hero(kind):
    root=start()
    if kind=="pencil":
        for z,r,h,t,c in [(1,.48,1.18,.48,"yellow"),(.52,.49,.19,.49,"steel"),(1.74,.48,.34,.116,"tan"),(1.99,.116,.16,.012,"ink")]:
            bpy.ops.mesh.primitive_cone_add(vertices=6,radius1=r,radius2=t,depth=h,location=(0,0,z))
            obj=bpy.context.object
            obj.parent=root
            obj.data.materials.append(bpy.data.materials["mat_"+COLORS[c]])
            mod=obj.modifiers.new("Edge","BEVEL")
            mod.width,mod.segments=min(.024,t*.14),3
        depth=.49
    elif kind=="sniper":
        part(root,"Marker","paper",(0,0,1.25),(.79,.79,1.67),shape="disc")
        part(root,"Cap","red",(0,0,1.91),(.86,.86,.68),shape="disc")
        part(root,"Sight","ink",(0,-.32,1.82),(.4,.4,.49),FRONT,shape="disc")
        part(root,"Lens","red",(0,-.56,1.82),(.31,.31,.09),FRONT,shape="oval")
        part(root,"Hook","steel",(.39,0,1.57),(.1,.17,1))
        depth=.41
    else:
        part(root,"Rubber","paper",(0,0,1.12),(1.08,.78,1.36),bevel=.116)
        part(root,"Wrap","purple",(0,0,.77),(1.12,.82,.66),bevel=.066)
        part(root,"Band","red",(0,0,.99),(1.13,.83,.23))
        depth=.42
    face(root,depth,1.28,.89,kind)
    limbs(root,.45,1.11,.49,"paper",.77)
    export(root,kind)

if __name__=="__main__":
    for f in [battery,note,can,clock,clip]: f()
    for k in ["pencil","eraser","sniper"]: hero(k)

def blackboard_eraser():
    root=start()
    part(root,"Handle","tan",(0,.23,2.11),(2.53,1.09,2.96),bevel=.14)
    part(root,"Pad","ink",(0,-.47,2.11),(2.46,.67,2.82),bevel=.14)
    for i in range(11):
        part(root,"Felt","purple",((i-5)*.207,-.81,2.1),(.19,.113,2.56),bevel=.046)
    for z in [.91,3.36]:
        part(root,"Brace","yellow",(0,0,z),(2.61,1.84,.28),bevel=.065)
        for j in range(6):
            part(root,"Bolt","steel",((j-2.5)*.41,-.927,z),(.133,.069,.133),shape="oval")
    face(root,.94,2.18,2.14,"overlord")
    limbs(root,1.21,2.49,.84,"paper",2.42)
    export(root,"boss_eraser")

if __name__=="__main__": blackboard_eraser()
