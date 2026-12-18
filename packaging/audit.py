#!/usr/bin/env python3
"""Audit Linux/macOS/Windows release archives. Optionally execute the packaged Linux binary itself."""
import argparse, hashlib, json, os, pathlib, plistlib, re, struct, subprocess, tempfile, zipfile
P=pathlib.Path
FORBIDDEN={"tests","source","snapshots","artifacts","exports","__pycache__",".git",".codex",".aws","packaging"}
NOTICES={"Notices/Godot-LICENSE.txt","Notices/Godot-COPYRIGHT.txt","Notices/artwork/Noto-CJK-LICENSE.txt",
         "Notices/district/HarborSignsTC-LICENSE.txt","Notices/market/type/OFL.txt","Notices/story/type/OFL.txt",
         "Notices/crossing/type/OFL.txt"}
SCENES=("shell/main","player/player","district/district","weather/weather","foley/foley","story/story",
        "market/market","crossing/crossing","life/life","neighbors/neighbors")
def check(ok,msg):
    if not ok: raise ValueError(msg)
def safe(name):
    path=pathlib.PurePosixPath(name)
    return name and not path.is_absolute() and "\\" not in name and all(
        i not in FORBIDDEN and i not in {".","..",""} for i in name.split("/")) and not name.startswith("~")
def verify_shader_includes(shaders):
    """Every shader include in the exported pack must be loadable from that pack."""
    for name, code in shaders.items():
        code = re.sub(rb"/\*.*?\*/", b"", code, flags=re.S)
        for raw in re.findall(rb'(?m)^[ \t]*#[ \t]*include[ \t]+"([^"\r\n]+)"', code):
            target = raw.decode("utf-8")
            if target.startswith("res://"):
                target = target.removeprefix("res://")
            else:
                target = str(pathlib.PurePosixPath(name).parent / target)
            check(safe(target) and target.endswith(".gdshaderinc") and target in shaders,
                  f"missing or unsafe shader include: {name} -> {target}")

def pck(data):
    check(data[:4]==b"GDPC","not a Godot pack")
    v,major,minor,_,flags,base,index=struct.unpack_from("<5IQQ",data,4)
    check(v in (3,4) and (major,minor)==(4,8) and flags in (0,2),"unexpected PCK version or flags")
    check(base<=index<len(data),"bad PCK file base/table")
    n,=struct.unpack_from("<I",data,index); pos=index+4
    names={}; shaders={}; check(0<n<=50000,"bad entry count")
    for _ in range(n):
        length,=struct.unpack_from("<I",data,pos); pos+=4
        check(0<length<4096 and pos+length+36<=len(data),"invalid directory entry")
        name=data[pos:pos+length].rstrip(b"\0").decode().removeprefix("res://"); pos+=length
        start,size,md5,flags=struct.unpack_from("<QQ16sI",data,pos); pos+=36
        check(safe(name) and name not in names,"unsafe or duplicate PCK name: "+name)
        check(flags==0 and start+base+size<=index,"invalid or nonstandalone PCK file")
        check(not name.endswith((".py",".sh",".md",".gdignore",".log",".bak",".pem",".key",".env",".zip",".tpz"))
              and "motion_smoke" not in name and not name.startswith("renderlab/run"),"development payload: "+name)
        entry=data[base+start:base+start+size]
        if md5!=bytes(16): check(hashlib.md5(entry,usedforsecurity=False).digest()==md5,"PCK digest mismatch: "+name)
        names[name]=hashlib.sha256(entry).hexdigest()
        if name.endswith((".gdshader", ".gdshaderinc")): shaders[name]=entry
    verify_shader_includes(shaders)
    for scene in SCENES:
        check(any(i in names for i in (scene+".tscn",scene+".tscn.remap")), "missing required scene "+scene)
    check("project.binary" in names and any("courier_head.glb" in i for i in names),"missing project or character")
    landmark = any(i in names for i in ("landmark/landmark.tscn","landmark/landmark.tscn.remap"))
    if landmark: check(any("RecorderTC.otf" in i for i in names),"missing landmark typeface")
    workpier = any(i in names for i in ("workpier/workpier.tscn","workpier/workpier.tscn.remap"))
    if workpier: check(any(i.startswith("workpier/type/") and i.endswith(".otf.import") for i in names),
                       "missing working pier typeface")
    for secret in (b"/workspace/scratch/",b"/home/agent/",b"/tmp/wugang-package-",b"BEGIN PRIVATE KEY"):
        check(secret not in data,"private build path or material in PCK")
    return {"landmark":landmark,"workpier":workpier,"pck_entries":n,"pck_sha256":hashlib.sha256(data).hexdigest(),"resources_digest":
            hashlib.sha256(json.dumps(names,sort_keys=True,separators=(",",":")).encode()).hexdigest()}
