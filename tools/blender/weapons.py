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

def sleeve(wrist,end):
    a,b=Vector(wrist),Vector(end)
    axis=(b-a).normalized()
    rot=axis.to_track_quat('Z','Y').to_euler()
    drum((a+b)/2,.089,(b-a).length,JACKET,rot,.146)
    for dist,r,w,c in [(0,.102,.066,WHITE),(.047,.089,.023,INK),(.083,.109,.07,RED),(.19,.12,.045,CREAM)]:
        drum(a+axis*dist,r,w,c,rot)

def hands():
    # Trigger palm, curled digits and hooked index inside the bow.
    oval((.046,-.246,-.206),(.103,.09,.104),WHITE)
    for i in range(2):
        oval((-.05,-.151-i*.018,-.205-i*.059),(.069,.066,.038),WHITE,(.14,.23,0))
    oval((-.017,-.083,-.132),(.051,.058,.031),WHITE)
    oval((-.088,-.195,-.153),(.043,.091,.039),WHITE,(-.32,0,.11))
    sleeve((.041,-.291,-.239),(.249,-.54,-.46))
    # Support palm cups the ribbed rail from below.
    oval((-.052,.292,-.185),(.124,.112,.078),WHITE)
    for i in range(3):
        oval((.071,.36-i*.066,-.125),(.053,.043,.078),WHITE,(0,.33,0))
    oval((-.129,.245,-.126),(.047,.055,.086),WHITE,(-.41,-.24,0))
    oval((-.112,.327,-.124),(.053,.054,.085),WHITE,(-.19,-.15,0))
    sleeve((-.126,.266,-.234),(-.79,-.04,-.65))
    group("Glove")

def base(color):
    box((0,-.191,-.211),(.126,.122,.322),RUBBER,.032,(-.27,0,0))
    box((0,-.23,-.363),(.141,.145,.038),METAL,.014,(-.27,0,0))
    box((0,-.043,-.183),(.066,.207,.023),color)
    box((0,.052,-.128),(.066,.024,.117),color)
    rod((0,-.066,-.071),(0,-.04,-.15),.015,INK)
    box((0,.288,-.102),(.167,.299,.121),INK)
    for i in range(9):
        box((0,.17+i*.032,-.107),(.182,.025,.125),"39343c")
    group("Base")
    hands()

def cannon():
    base(SUN)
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
    # Forward swept clear magazine with graphite cores and brass jackets.
    rot=(.23,0,0)
    for i in range(4):
        y=.052+.027*i
        box((0,y,-.237),(.069,.021,.256),YELLOW if i%2 else METAL,.006,rot)
        box((0,y+.019,-.32),(.073,.021,.065),RUBBER,.004,rot)
    box((0,.095,-.24),(.091,.131,.283),"97cfe3",.01,rot)
    for z in [-.11,-.374]:
        box((0,.095-(z+.24)*.234,z),(.107,.146,.04),RUBBER,.008,rot)
    group("Cannon")
    drum((0,-.386,0),.097,.112,"ff7778",FRONT)
    group("Clicker")
    muzzle(.656)

def stapler():
    base(RED)
    box((0,.103,-.062),(.213,.804,.066),RUBBER,.021)
    box((0,.105,-.027),(.196,.789,.018),CHROME)
    drum((0,-.222,.002),.09,.24,INK,SIDE)
    drum((0,-.222,.002),.058,.251,METAL,SIDE)
    group("Rail")
    box((0,.123,.077),(.233,.793,.135),RED,.042)
    box((0,.087,.142),(.166,.47,.046),RUBBER,.017)
    box((0,.123,.002),(.179,.75,.057),METAL,.011)
    for s in (-1,1):
        for i in range(12):
            box((s*.092,.18+i*.027,-.007),(.018,.021,.068),CHROME,.002)
        for i in range(3):
            box((s*.117,.275+i*.048,.075),(.005,.024,.07),SUN,.001,(.43,0,0))
    group("Jaw",(0,-.222,0))
    muzzle(.53,.016)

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
            oval((.082,-.234,.006),(.048,.084,.056),WHITE,(0,0,.18))
        else:
            for i in range(3):
                oval((-.128+i*.047,-.248,.017),(.035,.078,.044),WHITE)
        group("Digits"+blade[-1])
        bpy.data.objects["Digits"+blade[-1]].parent=bpy.data.objects[blade]
    drum((0,0,0),.039,.076,SUN)
    box((0,0,.04),(.054,.01,.004),INK)
    group("Bolt")
    # Curled knuckles bridge the moving loops to the fixed heel of the palm.
    oval((.006,-.274,-.068),(.196,.123,.093),WHITE)
    oval((-.125,-.234,-.056),(.081,.092,.068),WHITE)
    oval((.135,-.237,-.059),(.074,.101,.078),WHITE)
    sleeve((.123,-.338,-.065),(.54,-.69,-.39))
    group("Glove")

for f in (cannon,stapler,snips): export(f.__name__,f)
