#!/usr/bin/env python3
"""Gera arte pixel ORIGINAL do Dark Realm (direcao: ARPG pixel sombrio top-down).
Nenhum asset copiado. Saida: assets/pixel/*.png. Deterministico (seed fixa)."""
import os, random, math
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "pixel")
os.makedirs(OUT, exist_ok=True)
rng = random.Random(19122026)
OL = (12, 10, 18, 255)  # contorno

def img(w, h): return Image.new("RGBA", (w, h), (0,0,0,0))
def save(im, name): im.save(os.path.join(OUT, name)); print(name, im.size)
def R(d, x, y, w, h, c):
    if w>0 and h>0: d.rectangle([x, y, x+w-1, y+h-1], fill=c)
def shade(c, f): return tuple(max(0,min(255,int(v*f))) for v in c[:3]) + (255,)

def outline(im):
    px = im.load(); w,h = im.size; src = im.copy(); sp = src.load()
    for y in range(h):
        for x in range(w):
            if sp[x,y][3] == 0:
                for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx,ny = x+dx,y+dy
                    if 0<=nx<w and 0<=ny<h and sp[nx,ny][3]>0:
                        px[x,y] = OL; break
    return im

# ---------- Personagens humanoides 40x48, 4 frames: idle, walk1, walk2, attack ----------
def humanoid(pal, kind):
    W,H = 40,48; sheet = img(W*4,H)
    for f in range(4):
        im = img(W,H); d = ImageDraw.Draw(im)
        bob = [0,-1,0,0][f]; leg = [0,3,-3,0][f]; arm = [0,-2,2,0][f]
        skin, cloth, cloth2, metal, accent = pal
        # capa atras
        if kind in ("kael","cultista","xama"):
            cape = accent if kind=="kael" else shade(cloth,0.55)
            for i in range(16):
                wdt = 12 + i//3
                R(d, 20-wdt//2-3, 16+i+bob, wdt, 1, shade(cape, 1.0-i*0.02))
        # pernas/botas
        R(d, 14, 34+bob, 5, 9+leg, shade(cloth2,0.8)); R(d, 22, 34+bob, 5, 9-leg, shade(cloth2,0.65))
        R(d, 13, 43+leg, 7, 3, (38,26,18,255)); R(d, 21, 43-leg, 7, 3, (30,20,14,255))
        # torso
        R(d, 13, 17+bob, 15, 18, cloth); R(d, 13, 17+bob, 15, 3, shade(cloth,1.25))
        R(d, 13, 29+bob, 15, 3, shade(cloth2,0.7))  # cinto
        R(d, 19, 29+bob, 3, 3, (212,170,60,255))
        for i in range(4): R(d, 15+i*4, 21+bob, 2, 7, shade(cloth,0.78))  # placas/pregas
        if kind=="kael":
            R(d, 18, 20+bob, 5, 8, accent)  # tabardo carmesim
            R(d, 19, 22+bob, 3, 3, (255,190,70,255))
        # ombreiras
        R(d, 8, 15+bob, 7, 6, metal); R(d, 26, 15+bob, 7, 6, shade(metal,0.85))
        R(d, 9, 13+bob, 2, 3, shade(metal,1.3)); R(d, 29, 13+bob, 2, 3, shade(metal,1.2))
        # braco esquerdo + escudo (kael/esqueleto)
        R(d, 8, 21+bob+arm, 5, 10, shade(cloth,0.85))
        if kind in ("kael","esqueleto"):
            R(d, 3, 22+bob+arm, 8, 13, shade(metal,0.9)); R(d, 4, 23+bob+arm, 6, 11, shade(metal,1.12))
            R(d, 6, 26+bob+arm, 2, 5, accent)
        # braco direito / arma
        if f == 3:  # ataque: braco estendido + arco da lamina
            R(d, 27, 19+bob, 9, 5, shade(cloth,0.9))
            for i in range(14):
                a = -1.2 + i*0.16
                x = int(34 + math.cos(a)*9); y = int(14 + math.sin(a)*12)
                R(d, x, y, 3, 3, (255,210,120,220))
            R(d, 33, 8, 3, 14, (220,228,240,255)); R(d, 34, 6, 1, 4, (255,255,255,255))
        else:
            R(d, 28, 21+bob-arm, 5, 10, shade(cloth,0.8))
            if kind in ("kael","esqueleto","brutamontes"):
                R(d, 32, 26+bob-arm, 3, 13, (205,215,230,255)); R(d, 31, 24+bob-arm, 5, 3, (120,85,40,255))
            elif kind in ("cultista","xama"):
                R(d, 33, 12+bob-arm, 2, 26, (90,62,36,255))
                R(d, 31, 7+bob-arm, 6, 6, accent); R(d, 32, 8+bob-arm, 4, 4, shade(accent,1.5))
            elif kind == "arqueiro":
                for i in range(16):
                    a = -1.35 + i*0.18
                    R(d, int(33+math.cos(a)*5), int(24+bob-arm+math.sin(a)*13), 2, 2, (110,76,42,255))
        # cabeca
        if kind == "esqueleto" or kind == "arqueiro":
            R(d, 15, 4+bob, 11, 11, (222,216,196,255)); R(d, 17, 13+bob, 7, 4, (200,192,168,255))
            R(d, 17, 8+bob, 3, 3, (10,8,14,255)); R(d, 22, 8+bob, 3, 3, (10,8,14,255))
            R(d, 18, 9+bob, 1, 1, (255,60,40,255)); R(d, 23, 9+bob, 1, 1, (255,60,40,255))
            for i in range(3): R(d, 18+i*2, 14+bob, 1, 3, (90,84,70,255))
        elif kind in ("cultista","xama"):
            R(d, 13, 2+bob, 15, 15, shade(cloth,0.75))  # capuz
            R(d, 16, 6+bob, 9, 9, (16,12,22,255))
            R(d, 17, 9+bob, 2, 2, accent); R(d, 22, 9+bob, 2, 2, accent)
            R(d, 15, 1+bob, 11, 3, shade(cloth,1.15))
        else:
            R(d, 15, 5+bob, 11, 11, skin)
            R(d, 14, 2+bob, 13, 6, metal); R(d, 14, 2+bob, 13, 2, shade(metal,1.35))  # elmo
            R(d, 19, 0+bob, 3, 4, accent)  # pluma/crista
            R(d, 16, 10+bob, 9, 2, shade(metal,0.7))  # viseira
            R(d, 17, 10+bob, 2, 1, (255,120,60,255)); R(d, 22, 10+bob, 2, 1, (255,120,60,255))
            if kind == "brutamontes":
                R(d, 12, 1+bob, 4, 5, (230,220,195,255)); R(d, 25, 1+bob, 4, 5, (230,220,195,255))
        sheet.alpha_composite(outline(im), (f*W,0))
    return sheet

PALS = {
 "kael": ((198,150,112,255),(96,104,122,255),(52,44,40,255),(168,178,196,255),(150,22,34,255)),
 "esqueleto": ((222,216,196,255),(92,84,74,255),(60,54,46,255),(140,128,108,255),(150,60,30,255)),
 "arqueiro": ((222,216,196,255),(70,84,62,255),(48,52,40,255),(120,116,100,255),(90,140,70,255)),
 "cultista": ((180,140,110,255),(84,40,110,255),(44,28,60,255),(90,70,120,255),(190,90,255,255)),
 "xama": ((180,140,110,255),(36,96,84,255),(26,58,50,255),(90,130,110,255),(80,255,190,255)),
 "brutamontes": ((150,110,84,255),(110,66,44,255),(64,44,32,255),(150,130,110,255),(200,90,40,255)),
}
for kind, pal in PALS.items(): save(humanoid(pal, kind), f"{kind}.png")

# Lobo 48x32
def wolf():
    W,H=48,32; sheet=img(W*4,H)
    for f in range(4):
        im=img(W,H); d=ImageDraw.Draw(im); bob=[0,-1,0,0][f]; leg=[0,3,-3,0][f]
        fur=(86,82,104,255); dark=shade(fur,0.65); lite=shade(fur,1.45)
        for (x,l) in [(10,leg),(16,-leg),(30,-leg),(36,leg)]:
            R(d,x,20+bob,4,9+l,dark); R(d,x-1,29+l,6,2,(24,22,30,255))
        R(d,6,10+bob,32,13,fur); R(d,6,10+bob,32,4,lite)
        for i in range(9): R(d,8+i*4,8+bob-(i%2),3,4,dark)  # juba espinhosa
        R(d,2,6+bob,7,4,dark); R(d,0,4+bob,4,4,dark)  # cauda
        hx = 38 + (3 if f==3 else 0)
        R(d,hx,8+bob,10,10,fur); R(d,hx+8,12+bob,6,5,shade(fur,0.85))  # focinho
        R(d,hx+12,12+bob,2,2,(16,14,20,255))
        R(d,hx+2,4+bob,3,5,dark); R(d,hx+6,4+bob,3,5,dark)  # orelhas
        R(d,hx+5,11+bob,2,2,(255,70,50,255))
        if f==3:
            R(d,hx+9,17+bob,5,3,(120,30,34,255))
            for i in range(3): R(d,hx+9+i*2,16+bob,1,3,(240,238,228,255))
        sheet.alpha_composite(outline(im),(f*W,0))
    return sheet
save(wolf(),"lobo.png")

# Guardiao de Pedra 64x72
def guardian():
    W,H=64,72; sheet=img(W*4,H)
    for f in range(4):
        im=img(W,H); d=ImageDraw.Draw(im); bob=[0,-1,0,0][f]; leg=[0,2,-2,0][f]
        stone=(96,100,112,255); dark=shade(stone,0.6); lite=shade(stone,1.3); moss=(52,96,58,255); core=(255,110,30,255)
        R(d,18,52+bob,10,16+leg,dark); R(d,37,52+bob,10,16-leg,shade(stone,0.5))
        R(d,15,67+leg,15,4,dark); R(d,35,67-leg,15,4,dark)
        R(d,14,24+bob,37,32,stone); R(d,14,24+bob,37,5,lite)
        for i in range(26):  # rachaduras/musgo deterministico
            x=15+((i*37+f*7)%35); y=26+((i*23)%28)
            R(d,x,y,3,2,moss if i%3 else dark)
        R(d,27,34+bob,11,11,shade(core,0.55)); R(d,29,36+bob,7,7,core); R(d,31,38+bob,3,3,(255,220,150,255))
        R(d,4,26+bob,12,26,dark); R(d,49,26+bob,12,26,shade(stone,0.55))  # bracos
        R(d,2,50+bob,15,9,stone); R(d,48,50+bob,15,9,shade(stone,0.8))  # punhos
        if f==3: R(d,44,14+bob,16,16,shade(stone,0.75)); R(d,50,8+bob,4,8,core)
        R(d,22,6+bob,21,19,stone); R(d,22,6+bob,21,4,lite)
        for i in range(5): R(d,23+i*4,1+bob-(i%2)*2,3,6,dark)  # coroa de pedra
        R(d,26,13+bob,4,4,core); R(d,36,13+bob,4,4,core)
        R(d,28,20+bob,9,2,(20,18,26,255))
        sheet.alpha_composite(outline(im),(f*W,0))
    return sheet
save(guardian(),"guardiao.png")

# ---------- Props ----------
def prop(name,w,h,fn):
    im=img(w,h); fn(ImageDraw.Draw(im)); save(outline(im),name)

def pine(d):
    R(d,22,58,6,14,(74,50,34,255))
    for i,(y,wd) in enumerate([(38,44),(24,36),(10,26),(0,15)]):
        c=[(22,58,38,255),(28,74,46,255),(34,90,54,255),(44,108,62,255)][i]
        for r in range(16):
            wdt=int(wd*(r/16)); R(d,25-wdt//2,y+r,wdt,1,shade(c,0.75+0.35*r/16))
        for i2 in range(14): R(d,8+((i2*29+i*7)%34),y+3+((i2*11)%12),2,2,shade(c,1.5))
prop("pinheiro.png",50,72,pine)
def deadtree(d):
    R(d,18,26,7,42,(96,84,74,255)); R(d,19,26,2,42,(130,116,100,255))
    for (x,y,dx,dy) in [(20,30,-14,-16),(22,24,15,-18),(21,36,-16,-8),(22,32,16,-6)]:
        for i in range(16): R(d,x+int(dx*i/16),y+int(dy*i/16),3,3,(96,84,74,255))
    R(d,12,64,20,4,(70,60,52,255))
prop("arvore_morta.png",44,70,deadtree)
def rock(d):
    for r in range(22):
        wdt=int(38*math.sin(math.pi*(r+3)/28)); R(d,20-wdt//2,4+r,wdt,1,shade((104,106,116,255),0.7+0.5*r/22))
    for i in range(10): R(d,6+((i*23)%28),6+((i*13)%16),4,2,(62,110,64,255))
prop("rocha.png",40,28,rock)
def torch(d):
    R(d,7,16,4,30,(92,64,40,255)); R(d,4,12,10,7,(70,70,84,255))
    for (x,y,w,h,c) in [(5,2,8,12,(255,120,30,255)),(6,4,6,9,(255,180,60,255)),(8,6,3,6,(255,240,180,255))]: R(d,x,y,w,h,c)
prop("tocha.png",18,48,torch)
def campfire(d):
    for i in range(10):
        a=i/10*math.pi*2; R(d,int(24+math.cos(a)*19)-3,int(34+math.sin(a)*8)-3,7,6,(110,108,116,255))
    R(d,12,34,26,5,(96,64,38,255)); R(d,16,30,20,5,(74,48,30,255))
    for (x,y,w,h,c) in [(17,8,16,26,(255,110,26,255)),(20,13,11,21,(255,170,52,255)),(23,18,6,15,(255,236,170,255))]: R(d,x,y,w,h,c)
prop("fogueira.png",50,44,campfire)
def tent(d):
    for r in range(34):
        wdt=int(64*r/34); R(d,34-wdt//2,4+r,wdt,1,shade((128,104,72,255),0.7+0.4*r/34))
    for r in range(24):
        wdt=int(22*r/24); R(d,34-wdt//2,16+r,wdt,1,(34,26,30,255))
    R(d,32,0,4,8,(90,64,40,255)); R(d,36,0,10,5,(150,30,40,255))
    for i in range(8): R(d,8+i*7,34,4,3,shade((128,104,72,255),0.6))
prop("tenda.png",68,42,tent)
def barrel(d):
    R(d,3,4,20,26,(122,86,52,255)); R(d,3,4,20,4,(150,110,66,255))
    R(d,2,10,22,3,(80,80,92,255)); R(d,2,22,22,3,(80,80,92,255))
    for i in range(4): R(d,6+i*5,5,2,24,shade((122,86,52,255),0.75))
prop("barril.png",26,32,barrel)
def crate(d):
    R(d,2,4,28,26,(132,98,60,255)); R(d,2,4,28,4,(160,122,76,255))
    for i in range(26): R(d,3+i,5+i,3,3,shade((132,98,60,255),0.7)); R(d,27-i,5+i,3,3,shade((132,98,60,255),0.8))
prop("caixa.png",32,32,crate)
def tomb(d):
    R(d,6,6,20,30,(128,130,140,255)); R(d,6,6,20,5,(160,162,172,255))
    R(d,13,12,6,12,shade((128,130,140,255),0.65)); R(d,10,16,12,4,shade((128,130,140,255),0.65))
    R(d,2,34,28,4,(90,92,100,255)); R(d,6,28,6,4,(62,110,64,255))
prop("tumulo.png",32,40,tomb)
def banner(d):
    R(d,4,0,4,56,(80,58,38,255)); R(d,4,2,26,4,(110,84,50,255))
    R(d,10,6,20,34,(128,24,38,255)); R(d,10,6,20,4,(164,36,52,255))
    for i in range(8): R(d,10+i*2,40+i,20-i*4,1,shade((128,24,38,255),0.85))
    R(d,17,16,6,10,(232,190,90,255)); R(d,19,13,2,4,(232,190,90,255))
prop("estandarte.png",34,58,banner)
def portal(d):
    for (x,y,w,h) in [(4,10,12,66),(60,10,12,66)]: 
        R(d,x,y,w,h,(104,106,118,255)); R(d,x,y,w,6,(140,142,154,255))
        for r in range(6): R(d,x,y+10+r*11,w,2,shade((104,106,118,255),0.65))
    R(d,0,0,76,14,(116,118,130,255)); R(d,0,0,76,4,(150,152,164,255))
    for r in range(58):
        wdt=int(34*math.sin(math.pi*(r+4)/66))
        R(d,38-wdt//2,16+r,wdt,1,(70,40,140,200))
    for r in range(50):
        wdt=int(22*math.sin(math.pi*(r+4)/58))
        R(d,38-wdt//2,20+r,wdt,1,(150,90,255,190))
    R(d,35,26,6,34,(220,190,255,220))
prop("portal.png",76,80,portal)
def wall(d):
    R(d,0,14,96,50,(100,102,114,255))
    for i in range(6): R(d,i*16,2,11,16,(112,114,126,255))
    for r in range(5):
        R(d,0,22+r*9,96,2,shade((100,102,114,255),0.6))
        for i in range(6): R(d,(i*16+(8 if r%2 else 0))%96,14+r*9,2,9,shade((100,102,114,255),0.7))
    for i in range(16): R(d,(i*37)%92,18+(i*19)%42,5,3,(58,104,62,255))
prop("muralha.png",96,66,wall)
def tower(d):
    R(d,8,22,44,66,(104,106,118,255)); R(d,4,12,52,14,(116,118,130,255))
    for i in range(4): R(d,6+i*13,2,9,12,(124,126,138,255))
    R(d,25,34,10,16,(30,26,38,255)); R(d,28,37,4,6,(255,170,70,255))
    for r in range(6): R(d,8,30+r*10,44,2,shade((104,106,118,255),0.62))
prop("torre.png",60,90,tower)
def chest(d):
    R(d,3,12,30,18,(110,74,42,255)); R(d,3,6,30,10,(134,92,52,255))
    R(d,3,14,30,3,(190,150,70,255)); R(d,15,12,6,9,(220,180,80,255)); R(d,17,16,2,3,(60,44,20,255))
prop("bau.png",36,32,chest)
def mushroom(d):
    R(d,8,12,5,9,(220,210,190,255)); R(d,2,4,17,9,(60,190,210,255)); R(d,5,6,3,3,(220,255,255,255)); R(d,12,8,3,3,(220,255,255,255))
prop("cogumelo.png",21,22,mushroom)
def grass(d):
    for i in range(9):
        x=2+i*3; h=8+((i*7)%10)
        for r in range(h): R(d,x+int(math.sin(r*0.5+i)*1.5),22-r,2,1,shade((52,110,58,255),0.7+r/h*0.7))
prop("grama.png",28,24,grass)
def fence(d):
    for i in range(4): R(d,4+i*14,6,5,26,(104,76,48,255)); R(d,4+i*14,2,5,6,(126,94,58,255))
    R(d,0,12,56,4,(92,66,42,255)); R(d,0,22,56,4,(84,60,38,255))
prop("cerca.png",56,34,fence)
def bones(d):
    R(d,4,14,20,4,(226,220,200,255)); R(d,2,11,6,6,(226,220,200,255)); R(d,22,11,6,6,(226,220,200,255))
    R(d,10,4,11,10,(232,226,206,255)); R(d,12,8,2,3,(20,18,26,255)); R(d,17,8,2,3,(20,18,26,255))
prop("ossos.png",30,20,bones)
def npc(d):
    R(d,13,34,5,10,(70,58,48,255)); R(d,22,34,5,10,(60,50,42,255))
    R(d,12,16,16,20,(96,76,110,255)); R(d,12,16,16,3,(124,100,140,255))
    R(d,7,18,5,13,(84,66,98,255)); R(d,28,18,5,13,(84,66,98,255))
    R(d,14,4,12,12,(204,158,118,255)); R(d,13,1,14,6,(70,58,86,255))
    R(d,16,10,2,2,(24,20,30,255)); R(d,22,10,2,2,(24,20,30,255))
prop("npc.png",40,48,npc)

# Icones de itens 24x24 x10 (ordem dos slots)
def icons():
    sheet=img(240,24)
    for idx in range(10):
        im=img(24,24); d=ImageDraw.Draw(im)
        steel=(190,198,214,255); gold=(222,178,84,255); leather=(140,96,58,255); gem=(190,90,255,255)
        if idx==0:
            for i in range(15): R(d,6+i,17-i,3,3,steel)
            R(d,4,15,7,3,(120,85,40,255)); R(d,3,18,4,4,leather)
        elif idx==1:
            R(d,5,3,14,15,steel); R(d,7,5,10,11,shade(steel,0.75)); R(d,11,8,2,6,gold)
        elif idx==2:
            R(d,5,6,14,10,steel); R(d,5,6,14,3,shade(steel,1.2)); R(d,11,2,2,5,(190,40,52,255)); R(d,7,12,10,2,shade(steel,0.6))
        elif idx==3:
            R(d,7,4,10,15,steel); R(d,3,5,5,7,shade(steel,0.85)); R(d,16,5,5,7,shade(steel,0.85)); R(d,10,8,4,7,(150,30,44,255))
        elif idx==4:
            R(d,4,8,7,11,leather); R(d,13,8,7,11,shade(leather,0.85)); R(d,4,6,7,3,steel); R(d,13,6,7,3,steel)
        elif idx==5:
            R(d,5,5,6,13,leather); R(d,13,5,6,13,shade(leather,0.85)); R(d,4,17,9,4,shade(leather,0.7)); R(d,12,17,9,4,shade(leather,0.6))
        elif idx==6:
            R(d,3,10,18,5,leather); R(d,10,9,5,7,gold); R(d,12,11,1,3,(60,44,20,255))
        elif idx==7:
            for i in range(12):
                a=math.pi*(i/11); R(d,int(12+math.cos(a)*7)-1,int(4+math.sin(a)*7),2,2,gold)
            R(d,9,13,6,7,gem); R(d,11,15,2,3,shade(gem,1.6))
        elif idx==8:
            for i in range(16):
                a=i/16*math.pi*2; R(d,int(12+math.cos(a)*6)-1,int(14+math.sin(a)*6)-1,3,3,gold)
            R(d,10,3,4,4,gem)
        else:
            R(d,8,4,8,15,(150,120,200,255)); R(d,10,7,4,8,gem); R(d,6,19,12,3,gold)
        sheet.alpha_composite(outline(im),(idx*24,0))
    return sheet
save(icons(),"icones.png")

# Textura de luz radial + orbe projetil
def light_tex():
    im=img(128,128); px=im.load()
    for y in range(128):
        for x in range(128):
            dist=math.hypot(x-64,y-64)/64
            a=max(0.0,1-dist); px[x,y]=(255,255,255,int(255*a*a))
    return im
save(light_tex(),"luz.png")
def orb_tex():
    im=img(16,16); d=ImageDraw.Draw(im)
    for r,c in [(7,(255,255,255,90)),(5,(255,255,255,180)),(3,(255,255,255,255))]:
        d.ellipse([8-r,8-r,8+r,8+r],fill=c)
    return im
save(orb_tex(),"orbe.png")

# ---------- Chao do mundo inteiro: 72x154 unidades * 32px ----------
def ground():
    U=32; W,H=72*U,154*U
    im=Image.new("RGBA",(W,H),(24,30,24,255)); d=ImageDraw.Draw(im)
    r=random.Random(777)
    def tile(tx,ty,base,var):
        x,y=tx*U,ty*U
        R(d,x,y,U,U,shade(base,r.uniform(0.88,1.12)))
        for i in range(46):
            R(d,x+r.randrange(30),y+r.randrange(30),2,2,shade(base,r.uniform(0.65,1.35)))
        if var=="grama":
            for i in range(7): R(d,x+r.randrange(29),y+r.randrange(24),2,6,shade((52,110,58,255),r.uniform(0.7,1.3)))
        elif var=="pedra":
            R(d,x,y,U,2,shade(base,0.62)); R(d,x,y,2,U,shade(base,0.7))
            R(d,x+((tx*7+ty*3)%20),y+((tx*3+ty*11)%20),7,4,shade(base,1.18))
        elif var=="terra":
            for i in range(5): R(d,x+r.randrange(26),y+r.randrange(28),5,3,shade(base,0.72))
    # ty: 0 = norte (ruinas, z=-140) .. 153 = sul (acampamento, z=14)
    for ty in range(154):
        z = 14 - ty
        for tx in range(72):
            x = tx - 36
            if z < -92: base,var=(58,56,66,255),"pedra"       # ruinas
            elif z < -48: base,var=(36,52,40,255),"grama"     # floresta morta
            elif z < -12: base,var=(52,58,40,255),"grama"     # estrada (margens)
            else: base,var=(66,60,48,255),"terra"             # acampamento
            tile(tx,ty,base,var)
    # estrada de pedra (x -3.5..3.5) com bordas
    for ty in range(154):
        z=14-ty
        for tx in range(32,40):
            base=(78,70,62,255) if z>=-92 else (70,68,80,255)
            tile(tx,ty,base,"pedra")
        for tx in (31,40): tile(tx,ty,(70,62,50,255),"terra")
    # praca do acampamento
    for ty in range(138,154):
        for tx in range(24,48): tile(tx,ty,(104,94,80,255),"pedra")
    # arena das ruinas
    for ty in range(2,20):
        for tx in range(22,50): tile(tx,ty,(78,76,90,255),"pedra")
    # manchas escuras / poca
    for i in range(90):
        cx,cy=r.randrange(W),r.randrange(H); rad=r.randrange(18,58)
        d.ellipse([cx-rad,cy-rad//2,cx+rad,cy+rad//2],fill=(0,0,0,13))
    for i in range(14):
        cx,cy=r.randrange(W),r.randrange(H)
        d.ellipse([cx-28,cy-10,cx+28,cy+10],fill=(52,74,110,130))
        d.ellipse([cx-26,cy-8,cx+20,cy+6],fill=(90,130,180,120))
    return im
save(ground(),"chao_mundo.png")
print("OK")
