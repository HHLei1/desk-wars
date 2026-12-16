"""Desk Wars viewmodels. Adapted lever and grip layout from xiao-dong-xi/build_weapons.py."""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from studio import *

RUBBER="292633"
CHROME="c6bfcc"

def glove(z):
    oval((-.031,.08,z-.118),(.112,.133,.112),WHITE)
    for i in range(3):
        oval((-.105,.159-i*.08,z-.052),(.052,.045,.091-i*.006),WHITE,(.12,.39,-.13))
    oval((.095,.065,z-.039),(.051,.106,.067),WHITE,(.45,.16,.15))
    a=Vector((-.049,.027,z-.197))
    b=Vector((-.158,-.088,z-.525))
    axis=(a-b).normalized()
    rot=axis.to_track_quat('Z','Y').to_euler()
    drum((a+b)/2,.071,(a-b).length,INK,rot)
    for i in range(16):
        drum(a-axis*(.071+.017*i),.074,.011,RUBBER,rot)
    drum(a,.105,.073,WHITE,rot)
    ring(a-axis*.029,.091,.014,WHITE,rot)
    group("Glove")

def cannon():
    drum((0,.005,0),.106,.47,SUN,FRONT,sides=12)
    for y,r,w,c in [(-.239,.109,.017,RUBBER),(-.263,.111,.035,CHROME),
                    (-.29,.107,.021,INK),(-.31,.105,.025,CHROME),(.243,.103,.024,METAL)]:
        drum((0,y,0),r,w,c,FRONT)
    drum((0,.404,0),.027,.31,RUBBER,FRONT,.099)
    for i in range(12):
        drum((0,.262+i*.025,0),.101-i*.0063,.018,"39343c",FRONT)
    drum((0,.586,0),.012,.072,CHROME,FRONT,.031)
    drum((0,.632,0),.004,.033,INK,FRONT,.013)
    box((0,-.102,.135),(.064,.361,.023),CHROME,.01)
    for y in (.074,-.274):
        box((0,y,.115),(.064,.027,.056),CHROME,.011,(.22,0,0))
    # Decal on upper left facet
    mark=glyph(BOLT,(-.073,.09,.073),.059,.15,"2156c6",.0018)
    mark.rotation_euler=(pi/2,-pi/4,0)
    group("Cannon")
    drum((0,-.364,0),.091,.099,"d5142f",FRONT)
    drum((0,-.411,0),.081,.012,RED,FRONT)
    group("Clicker")
    glove(0)

def stapler():
    box((0,.103,-.079),(.213,.804,.066),RUBBER,.021)
    box((0,.105,-.042),(.196,.789,.018),CHROME)
    drum((0,-.222,.002),.073,.24,INK,SIDE)
    drum((0,-.222,.002),.043,.251,METAL,SIDE)
    group("Base")
    box((0,.123,.077),(.213,.793,.115),RED,.042)
    box((0,.087,.13),(.166,.47,.036),RUBBER,.017)
    box((0,.123,.002),(.159,.75,.057),METAL,.011)
    for s in (-1,1):
        for i in range(12):
            box((s*.082,.153+i*.027,.002),(.012,.021,.046),WHITE,.002)
        for i in range(3):
            box((s*.107,.275+i*.048,.075),(.005,.024,.07),SUN,.001,(.43,0,0))
    group("Jaw",(0,-.222,0))
    glove(-.04)

def snips():
    for s in (-1,1):
        # The inner cutting edges meet along the centre line at closure.
        glyph([(s*x,y) for x,y in [(-.032,-.041),(.079,.025),(.063,.46),(0,.712),(-.006,.094)]],
              (0,0,s*.013),1,1,CHROME,.025,-pi/2)
        glyph([(s*x,y) for x,y in [(0,.08),(.021,.092),(0,.69)]],
              (0,0,s*.013+.013),1,1,"fff3de",.003,-pi/2)
        box((0,-.07,s*.013),(.043,.16,.026),METAL)
        ring((0,-.206,s*.013),.086,.023,RED,(0,0,0))
        group("BladeL" if s<0 else "BladeR")
    drum((0,0,0),.039,.076,SUN)
    box((0,0,.04),(.054,.01,.004),INK)
    group("Bolt")
    glove(-.082)
    bpy.data.objects["Glove"].location.y=-.297

for f in (cannon,stapler,snips): export(f.__name__,f)
