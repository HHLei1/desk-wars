"""Viewmodels point down Blender +Y (Godot -Z)."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from studio import *

RUBBER="292633"
CHROME="c6bfcc"
JACKET="e33427"

def muzzle(y,z=0):
    bpy.ops.object.empty_add(type='PLAIN_AXES',location=(0,y,z))
    bpy.context.object.name="Muzzle"

def digit(points, radius):
    # Sweep a padded glove over three bones. Round the joints with short
    # quadratic arcs, keeping shallow flex creases at each knuckle.
    a,b,c,d=map(Vector,points)
    start=(b-a).normalized()
    end=(d-c).normalized()
    sections=[]
    for i in range(1,6):
        t=i*pi/10
        sections.append((a-start*(radius*cos(t)),start,radius*sin(t)))
    for j,(p,q,r) in enumerate(((a,b,c),(b,c,d))):
        u,v=q.lerp(p,.32),q.lerp(r,.32)
        for i in range(7):
            t=i/6
            l,h=u.lerp(q,t),q.lerp(v,t)
            sections.append((l.lerp(h,t),(h-l).normalized(),radius*(1-j*.05-.075*sin(pi*t))))
    for i in range(5):
        t=i*pi/10
        sections.append((d+end*(radius*.92*sin(t)),end,radius*.92*cos(t)))
    verts,faces=[],[]
    n=20
    normal=start.orthogonal().normalized()
    for k,(p,tangent,r) in enumerate(sections):
        side=tangent.cross(normal).normalized()
        normal=side.cross(tangent)
        for i in range(n):
            t=2*pi*i/n
            verts.append(p+r*(normal*cos(t)+side*sin(t)))
            if k:
                x,y=k*n+i,k*n+(i+1)%n
                faces.append((x-n,y-n,y,x))
    for k,p,sign in [(0,a-start*radius,-1),(len(sections)-1,d+end*radius*.92,1)]:
        for i in range(n):
            faces.append((k*n+i,k*n+(i+sign)%n,len(verts)))
        verts.append(p)
    mesh=bpy.data.meshes.new("GloveFold")
    mesh.from_pydata(verts,[],faces)
    obj=bpy.data.objects.new("Finger",mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    mesh.materials.append(material(WHITE))
    for poly in mesh.polygons: poly.use_smooth=True
    parts.append(obj)

def sleeve(wrist,end):
    a,b=Vector(wrist),Vector(end)
    axis=(b-a).normalized()
    rot=axis.to_track_quat('Z','Y').to_euler()
    drum((a+b)/2,.086,(b-a).length,JACKET,rot,.158)
    for dist,r,w,c in [(0,.093,.062,WHITE),(.047,.089,.023,INK),(.082,.106,.06,RED),(.18,.112,.039,CREAM)]:
        drum(a+axis*dist,r,w,c,rot)
    ring(a,.083,.023,WHITE,rot)

def hands(y):
    oval((.071,-.207,-.222),(.076,.102,.101),WHITE)
    oval((.024,-.259,-.174),(.078,.065,.067),WHITE)
    digit([(.045,-.263,-.17),(-.038,-.267,-.156),(-.092,-.221,-.147),(-.096,-.149,-.161)],.037)
    digit([(.091,-.165,-.169),(.076,-.064,-.127),(.021,-.041,-.13),(-.019,-.066,-.136)],.028)
    for i in range(3):
        z=-.206-i*.054
        t=-.014*i
        digit([(.086,-.15+t,z),(.037,-.099+t,z),(-.048,-.108+t,z),(-.081,-.166+t,z+.01)],.031-i*.002)
        rod((.141,-.197,-.192-i*.026),(.128,-.247,-.201-i*.024),.003,"bd947c")
    sleeve((.074,-.277,-.266),(.32,-.58,-.59))
    group("TriggerHand",(.041,-.2,-.22))
    oval((-.021,y,-.202),(.126,.114,.066),WHITE)
    oval((-.103,y-.032,-.168),(.059,.084,.074),WHITE)
    digit([(-.112,y-.06,-.178),(-.135,y-.067,-.11),(-.132,y-.02,-.058),(-.119,y+.049,-.044)],.038)
    for i in range(4):
        t=y+.085-i*.055
        digit([(.028,t,-.219),(.106,t,-.18),(.119,t,-.096),(.088,t,-.056)],.03-i*.001)
    for i in range(3):
        t=y+.038-i*.033
        rod((-.157,t-.024,-.18),(-.141,t,-.212),.003,"bd947c")
    sleeve((-.098,y-.052,-.23),(-.48,y-.246,-.95))
    group("SupportHand",(0,y,-.108))

def base(color):
    box((0,-.191,-.211),(.126,.122,.322),RUBBER,.032,(-.27,0,0))
    box((0,-.23,-.363),(.141,.145,.038),METAL,.014,(-.27,0,0))
    box((0,-.043,-.183),(.066,.207,.023),color)
    box((0,.052,-.128),(.066,.024,.117),color)
    rod((0,-.066,-.071),(0,-.04,-.15),.015,INK)
    group("Base")
    hands(.292 if color==SUN else .49)

def cannon():
    base(SUN)
    box((0,.288,-.102),(.167,.299,.121),INK)
    for i in range(9):
        box((0,.17+i*.032,-.107),(.182,.025,.125),"39343c")
    # Split shell leaves a real opening for the lead spring.
    box((0,.162,0),(.195,.317,.18),SUN,.035)
    box((0,-.13,0),(.043,.272,.166),RUBBER)
    for z in [-.066,.066]:
        box((0,-.129,z),(.195,.283,.05),SUN,.018)
    drum((-.037,-.134,0),.036,.263,CHROME,FRONT)
    for i in range(11):
        ring((-.037,-.236+i*.021,0),.043,.006,METAL,(pi/2,0,.22))
    for s in [-1,1]:
        glyph(BOLT,(s*.098,.135,0),.13,.095,"2156c6",.004).rotation_euler.z=pi/2
        for y in [.23,.266]:
            box((s*.098,y,0),(.006,.016,.071),INK)
        for y in [-.233,.026]:
            drum((s*.098,y,-.063),.011,.01,METAL,SIDE)
    for y,r,w,c in [(-.272,.103,.033,CHROME),(-.296,.101,.018,INK),(-.32,.104,.033,CHROME),(.325,.088,.036,METAL)]:
        drum((0,y,0),r,w,c,FRONT)
    drum((0,.444,0),.031,.228,RUBBER,FRONT,.087)
    for i in range(7):
        drum((0,.347+i*.031,0),.091-i*.008,.025,"39343c",FRONT, .085-i*.008)
    drum((0,.586,0),.012,.072,CHROME,FRONT,.036)
    drum((0,.636,0),.002,.04,INK,FRONT,.014)
    box((0,.004,.098),(.086,.413,.029),RUBBER)
    for y,s in [(.154,1),(-.146,-1)]:
        box((0,y,.139),(.066,.046,.115),CHROME,.009,(s*.52,0,0))
    box((0,.004,.184),(.067,.268,.029),CHROME)
    group("Cannon")
    # Forward swept clear magazine with graphite cores and brass jackets.
    rot=(.23,0,0)
    for i in range(4):
        y=.052+.027*i
        box((0,y,-.237),(.069,.021,.256),YELLOW if i%2 else METAL,.006,rot)
        box((0,y+.019,-.32),(.073,.021,.065),RUBBER,.004,rot)
    group("Load",(0,.095,-.24))
    box((0,.095,-.24),(.091,.131,.283),"97cfe3",.01,rot)
    for z in [-.11,-.374]:
        box((0,.095-(z+.24)*.234,z),(.107,.146,.04),RUBBER,.008,rot)
    group("Mag",(0,.095,-.24))
    bpy.data.objects["Load"].parent=bpy.data.objects["Mag"]
    bpy.data.objects["Load"].location=(0,0,0)
    drum((0,-.386,0),.097,.112,"ff7778",FRONT)
    drum((-.125,-.18,0),.024,.182,CHROME,SIDE)
    box((-.207,-.18,0),(.048,.079,.056),RUBBER,.013)
    group("ChargeHandle",(-.207,-.18,0))
    muzzle(.656)

def stapler():
    base(RED)
    box((0,-.018,-.05),(.226,.56,.113),RUBBER,.024)
    box((0,-.019,.008),(.211,.54,.027),METAL,.006)
    for s in [-1,1]:
        box((s*.11,-.015,-.029),(.014,.48,.055),RED,.005)
        for y in [-.17,.17]:
            drum((s*.119,y,-.035),.015,.009,CHROME,SIDE)
    # Recoil pad and skeleton heel.
    for z in [-.017,-.083]:
        rod((0,-.235,z),(0,-.488,z*1.65),.043,METAL)
    box((0,-.48,-.093),(.153,.091,.232),RUBBER,.024,(-.17,0,0))
    box((0,-.521,-.101),(.158,.036,.234),RED,.014,(-.17,0,0))
    drum((0,-.224,.057),.069,.269,INK,SIDE)
    drum((0,-.224,.057),.048,.28,CHROME,SIDE)
    drum((0,-.224,.057),.026,.286,PURPLE,SIDE,sides=6)
    drum((0,.546,.027),.062,.674,INK,FRONT)
    drum((0,.49,-.103),.043,.588,METAL,FRONT)
    # Bore real vents through the shroud before joining to the inner tube.
    shell=drum((0,.536,.027),.084,.515,"494854",FRONT)
    for modifier in list(shell.modifiers):
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    for i in range(8):
        y=.333+i*.058
        for rot in [SIDE,(0,0,0)]:
            bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.02,depth=.25,location=(0,y,.027),rotation=rot)
            cutter=bpy.context.object
            mod=shell.modifiers.new("Vent","BOOLEAN")
            mod.object=cutter
            bpy.context.view_layer.objects.active=shell
            bpy.ops.object.modifier_apply(modifier=mod.name)
            bpy.data.objects.remove(cutter,do_unlink=True)
    for y in [.277,.786]:
        drum((0,y,.027),.091,.036,RUBBER,FRONT)
    box((0,.886,.027),(.23,.154,.157),CHROME,.019)
    for s in [-1,1]:
        for i in range(3):
            box((s*.115,.845+i*.039,.027),(.008,.022,.091),INK,.003,(.25,0,0))
        box((s*.057,.762,.135),(.021,.06,.095),INK,.005)
    box((0,.965,.027),(.185,.008,.112),INK,.004)
    box((0,.762,.139),(.024,.041,.083),SUN,.005)
    drum((0,-.103,.051),.018,.204,INK,FRONT)
    for i in range(10):
        ring((0,-.191+i*.018,.051),.029,.005,CHROME,(pi/2,0,.18))
    group("Rail")
    box((0,.49,-.108),(.165,.307,.12),INK,.025)
    for i in range(10):
        box((0,.355+i*.03,-.11),(.186,.019,.134),"39343c",.008)
    group("Pump",(0,.49,-.108))
    box((0,.119,.047),(.154,.218,.038),PURPLE,.004)
    group("Mag",(0,.12,.055))
    for i in range(11):
        y=.02+i*.02
        box((0,y,.077),(.186,.017,.018),CHROME,.002)
        for s in [-1,1]:
            box((s*.086,y,.054),(.014,.017,.055),CHROME,.002)
    group("Load")
    bpy.data.objects["Load"].parent=bpy.data.objects["Mag"]
    bpy.data.objects["Load"].location=(0,-.12,-.055)
    box((0,.01,.121),(.244,.535,.08),RED,.024)
    box((0,.054,.163),(.167,.324,.028),RUBBER,.01)
    box((0,.231,.076),(.24,.08,.08),RED,.015)
    for s in [-1,1]:
        box((s*.062,-.16,.181),(.035,.073,.075),RUBBER,.008)
        box((s*.043,-.197,.192),(.013,.006,.026),SUN,.002)
        for i in range(4):
            box((s*.122,.044+i*.041,.122),(.006,.022,.064),SUN,.002,(.47,0,0))
    for i in range(5):
        box((0,.003+i*.036,.179),(.133,.017,.01),METAL,.003)
    group("TopCover",(0,-.224,.057))
    muzzle(.967,.027)

def snips():
    for s in (-1,1):
        # The inner cutting edges meet along the centre line at closure.
        glyph([(s*x,y) for x,y in [(-.032,-.041),(.079,.025),(.063,.46),(0,.712),(-.006,.094)]],
              (0,0,s*.013),1,1,CHROME,.025,-pi/2)
        glyph([(s*x,y) for x,y in [(0,.08),(.021,.092),(0,.69)]],
              (0,0,s*.013+.013),1,1,"fff3de",.003,-pi/2)
        rod((0,0,s*.013),(-s*.067,-.146,s*.013),.023,METAL)
        ring((-s*.082,-.207,s*.013),.071,.021,RED,(0,0,0))
        blade="BladeL" if s<0 else "BladeR"
        group(blade)
        if s<0:
            digit([(.101,-.262,-.076),(.086,-.212,-.025),(.084,-.212,.048),(.093,-.283,.052)],.04)
        else:
            for x in [-.108,-.057]:
                digit([(x,-.291,-.066),(x,-.218,-.036),(x,-.212,.054),(x,-.282,.069)],.026)
        group("Digits"+blade[-1])
        bpy.data.objects["Digits"+blade[-1]].parent=bpy.data.objects[blade]
    drum((0,0,0),.039,.076,SUN)
    box((0,0,.04),(.054,.01,.004),INK)
    group("Bolt")
    # Curled knuckles bridge the moving loops to the fixed heel of the palm.
    oval((.014,-.279,-.077),(.16,.112,.081),WHITE)
    oval((.128,-.253,-.052),(.081,.092,.072),WHITE)
    oval((-.128,-.259,-.065),(.077,.083,.064),WHITE)
    for i in range(2):
        x=-.132-i*.034
        digit([(x+.056,-.316,-.084),(x,-.294,-.061),(x-.012,-.293,.012),(x+.035,-.295,.04)],.027)
    sleeve((.106,-.34,-.092),(.54,-.69,-.47))
    group("TriggerHand",(.014,-.279,-.077))

for f in (cannon,stapler,snips): export(f.__name__,f)
