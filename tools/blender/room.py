"""Build the tabletop set. Axes in Blender are right, away, up."""
import sys, random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent))
from studio import *
rng=random.Random(77)

def monitor():
    shell="336cc7"
    drum((0,0,.45),3.7,.9,NAVY,top=3)
    box((0,0,1),(6,4,1.2),INK,.52)
    box((0,1,5.6),(8.9,6.4,8.4),NAVY,1.35)
    box((0,1,5.6),(9.6,7,9),shell,1.42)
    box((0,-2.4,5.6),(11,3.6,9.6),shell,1.21)
    box((0,-3.93,5.86),(9.7,.8,7.88),"254277",.39)
    box((0,-4.23,5.86),(9.15,.45,7.25),"0876db",.21)
    glyph(BOLT,(1.12,-4.48,6),6.1,6.35,"7ddfff")
    for i in range(3):
        z=8.62-i*1.46
        box((-3.65,-4.47,z),(.98,.08,.78),NAVY)
        box((-3.65,-4.52,z),(.82,.05,.62),"7ddfff")
    box((-3.87,-4.5,9),(.46,.08,.21),"7ddfff")
    box((-3.65,-4.56,7.18),(.72,.04,.43),NAVY)
    box((-3.65,-4.52,6.69),(.58,.07,.15),"7ddfff")
    box((-3.65,-4.55,6.12),(1.12,.05,.12),WHITE)
    for i in range(3):
        box((-3.88+.23*i,-4.56,5.68),(.09,.06,.42),NAVY)
    box((0,-4.47,2.74),(8.88,.05,.36),"7ddfff")
    for i in range(4):
        drum((2+i*.68,-4.21,1.59),.19,.22,METAL,FRONT)
    for i in range(10):
        for x in [-4.81,4.81]:
            box((x,.26*i,6),(.12,.12,2),INK)
    for i in range(3):
        box((0,1,3+i*1.7),(9.04,4,.15),METAL)

def book(index):
    c=[TEAL,WINE,NAVY][index]
    box((0,0,0),(5.86,4.31,.998),"e3b585",.09)
    for i in range(29):
        box((0,rng.uniform(-.025,.025),-.46+i*.032),(rng.uniform(5.86,5.90),4.32,.016),rng.choice(["b88057","ffdfac","c99469"]),.004)
    for s in (-1,1):
        box((0,0,s*.534),(6,4.49,.132),c,.06)
        for x in (-2.59,2.59):
            box((x,0,s*.601),(.034,4.44,.01),CREAM,.002)
    box((0,-2.113,0),(6,.42,1.194),c,.2)
    if index==0: glyph(BOLT,(0,-2.331,0),2.2,.99,CREAM)
    if index==1:
        for i in range(20):
            for j in range(3):
                if (i+j)%2: box((i*.30-2.85,-2.327,(j-1)*.29),(.3,.011,.29),"de815b",0)
    if index==2: crown(0,-2.337,0,1.24,CREAM)
    for s in (-1,1):
        for x in (2.51,2.61,2.73):
            box((s*x,-2.34,0),(.044,.016,.92),CREAM,.002)
    for i in range(73):
        box((rng.uniform(-2.9,2.9),-2.328,rng.choice([-1,1])*rng.uniform(.32,.46)),(rng.uniform(.018,.135),.009,rng.uniform(.012,.064)),CREAM,0,(0,rng.uniform(-.7,.7),0))

def ruler():
    box((0,0,0),(9,2.2,.18),SUN,.045)
    for i in range(121):
        h=.46 if i%10==0 else (.31 if i%5==0 else .155)
        x=(i-60)*.073
        for s in (-1,1):
            box((x,s*(1.09-h*.5),.092),(.017,h,.009),INK,0)
        if i%5==0: box((x,-1.1,.036),(.018,.01,.09),INK,0)
    for x in (-3.97,3.97):
        drum((x,0,.095),.21,.04,INK)
        drum((x,0,.12),.185,.045,METAL)
        box((x,0,.145),(.28,.039,.009),INK,0,(0,0,.35))
    glyph(CROWN,(0,0,.1),1.12,1.53,INK,.01,pi/2)
    box((0,-.49,.097),(.91,.081,.009),INK,0)

