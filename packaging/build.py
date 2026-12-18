#!/usr/bin/env python3
"""Export a reviewed Git revision using only pinned stock Godot release templates."""
import argparse
import hashlib
import os
import pathlib
import shutil
import subprocess
import tempfile
import zipfile
from audit import audit
P = pathlib.Path
ROOT = P(__file__).resolve().parents[1]
EDITOR = "4.8.stable.official.6b1d9928d"
TPZ = "1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"
MODULES = {"artwork","crossing","district","foley","life","landmark","market","neighbors","player","renderlab","shell","story","weather","soundscape","workpier"}
GAME_TYPES = {".gd",".gdshader",".gdshaderinc",".tscn",".tres",".res",".glb",".png",".svg",".webp",".ogg",".wav",".otf",".ttf",".import",".uid"}
EXCLUDE = {"tests","source","snapshots","artifacts","exports","packaging"}
FONT_NOTICES = {"OFL.txt","Noto-CJK-LICENSE.txt","HarborSignsTC-LICENSE.txt"}

def git(*args):
    return subprocess.check_output(["git","-C",ROOT,*args])

def provenance(rel):
    p = P(rel)
    if rel == "project.godot": return "game"
    if rel == "packaging/stabilize_import.gd": return "build_tool"
    if rel == "packaging/export_presets.cfg": return "preset"
    if rel in {"packaging/notices/Godot-LICENSE.txt","packaging/notices/Godot-COPYRIGHT.txt"}: return "notice"
    if p.parts[0] not in MODULES or any(i in EXCLUDE or i.startswith(".") for i in p.parts): return ""
    if p.name in FONT_NOTICES: return "font"
    if p.parts[0] == "renderlab" and p.as_posix() not in {"renderlab/look.gd","renderlab/look.gd.uid"}: return ""
    if rel.startswith("player/motion_smoke.gd"): return ""
    if p.suffix in GAME_TYPES: return "game"
    return ""

def write_zip(path,files):
    # Stable ZIP name order, date, POSIX executable bits; no host path or owner.
    with zipfile.ZipFile(path, "w") as z:
        for name, (data, mode) in sorted(files.items()):
            i = zipfile.ZipInfo(name, (2000,1,1,0,0,0))
            i.create_system = 3
            i.external_attr = (0o100000 | mode) << 16
            z.writestr(i, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)

def file_digest(path):
    with open(path,"rb") as f:
        return hashlib.file_digest(f,"sha512").hexdigest()

