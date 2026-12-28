# Usage: blender -b -P tools/plates.py -- out.png street|post|paving, then convert to assets/{street,lamp-post,paving}.webp
# Flat, front-on plates for the lens lab. Units are metres; each plate is rendered orthographically
# so the page can put it at a known depth and project it itself.
import bpy, random, math, sys
out=sys.argv[sys.argv.index('--')+1]; which=sys.argv[sys.argv.index('--')+2]
random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.samples=96; sc.cycles.use_denoising=True
try:
    pr=bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type='METAL'; pr.get_devices()
    for d in pr.devices: d.use=True
    sc.cycles.device='GPU'
except Exception as e: print('cpu',e)
sc.view_settings.view_transform='Standard'
sc.render.film_transparent=True; sc.render.image_settings.file_format='PNG'; sc.render.image_settings.color_mode='RGBA'
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes['Background']
def mat(name,col,rough=.8,scale=3,var=.25,bump=.0,emit=None,es=0,brick=False):
    m=bpy.data.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']
    b.inputs['Roughness'].default_value=rough
    if emit:
        b.inputs['Base Color'].default_value=(0,0,0,1); b.inputs['Emission Color'].default_value=(*emit,1); b.inputs['Emission Strength'].default_value=es
        g=n.new('ShaderNodeNewGeometry'); sp=n.new('ShaderNodeSeparateXYZ'); l.new(g.outputs['Position'],sp.inputs[0])
        nz=n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=.55; nz.inputs['Detail'].default_value=3; l.new(g.outputs['Position'],nz.inputs['Vector'])
        r=n.new('ShaderNodeMapRange'); r.inputs[1].default_value=.35; r.inputs[2].default_value=.68; r.inputs[3].default_value=.62; r.inputs[4].default_value=1.05; l.new(nz.outputs['Fac'],r.inputs[0])
        z=n.new('ShaderNodeMapRange'); z.inputs[1].default_value=.5; z.inputs[2].default_value=2.7; z.inputs[3].default_value=.5; z.inputs[4].default_value=1.1; l.new(sp.outputs['Z'],z.inputs[0])
        mu=n.new('ShaderNodeMath'); mu.operation='MULTIPLY'; l.new(r.outputs[0],mu.inputs[0]); l.new(z.outputs[0],mu.inputs[1])
        ms=n.new('ShaderNodeMath'); ms.operation='MULTIPLY'; ms.inputs[1].default_value=es; l.new(mu.outputs[0],ms.inputs[0]); l.new(ms.outputs[0],b.inputs['Emission Strength'])
        return m
    tc=n.new('ShaderNodeTexCoord'); nz=n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=scale; nz.inputs['Detail'].default_value=8
    l.new(tc.outputs['Object'],nz.inputs['Vector']); r=n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.3; r.color_ramp.elements[1].position=.7
    r.color_ramp.elements[0].color=(*[c*(1-var) for c in col],1); r.color_ramp.elements[1].color=(*[min(1,c*(1+var)) for c in col],1)
    l.new(nz.outputs['Fac'],r.inputs['Fac']); l.new(r.outputs['Color'],b.inputs['Base Color'])
    if bump:
        bp=n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=bump; bp.inputs['Distance'].default_value=.02; l.new(nz.outputs['Fac'],bp.inputs['Height']); l.new(bp.outputs['Normal'],b.inputs['Normal'])
    return m
def box(x0,x1,z0,z1,y0,y1,m,bev=.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=((x0+x1)/2,(y0+y1)/2,(z0+z1)/2)); o=bpy.context.object; o.scale=(x1-x0,y1-y0,z1-z0)
    bpy.ops.object.transform_apply(location=True,rotation=False,scale=True); o.data.materials.append(m)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=2
    return o
def cam(cx,cz,width,W,H,top=False):
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=width; o=bpy.data.objects.new('c',c); sc.collection.objects.link(o)
    if top: o.location=(cx,cz,10)
    else: o.location=(cx,-40,cz); o.rotation_euler=(math.pi/2,0,0)
    sc.camera=o; sc.render.resolution_x=W; sc.render.resolution_y=H; sc.render.resolution_percentage=100
def area(loc,rot,size,col,e,sy=None):
    L=bpy.data.lights.new('a','AREA'); L.energy=e; L.color=col; L.size=size
    if sy: L.shape='RECTANGLE'; L.size_y=sy
    o=bpy.data.objects.new('a',L); o.location=loc; o.rotation_euler=rot; sc.collection.objects.link(o); return o