def window():
    box((0,.8,10),(41,.32,20),"fff4ba")
    group("Sky")
    for i in range(12):
        x=rng.uniform(-20,20)
        for j in range(9):
            z=2*j+rng.random()
            rod((x,.42,z),(x+.86,.42,z+2.4),.093,"865d40")
            for s in (-1,1):
                oval((x+.43+s*.54,.33,z+1),(.87,.077,.34),"939053",(0,-s*.67,0))
            x+=.86
    group("Garden")
    for i in range(24):
        box((0,0,.36+i*.84),(41,.44,.25),"945035",.064,(.22,0,0))
    for x in (-20,-14,0,14,20):
        box((x,-.28,10),(.47 if abs(x)==20 else .066,.21,20),CREAM)
    for z in (0,20): box((0,0,z),(42,1.64,.46),WHITE)
    group("Blinds")

def posters():
    for x in (-3,3):
        box((x,0,0),(5.5,.1,5.6),"ccaa84")
        box((x,-.063,0),(5.15,.034,5.24),INK)
        for s in (-1,1): box((x+s*2.22,-.14,2.61),(.55,.025,1.35),CREAM,.01,(0,s*.78,0))
    crown(-3,-.092,0,4.31,SUN)
    for i in range(6):
        box((-4.55+i*.58,-.11,-1.49),(.081,.05,rng.uniform(.19,1.55)),SUN)
    burst=[(cos(i*pi/15)*r,sin(i*pi/15)*r) for i in range(30) for r in [2.76 if i%2 else 1.84]]
    glyph(burst,(3,-.111,0),1,1,RED)
    box((3,-.2,.2),(2.64,.15,2.61),INK)
    box((3,-.29,.2),(2.41,.07,2.39),CREAM)
    for s in (-1,1):
        drum((3+s*.48,-.37,.21),.26,.07,INK,FRONT)
        box((3+s*.53,-.44,.49),(1.35,.07,.15),INK,.02,(0,-s*.48,0))
    for i in range(6): box((2.38+i*.25,-.36,-.52),(.21,.05,.34),INK)
    for i in range(10):
        for j in range(3):
            box((3.5+.32*i,-.24,-3.34+.32*j+.06*i),(.32,.04,.32),INK if (i+j)%2 else WHITE,0,(0,-.18,0))

def cup():
    drum((0,0,2),1.29,4,NAVY)
    drum((0,0,4),1.31,.12,INK)
    for z in (.21,3.84): ring((0,0,z),1.28,.06,SUN,(0,0,0))
    for i in range(8):
        a=i*pi/4
        z=5.8+i*.21
        x,y=.91*cos(a),.91*sin(a)
        drum((x,y,z-1.2),.24,3,[SUN,WINE,TEAL][i%3],sides=6)
        drum((x,y,z+.57),.24,.55,CREAM,top=.067,sides=6)
        drum((x,y,z+.93),.069,.19,INK,top=.012,sides=6)

def case():
    box((0,0,0),(9,1.68,1.52),WINE,.44)
    for s in (-1,1):
        box((0,s*.82,.11),(8.61,.095,.21),INK)
        for i in range(40): box((i*.21-4.1,s*.88,.11),(.13,.04,.15),METAL)
        box((-3,s*.97,-.13),(.33,.14,.7),SUN,.04,(0,.28,0))