def macho(binary):
    magic,n=struct.unpack_from(">II",binary)
    check(magic==0xcafebabe and n==2, "macOS executable is not 2-slice Mach-O")
    cpu=set(); spans=[]
    for i in range(n):
        kind,_,off,size,alignment=struct.unpack_from(">5I",binary,8+i*20)
        check(alignment<30 and off%(1<<alignment)==0 and size>=32 and off+size<=len(binary),"bad Mach-O slice")
        head,inside,_,filetype=struct.unpack_from("<4I",binary,off)
        check(head==0xfeedfacf and inside==kind and filetype==2, "unexpected inner Mach-O")
        spans.append((off,off+size)); cpu.add(kind)
    check(sorted(spans)[0][1]<=sorted(spans)[1][0] and cpu=={0x1000007,0x100000c},"wrong or overlapping slices")
    return ["x86_64","arm64"]
def pe64(binary):
    check(len(binary)>=64 and binary[:2]==b"MZ","missing DOS header")
    off,=struct.unpack_from("<I",binary,0x3c)
    check(64<=off<=len(binary)-24 and binary[off:off+4]==b"PE\0\0","missing PE signature")
    machine,sections,_,_,_,optional,flags=struct.unpack_from("<HHIIIHH",binary,off+4)
    start=off+24
    check(machine==0x8664 and sections>0 and flags&2 and not flags&0x2000,"expected x86-64 executable, not DLL")
    check(112<=optional and start+optional+40*sections<=len(binary),"truncated PE32+ headers")
    magic,=struct.unpack_from("<H",binary,start)
    address,=struct.unpack_from("<I",binary,start+16)
    subsystem,=struct.unpack_from("<H",binary,start+68)
    check(magic==0x20b and subsystem==2 and address>0,"expected Windows graphical PE32+ launch entry")
    section_table=start+optional
    covers_entry=False
    for i in range(sections):
        row=section_table+40*i
        virt_size,virt_addr,raw_size,raw_pos=struct.unpack_from("<4I",binary,row+8)
        characteristics,=struct.unpack_from("<I",binary,row+36)
        if raw_size: check(raw_pos>=section_table+40*sections and raw_pos+raw_size<=len(binary),"invalid PE section span")
        if characteristics&0x20000000 and virt_addr<=address<virt_addr+min(virt_size,raw_size):
            covers_entry=True
    check(covers_entry,"entry must lie in a file-backed executable section")
    return ["x86_64"]