def run(cmd, cwd, env, log):
    proc = subprocess.run(cmd, cwd=cwd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=450)
    log.write_bytes(proc.stdout)
    if proc.returncode or any(k in proc.stdout for k in (b"SCRIPT ERROR:",b"ERROR:",b"Export failed")):
        raise RuntimeError("Command failed: "+log.read_text(errors="replace")[-6000:])

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--templates", type=P, required=True, help="official 4.8-stable standard .tpz")
    ap.add_argument("--out", type=P, required=True, help="new directory, created on successful audit")
    ap.add_argument("--revision",default="HEAD")
    ap.add_argument("--editor",default="godot")
    a=ap.parse_args()
    archive=a.templates.resolve()
    if file_digest(archive) != TPZ: raise ValueError("Official Godot 4.8 standard template SHA-512 did not match")
    editor=shutil.which(a.editor)
    if not editor: raise ValueError("Godot editor not found")
    out=a.out.resolve()
    if out.exists(): raise FileExistsError("Use a new output directory")
    rev=git("rev-parse","--verify","--end-of-options",a.revision+"^{commit}").decode().strip()
    with tempfile.TemporaryDirectory(prefix="wugang-package-") as tmp:
        base=P(tmp); stage=base/"project"; stage.mkdir()
        env=dict(os.environ,HOME=str(base/"home"),LANG="C.UTF-8",LC_ALL="C.UTF-8",TZ="UTC")
        for key in ("HOME","TMPDIR","XDG_CACHE_HOME","XDG_DATA_HOME","XDG_CONFIG_HOME","XDG_STATE_HOME","XDG_RUNTIME_DIR"):
            folder=base/key.lower(); folder.mkdir(mode=0o700); env[key]=str(folder)
        version=subprocess.check_output([editor,"--headless","--version"],env=env,text=True).strip()
        if version!=EDITOR: raise ValueError(f"Need {EDITOR}; got {version!r}")
        tpl=P(env["XDG_DATA_HOME"])/"godot/export_templates/4.8.stable"
        tpl.mkdir(parents=True)
        with zipfile.ZipFile(archive) as src:
            for name in ("macos.zip","linux_release.x86_64","linux_debug.x86_64","windows_release_x86_64.exe","windows_debug_x86_64.exe","version.txt"):
                with src.open("templates/"+name) as f, (tpl/name).open("wb") as dest:
                    shutil.copyfileobj(f,dest)
        notices={}; resources=[]
        for line in git("ls-tree","-r","-z",rev).split(b"\0"):
            if not line: continue
            meta,key = line.split(b"\t",1); rel=key.decode(); kind=provenance(rel)
            if not kind: continue
            mode,obj,oid=meta.decode().split()
            if mode not in {"100644","100755"} or obj!="blob": raise ValueError("Not a regular file: "+rel)
            data=git("cat-file","blob",oid)
            if kind=="build_tool":
                (base/"stabilize_import.gd").write_bytes(data); continue
            if kind in {"notice","font"}:
                name=rel.removeprefix("packaging/notices/")
                notices["Notices/"+name]=(data,0o644); continue
            target=stage/("export_presets.cfg" if kind=="preset" else rel)
            target.parent.mkdir(exist_ok=True,parents=True); target.write_bytes(data)
            if kind=="game": resources.append(rel)
        if not (stage/"export_presets.cfg").exists() or "Notices/Godot-COPYRIGHT.txt" not in notices:
            raise ValueError("Chosen revision predates the packaging presets/notices")
        # Retain the authored text scenes, rather than generating fresh editor-only
        # node IDs while converting .tscn to .scn. Imported geometry is handled separately.
        with (stage/"project.godot").open("a") as f:
            f.write("\n[editor]\nexport/convert_text_resources_to_binary=false\n")
        run([editor,"--headless","--import","--path",stage],stage,env,base/"import.log")
        run([editor,"--headless","--path",stage,"--script",base/"stabilize_import.gd"],stage,env,base/"normalize.log")
        linux=base/"linux"; linux.mkdir(); linux_exe=linux/"Wugang.x86_64"
        run([editor,"--headless","--path",stage,"--export-release","Linux x86_64",linux_exe],stage,env,base/"linux.log")
        rawmac=base/"mac.zip"
        run([editor,"--headless","--path",stage,"--export-release","macOS Universal",rawmac],stage,env,base/"mac.log")
        windows=base/"windows"; windows.mkdir(); win_exe=windows/"Wugang.exe"
        run([editor,"--headless","--path",stage,"--export-release","Windows x86_64",win_exe],stage,env,base/"windows.log")
        packages=base/"packages"; packages.mkdir()
        # Bundle content only. Never copy the source tree, logs or template archive.
        files={x.name:(x.read_bytes(),0o755 if x==linux_exe else 0o644) for x in linux.iterdir()}
        write_zip(packages/"Wugang-Linux-x86_64.zip",files | notices)
        win_files={x.name:(x.read_bytes(),0o755 if x==win_exe else 0o644) for x in windows.iterdir()}
        write_zip(packages/"Wugang-Windows-x86_64.zip",win_files | notices)
        with zipfile.ZipFile(rawmac) as z:
            files={i.filename:(z.read(i),0o755 if "/Contents/MacOS/" in i.filename else 0o644) for i in z.infolist() if not i.is_dir()}
        write_zip(packages/"Wugang-macOS-universal.zip",files | notices)
        report=audit(packages)
        report.update({"source_revision":rev,"staged_game_files":sorted(resources),"editor":EDITOR,
                       "template_sha512":TPZ,"macos_execution":"not tested","windows_execution":"not tested","signing":"no signing or notarization requested"})
        import json
        (packages/"audit.json").write_text(json.dumps(report,indent=2,ensure_ascii=False)+"\n")
        out.parent.mkdir(parents=True,exist_ok=True); shutil.copytree(packages,out)
        print(out); print("Packaged commit",rev,"using",EDITOR)
if __name__=="__main__": main()