def board():
    box((0,0,0),(38,.6,12),"21534d")
    for s in (-1,1):
        box((s*19,0,0),(.54,.92,12.65),"94613c")
        box((0,0,s*6),(38,1.36,.52),"94613c")
    for i in range(9):
        box((-14+i*.43,-.32,sin(i*.6)),(.6,.06,.05),WHITE,.01,(0,-cos(i*.6),0))
    for i in range(3):
        box((9.5+(i-1)*.75,-.32,.7 if i==1 else 2),(3,.055,.084),WHITE,.01,(0,(i-1)*pi/3,0))

def podium():
    box((0,0,0),(4.94,2.53,1.36),NAVY,.14)
    for s in (-1,1): box((0,0,s*.61),(5,2.6,.18),SUN)
    for i in range(9): drum((i*.51-2,0,.74),.19,2,[WHITE,CREAM,MINT][i%3],FRONT)

def globe():
    drum((0,0,.24),1.32,.48,NAVY,top=.84)
    drum((0,0,.86),.23,1.4,SUN)
    ring((0,0,3),2.13,.07,SUN)
    oval((0,0,3),(2,2,2),"258abb")
    for i in range(21):
        a=i*2.4
        h=sin(i*4)*1.38
        r=(4-h*h)**.5
        oval((r*sin(a),r*cos(a),3+h),(.52,.57,.38),MINT)

def tape():
    box((0,0,0),(.92,.39,.66),RED,.089)
    cross=[(-1,3),(1,3),(1,1),(3,1),(3,-1),(1,-1),(1,-3),(-1,-3),(-1,-1),(-3,-1),(-3,1),(-1,1)]
    for side in [-1,1]:
        box((0,side*.125,0),(.894,.201,.624),WHITE,.075)
        glyph(cross,(0,side*.226,0),.068,.068,RED,.009)
        box((side*.156,0,.38),(.066,.12,.15),RED)
    box((0,0,.452),(.378,.12,.068),RED)

if "--medkit" in sys.argv:
    export("tape",tape)
    sys.exit(0)

for i in range(3): export('book'+str(i),lambda:book(i))
for build in (monitor,keyboard,lamp,fan,soda_cup,speaker,ruler,window,posters,cup,case,board,podium,globe,tape):
    export(build.__name__,build)
export("desk",lambda:box((0,0,0),(34,34,1),"c67a40",.14))
export("wall",lambda:box((0,0,0),(1,1,1),"cfa994",.016))

def ink():
    drum((0,0,.014),2.55,.028,"23146d",sides=64)
    drum((0,0,.007),2.61,.014,"3565ff",sides=64)
    for i in range(9):
        x,y=cos(i*2.4),-sin(i*2.4)
        oval((x*2.25,y*2.25,.008),(.4+i*.055,.4+i*.055,.016),"23146d")
        oval((x*3.25,y*3.25,.004),(.12,.12,.019),"23146d")
        if i%3==0: oval((x*1.9,y*1.9,.032),(.42,.21,.012),"5670bc")

def strip():
    box((0,0,.035),(8,.61,.21),NAVY,.065)
    box((0,0,-.081),(7.91,.55,.094),"bfffff")
    for i in (-1,1):
        box((i*3.74,0,6),(.042,.042,12),METAL)

export("ink",ink)
export("strip",strip)

def spring():
    box((0,0,.117),(3.2,3.2,.234),"ff5981",.11)
    box((0,0,.238),(3,3,.086),"fff3de",.042)
    for y in (-.62,.22):
        glyph([(-1,y), (0,y+.67), (1,y), (1,y-.42), (0,y+.21), (-1,y-.42)],
              (0,0,.29),1,1,"ed2358",.022,-pi/2)

export("spring",spring)

def rubber_box():
    box((0,0,0),(4,2.6,1.48),WHITE,.18)
    box((-.36,0,0),(2.76,2.64,1.52),NAVY,.1)
    for x in (-1.38,.63):
        box((x,0,0),(.26,2.66,1.54),RED,.063)
    crown(-.36,-1.339,0,1.06,SUN)

export("rubber_box",rubber_box)
