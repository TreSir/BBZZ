"""Cut real recordings into individual game cues. Requires numpy, scipy and soundfile."""
import json
from pathlib import Path
from math import gcd
import numpy as np
import soundfile as sf
from scipy.signal import resample_poly, butter, sosfilt

root = Path(__file__).resolve().parent
src = root / "sfx-src"
dest = root.parent / "War/audio"
sources = json.loads((src/"sources.json").read_text(encoding="utf8"))
packs = {
    "workshop": ("bart", "68-workshop-sounds"),
    "cast iron": ("bart", "33-metal-clang-sounds-cast-iron-pans"),
    "wood_impact": ("Independent.nu", "35-wooden-crackshitsdestructions"),
    "impcrunch": ("Independent.nu", "5-break-crunch-impacts"),
    "ezwa": ("ezwa / PDSounds，qubodup 剪辑", "6-short-water-splashes"),
    "coin": ("Vinrax", "coin-drop"),
}
rows=[]
used=set()
def cut(name, role, file, begin=0, length=1., fade=.045, threshold=.055):
    if file=="347544.mp3":
        credit="[Freesound #347544 · Computer Mouse Clicks and Double Clicks](https://www.soundofyoutube.com/sfx/computer-mouse-clicks-and-double-clicks-347544)"
    elif isinstance(file,int):
        file=str(file)+".ogg"
        title,artist,url=sources[Path(file).stem]
        credit=f"[{artist} · {title}]({url})"
    else:
        if "." not in file:
            file=f"workshop/workshop - {file}.wav"
        key=next(k for k in packs if file.startswith(k))
        artist,page=packs[key]
        credit=f"[{artist} · {Path(file).name}](https://opengameart.org/content/{page})"
    used.add(file)
    audio,sr=sf.read(src/file,always_2d=True)
    x=audio[round(begin*sr):round((begin+length)*sr)].mean(axis=1)
    x=sosfilt(butter(2,42,fs=sr,btype="highpass",output="sos"),x)
    skip=max(0,np.flatnonzero(abs(x)>threshold*abs(x).max())[0]-int(.005*sr))
    x=x[skip:]
    rate=44100
    d=gcd(sr,rate)
    x=resample_poly(x,rate//d,sr//d)
    k=min(len(x)//3,int(fade*rate))
    x[-k:]*=np.linspace(1,0,k)
    x[:40]*=np.linspace(0,1,40)
    # Balance by strongest 80 ms. Never clip the attack.
    energy=np.cumsum(np.r_[0.,x*x])
    w=min(len(x),3528)
    rms=np.sqrt(max(energy[w:]-energy[:-w])/w)
    x*=min(.85/max(abs(x)),.18/rms)
    sf.write(dest/(name+".wav"),x,rate,subtype="PCM_16")
    rows.append(f"| {role} | `{name}.wav` | {credit} | {begin+skip/sr:.3f} – {begin+length:.3f} |")
    print(name,round(len(x)/rate,2),round(20*np.log10(max(abs(x))),1))

cut("tick","倒数","wood hammering",1,.35)
cut("start","开战","wood on wood thuds",3.56,.46)
cut("pay","军饷","coin_drop.wav",.41,.85)
cut("rally","战吼号角",539956,0,2.24,.58)
cut("step","雪地行军",613849,0,.43)
cut("step2","雪地行军",613849,.97,.49)
cut("step3","雪地行军",613849,1.86,.47)
cut("fall","倒地",384423,0,.78,.14)
cut("shield","盾击","cast iron clangs - Marker #3.wav",0,.37)
cut("block","盾挡箭矢","cast iron clangs - Marker #23.wav",0,.23)
cut("blade","剑击",326868,0,.34)
cut("blade2","剑击",267301,2.38,.43)
cut("dash","剑士突进",391449,.83,.48)
cut("bolt","星弹飞出",391444,.39,.37)
cut("spark","星弹命中","clink",.28,.39)
cut("chain","星弹连锁","jingle4",.12,.48)
cut("slam","雪怪砸地","wood_impact/crack07.mp3.flac",0,.72)
cut("evolve","雪怪进化","wood_impact/crack03.mp3.flac",.06,1.32,.17)
cut("paw","雪球鼠扑击","wood on wood 2",.09,.25)
cut("paw2","雪球鼠扑击","wood on wood 2",1.16,.26)
cut("thrust","长枪突刺","wood on concrete",.26,.38)
cut("arrow","长弓松弦",394185,.05,.36)
cut("pierce","箭入木",534956,.08,.36)
cut("blink","暗影鼬闪现",789389,0,.48)
cut("knife","短刀突袭",267301,1.31,.42)
cut("seed","灵羊发射",709597,.81,.45)
cut("splash","种子命中","ezwa-water_splash/water_splash-05.flac",0,.176,.025)
cut("heal","灵羊治疗","ping",.14,.69,.13)
cut("tusk","巨象冲撞","thuds",.85,.55)
cut("stomp","巨象践踏","wood_impact/crack06.mp3.flac",.05,.91,.13)
cut("cannon","水晶炮出膛",522613,2.745,.53,.13)
cut("burst","水晶炮命中","impcrunch/impactcrunch03.mp3.flac",.04,.68)
cut("siege","水晶受击","metal drop",.12,.65)
cut("warning","己方遇袭","metal clatter",.32,.97,.21)
cut("break","水晶破碎","wood_impact/crack03.mp3.flac",1.26,1.31,.17)
cut("victory","胜利鼓声",522613,0,2.65,.22)
cut("defeat","败退与装备散落","loud clatter",0,1.57,.22)
cut("draw","平局","wood clatter",0,1.06,.15)

# Unified UI click comes from Softline UI Sounds FREE (Cozy Chunky). The pack is not kept in
# this repository, so the shipped click.wav stays as-is unless the source is available locally.
click_src = root.parent/".tools/sfx-audition/softline/Softline_UI_Sounds_FREE/Cozy_Chunky/WAV/cozychunky_button_click_01.wav"
if click_src.exists():
    x,sr=sf.read(click_src,always_2d=True)
    x=x.mean(axis=1)
    x=x[:np.flatnonzero(abs(x)>abs(x).max()*10**(-60/20))[-1]+int(.012*sr)]
    d=gcd(sr,44100)
    x=resample_poly(x,44100//d,sr//d)
    x*=10**(-1.4/20)/max(abs(x))
    k=int(.002*44100); x[:k]*=np.linspace(0,1,k)
    k=int(.008*44100); x[-k:]*=np.linspace(1,0,k)
    sf.write(dest/"click.wav",x,44100,subtype="PCM_16")
    print("click",round(len(x)/44100,2),round(20*np.log10(max(abs(x))),1))
rows.insert(0,"| 统一界面点击 | `click.wav` | [The Cooked Works · Softline UI Sounds FREE（Cozy Chunky · button click）](https://the-cooked-works.itch.io/softline-ui-sounds-free) | 素材自带单发 |")

(src/"used.json").write_text(json.dumps(sorted(used),indent=2))
head="""# 雪岭之巅 · 音效来源

界面统一点击音 `click.wav` 取自 The Cooked Works 的 Softline UI Sounds FREE（Cozy Chunky · button click），按素材许可可用于游戏成品、无需署名，但不单独再分发素材文件。该音由作者合成制作，不是实录。

其余游戏音效均为实录音频，发布页均标注 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/deed.zh-hans)。Freesound 素材使用公开的 OGG 试听文件，OpenGameArt 使用下载包；PDSounds 的水声由 ezwa 录制，Independent.nu 的撞击声与木裂声通过 OpenGameArt 收录。

每个实录音效只取一段录音，处理包括截取、去除低频杂音、转为 44.1 kHz 单声道、调整电平和淡入淡出，保留原速和音高。法术使用真实物件的挥动、金属敲击和水花拟音。战吼来自塑料水管吹奏，原作者加过混响。鼓点来自厨房打击录音。没有人声配音。

| 用途 | 游戏文件 | 作者与原始素材 | 截取范围（秒） |
|---|---|---|---|
"""
(dest/"来源.md").write_text(head+"\n".join(rows)+"\n",encoding="utf8")