def point(loc,col,e,r=.1):
    L=bpy.data.lights.new('p','POINT'); L.energy=e; L.color=col; L.shadow_soft_size=r; o=bpy.data.objects.new('p',L); o.location=loc; sc.collection.objects.link(o)

if which=='street':
    bg.inputs['Color'].default_value=(.16,.24,.42,1); bg.inputs['Strength'].default_value=.42
    stones=[mat('s%d'%i,c,.9,1.6,.22,.5) for i,c in enumerate([(.42,.36,.29),(.36,.25,.19),(.46,.42,.36),(.31,.30,.30),(.40,.27,.2)])]
    trim=mat('trim',(.52,.48,.42),.8,4,.12,.2); dark=mat('dark',(.035,.04,.05),.35,2,.2); frame=mat('frame',(.05,.055,.06),.5); roof=mat('roof',(.08,.09,.11),.7,5,.2)
    warm=[mat('w%d'%i,(0,0,0),emit=c,es=s) for i,(c,s) in enumerate([((1,.62,.28),1.0),((1,.72,.42),.75),((1,.55,.2),.6),((.95,.8,.6),.55)])]
    shop=[mat('sh%d'%i,(0,0,0),emit=c,es=s) for i,(c,s) in enumerate([((1,.7,.36),1.15),((1,.62,.26),1.0),((1,.8,.55),.95)])]
    awn=[mat('aw%d'%i,c,.8,6,.15) for i,c in enumerate([(.28,.05,.045),(.04,.13,.11),(.07,.08,.16),(.3,.2,.07)])]
    # gate: 5 m tall, 3 m opening, centred on x=0
    st=stones[2]
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,2.5)); g=bpy.context.object; g.scale=(5.4,1.0,5.0); bpy.ops.object.transform_apply(scale=True); g.data.materials.append(st)
    box_=box(-1.5,1.5,-1,2.7,-2,2,st,0); bpy.ops.mesh.primitive_cylinder_add(vertices=96,radius=1.5,depth=4,location=(0,0,2.7),rotation=(math.pi/2,0,0)); cyl=bpy.context.object
    for c in (box_,cyl):
        md=g.modifiers.new('x','BOOLEAN'); md.object=c; md.operation='DIFFERENCE'; md.solver='EXACT'; c.hide_render=True
    for a in range(-6,7):  # voussoirs
        t=a*math.pi/13; o=box(-.15,.15,1.52,1.95 if a else 2.1,-.6,-.48,trim,.015); o.rotation_euler=(0,t,0); o.location=(0,0,2.7)
    box(-2.85,2.85,4.72,5.0,-.72,.5,trim); box(-1.75,-1.45,2.5,2.7,-.62,.4,trim); box(1.45,1.75,2.5,2.7,-.62,.4,trim)
    for x in (-2.55,2.25): box(x,x+.3,0,4.72,-.62,-.4,trim)
    box(-1.5,1.5,0,4.3,3.0,3.05,mat('court',(0,0,0),emit=(1,.6,.27),es=.5),0)
    # terraces either side
    for side in (-1,1):
        x=2.7
        while x<24:
            wd=random.choice([5.2,6.4,7.6]); ht=random.choice([9.6,9.9,10.2]); m=random.choice(stones); a,b=(x,x+wd) if side>0 else (-x-wd,-x)
            yb=random.uniform(0,.35); box(a,b,0,ht,yb,yb+3,m); box(a-.05,b+.05,ht-.35,ht,yb-.28,yb+.5,trim); box(a,b,3.35,3.6,yb-.18,yb+.2,trim); box(a+.1,b-.1,ht,ht+.7,yb+.5,yb+3,roof)
            n=int(wd//1.75); gap=wd/n
            for fl in range(2):
                for k in range(n):
                    cx=a+gap*(k+.5); z=4.15+fl*2.7; lit=random.random()<.42
                    box(cx-.5,cx+.5,z,z+1.7,yb-.02,yb+.1,random.choice(warm) if lit else dark,0)
                    box(cx-.62,cx+.62,z-.14,z,yb-.17,yb+.1,trim); box(cx-.6,cx+.6,z+1.7,z+1.88,yb-.11,yb+.1,trim)
                    for q in (-.5,-.025,.45): box(cx+q,cx+q+.05,z,z+1.7,yb-.06,yb,frame,0)
                    box(cx-.5,cx+.5,z+.95,z+1.0,yb-.06,yb,frame,0)
            s=random.choice(shop); box(a+.45,b-.45,.55,2.75,yb-.02,yb+.1,s,0); box(a+.35,b-.35,0,.55,yb-.1,yb+.1,frame); 
            q=a+.7
            while q<b-.8:   # things standing in the window
                ww=random.uniform(.18,.5); box(q,q+ww,.55,random.uniform(.9,1.75),yb-.04,yb-.02,random.choice([dark,frame,awn[1],awn[3]]),.01); q+=ww+random.uniform(.25,.9)
            k=a+.45
            while k<b-.4: box(k-.04,k+.04,.5,2.8,yb-.09,yb,frame,0); k+=(wd-.9)/round((wd-.9)/1.15)
            aw=box(a+.3,b-.3,2.72,2.8,yb-1.0,yb,random.choice(awn)); aw.rotation_euler=(0,0,0)
            box(a+.3,b-.3,2.5,2.74,yb-1.02,yb-.98,random.choice(awn),0)
            area(((a+b)/2,yb-.7,2.45),(0,0,0),wd-1,(1,.66,.34),22,.4)
            x+=wd
    for x in (-2.0,2.0): point((x,-1.0,3.1),(1,.62,.3),34)
    for x in range(-22,23,5): point((x,-5,3.4),(1,.64,.32),110,.2)
    area((0,-14,16),(math.radians(42),0,0),40,(.42,.58,1),420,10)
    cam(0,6.5,44,3072,908)
elif which=='post':
    bg.inputs['Color'].default_value=(.16,.24,.42,1); bg.inputs['Strength'].default_value=.5
    iron=mat('iron',(.03,.034,.036),.42,14,.2,.1)
    def cyl(r0,r1,z0,z1):
        bpy.ops.mesh.primitive_cone_add(vertices=40,radius1=r0,radius2=r1,depth=z1-z0,location=(0,0,(z0+z1)/2)); o=bpy.context.object; o.data.materials.append(iron); bpy.ops.object.shade_smooth(); return o
    for r0,r1,z0,z1 in [(.17,.17,0,.12),(.15,.1,.12,.5),(.115,.115,.5,.56),(.07,.045,.56,2.9),(.075,.075,1.2,1.25),(.07,.07,2.86,2.92),(.045,.1,2.92,3.06),(.12,.12,3.06,3.1),(.06,.02,3.5,3.62)]: cyl(r0,r1,z0,z1)
    box(-.3,.3,2.7,2.73,-.015,.015,iron,.005)
    point((0,-.1,3.3),(1,.68,.36),30,.17); area((-3,-4,3),(math.radians(70),0,math.radians(-35)),2,(1,.7,.4),60); area((3,-3,4),(math.radians(60),0,math.radians(40)),3,(.4,.55,1),40)
    cam(0,1.85,.95,256,1024); sc.camera.data.ortho_scale=3.8  # sensor fit: tall side = 3.8 m
elif which=='paving':
    bg.inputs['Color'].default_value=(1,1,1,1); bg.inputs['Strength'].default_value=.8
    ms=[mat('p%d'%i,(v,v*.97,v*.93),.75,7,.18,.4) for i,v in enumerate([.2,.24,.28,.225,.26])]
    bpy.ops.mesh.primitive_plane_add(size=8,location=(0,0,-.02)); bpy.context.object.data.materials.append(mat('gr',(.07,.068,.065),.95,20,.2))
    R=10; h=4/R
    rows=[]
    for r in range(R):   # courses that wrap at 4 m in x and y
        L=[.5,.6,.7,.5,.65,.55,.5]; random.shuffle(L); off=random.random()*.5
        rows.append((L,off))
    for r,(L,off) in enumerate(rows):
        x=off
        for ln in L:
            m=random.choice(ms); dz=random.uniform(-.006,.006)
            for sx in (-4,0):
                a=x+sx-2; 
                if a<2 and a+ln>-2: box(a+.008,a+ln-.008,-.1,dz,r*h-2+.008,(r+1)*h-2-.008,m,.012)
            x+=ln
    L=bpy.data.lights.new('s','SUN'); L.energy=2.2; L.angle=.3; o=bpy.data.objects.new('s',L); o.rotation_euler=(math.radians(25),math.radians(-38),0); sc.collection.objects.link(o)
    cam(0,0,4,1024,1024,True)
sc.render.filepath=out; bpy.ops.render.render(write_still=True)