def audit(folder):
    report={}
    for plat,file in (("linux","Wugang-Linux-x86_64.zip"),("macos","Wugang-macOS-universal.zip"),("windows","Wugang-Windows-x86_64.zip")):
        path=folder/file
        with zipfile.ZipFile(path) as z:
            names=z.namelist(); check(len(set(names))==len(names) and all(safe(i) for i in names),"unsafe ZIP names")
            check(z.testzip() is None,"ZIP integrity")
            check(NOTICES.issubset(set(names)),"engine or font notice missing")
            runtime=[i for i in names if not i.startswith("Notices/")]
            if plat=="linux":
                check(set(runtime)=={"Wugang.x86_64","Wugang.pck"},"unexpected Linux files: "+str(runtime))
                exe="Wugang.x86_64"; pack="Wugang.pck"; e=z.read(exe)
                check(e[:6]==b"\x7fELF\x02\x01" and struct.unpack_from("<H",e,18)[0]==62,"expected 64-bit x86 ELF")
                detail={"arch":["x86_64"]}
            elif plat=="windows":
                check(set(runtime)=={"Wugang.exe","Wugang.pck"},"unexpected Windows files: "+str(runtime))
                exe="Wugang.exe"; pack="Wugang.pck"; detail={"arch":pe64(z.read(exe))}
            else:
                plists=[i for i in runtime if i.endswith(".app/Contents/Info.plist")]
                check(len(plists)==1,"need one app Info.plist")
                contents=plists[0].removesuffix("Info.plist"); info=plistlib.loads(z.read(plists[0]))
                check(info["CFBundlePackageType"]=="APPL" and info["CFBundleIdentifier"]=="game.wugang.harbor","bundle metadata")
                exe=contents+"MacOS/"+info["CFBundleExecutable"]
                packs=[i for i in names if i.startswith(contents+"Resources/") and i.endswith(".pck")]
                check(len(packs)==1,"expected one game pack")
                expected={exe,packs[0],plists[0],contents+"PkgInfo",contents+"Resources/icon.icns",contents+"Resources/PrivacyInfo.xcprivacy"}
                check(set(runtime)==expected,"unexpected or missing Mac bundle contents")
                pack=packs[0]; detail={"arch":macho(z.read(exe)),"bundle_id":info["CFBundleIdentifier"]}
            check(z.getinfo(exe).external_attr>>16&0o111,"executable bit missing")
            info=pck(z.read(pack))
            expected_notices=NOTICES | ({"Notices/landmark/type/OFL.txt"} if info["landmark"] else set())
            if info["workpier"]: expected_notices |= {"Notices/workpier/type/OFL.txt"}
            check(set(names)-set(runtime)==expected_notices,"unexpected notice or missing active font attribution")
            report[plat]=detail | info | {"zip_sha256":hashlib.sha256(path.read_bytes()).hexdigest()}
    # These presets select the same compatibility profile and no platform-specific assets.
    check(len({entry["pck_sha256"] for entry in report.values()})==1,"unexpected platform-specific game resources")
    return report

def linux_smoke(folder, graphical):
    # Never extract into a user's real home, checkout, or editor project.
    with tempfile.TemporaryDirectory(prefix="wugang-runtime-") as tmp:
        base=P(tmp); path=base/"game"; path.mkdir()
        with zipfile.ZipFile(folder/"Wugang-Linux-x86_64.zip") as z:
            for n in ("Wugang.x86_64","Wugang.pck"): (path/n).write_bytes(z.read(n))
        exe=path/"Wugang.x86_64"; exe.chmod(0o700)
        env=os.environ.copy()
        for k in ("HOME","XDG_DATA_HOME","XDG_CONFIG_HOME","XDG_CACHE_HOME","XDG_STATE_HOME","XDG_RUNTIME_DIR"):
            d=base/k.lower(); d.mkdir(mode=0o700); env[k]=str(d)
        if graphical: check(env.get("DISPLAY") and env.get("XAUTHORITY"),"an authorized private DISPLAY is required")
        tests=[("isolated title",["--headless"],[]),("isolated harbor",["--headless"],["--","--wugang-smoke"])]
        if graphical: tests.append(("OpenGL harbor",["--display-driver","x11","--rendering-method","gl_compatibility",
                          "--resolution","640x360"],["--","--wugang-smoke"]))
        for name,driver,user in tests:
            p=subprocess.run([exe,*driver,"--verbose","--audio-driver","Dummy","--fixed-fps","30","--quit-after","24",*user],
                             cwd=base,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=220)
            text=p.stdout.decode(errors="replace")
            markers=("SCRIPT ERROR:","ERROR:","Failed loading resource","Cannot open file")
            faults="\n".join(line for line in text.splitlines() if any(marker in line for marker in markers))
            check(p.returncode==0 and "Godot Engine v4.8.stable" in text and not faults,
                  f"{name} failed (exit {p.returncode}): {faults[:4000]}\n"+text[-4800:])
            if graphical and name=="OpenGL harbor": check("OpenGL" in text,"GL initialization not observed")
            print(name+": PASS")

if __name__=="__main__":
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("folder",type=P); ap.add_argument("--run-linux",action="store_true")
    ap.add_argument("--private-display",action="store_true",help="also run GL on the supplied private authorized X11 display")
    args=ap.parse_args(); folder=args.folder.resolve(); print(json.dumps(audit(folder),indent=2))
    if args.run_linux or args.private_display: linux_smoke(folder,args.private_display)
