"""Setzt die Bilder aus tools/Film.tscn zusammen (läuft in Blender, das bringt numpy und den Video-Encoder mit).
  blender --background --factory-startup --python tools/film_schnitt.py -- pano  <präfix> <ziel.jpg> [Breite]
  blender --background --factory-startup --python tools/film_schnitt.py -- video <bilderordner> <altes.ogv für die Musik> <ziel.ogv>
Mapping des Panoramas wie in stitch.py und panorama.gdshader."""
import bpy, sys, os, numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
sc = bpy.context.scene
sc.view_settings.view_transform = "Standard"

def lade(p):
    im = bpy.data.images.load(p); im.colorspace_settings.name = "Non-Color"
    w, h = im.size; px = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(px)
    return px.reshape(h, w, 4)[::-1, :, :3]

if a[0] == "pano":
    W = int(a[3]) if len(a) > 3 else 6144; H = W // 4; lm = np.pi / 4
    seiten = {"front": ((0, 0, -1), (0, 1, 0)), "right": ((1, 0, 0), (0, 1, 0)), "back": ((0, 0, 1), (0, 1, 0)),
              "left": ((-1, 0, 0), (0, 1, 0)), "up": ((0, 1, 0), (0, 0, 1)), "down": ((0, -1, 0), (0, 0, -1))}
    lon, lat = np.meshgrid(((np.arange(W) + .5) / W - .5) * 2 * np.pi, (.5 - (np.arange(H) + .5) / H) * 2 * lm)
    d = np.stack([np.cos(lat) * np.sin(lon), np.sin(lat), -np.cos(lat) * np.cos(lon)], -1).astype(np.float32)
    out = np.zeros((H, W, 3), np.float32); summe = np.zeros((H, W, 1), np.float32); K = np.tan(np.radians(52.0))   # Film.gd: 104 Grad je Seite
    for k, (f, u) in seiten.items():
        img = lade(f"{a[1]}_{k}.png"); S = img.shape[0]
        f = np.array(f, np.float32); u = np.array(u, np.float32); r = np.cross(f, u)
        df = np.maximum(d @ f, 1e-6); px = (d @ r) / df / K; py = -(d @ u) / df / K
        g = np.clip((1 - np.maximum(abs(px), abs(py))) / 0.39, 0, 1); g = g * g * (3 - 2 * g); m = g > 0
        x = np.clip((px[m] + 1) * .5 * S - .5, 0, S - 1.001); y = np.clip((py[m] + 1) * .5 * S - .5, 0, S - 1.001)
        xi = x.astype(int); yi = y.astype(int); fx = (x - xi)[:, None]; fy = (y - yi)[:, None]
        w = g[m][:, None]; summe[m] += w
        out[m] += w * ((img[yi, xi] * (1 - fx) + img[yi, xi + 1] * fx) * (1 - fy) + (img[yi + 1, xi] * (1 - fx) + img[yi + 1, xi + 1] * fx) * fy)
    out /= np.maximum(summe, 1e-6)
    im = bpy.data.images.new("pano", W, H); im.colorspace_settings.name = "sRGB"
    im.pixels.foreach_set(np.concatenate([out, np.ones((H, W, 1), np.float32)], -1)[::-1].ravel())
    im.file_format = "JPEG"; im.filepath_raw = a[2]; im.save(quality=90)
    # Blender bettet ein Farbprofil ein (APP2-Block), damit lädt Godot das Bild nicht -> Block entfernen
    b = open(a[2], "rb").read(); o = b[:2]; i = 2
    while b[i] == 0xFF and b[i + 1] != 0xDA:
        n = 2 + int.from_bytes(b[i + 2:i + 4], "big")
        if b[i + 1] != 0xE2: o += b[i:i + n]
        i += n
    open(a[2], "wb").write(o + b[i:])
    print("[SCHNITT]", a[2], W, H)
else:
    bilder = sorted(f for f in os.listdir(a[1]) if f.endswith(".jpg"))
    se = sc.sequence_editor_create(); st = se.strips
    v = st.new_image("bild", os.path.join(a[1], bilder[0]), 1, 1)
    for f in bilder[1:]: v.elements.append(f)
    v.frame_final_duration = len(bilder)
    st.new_sound("musik", a[2], 2, 1)
    im = bpy.data.images.load(os.path.join(a[1], bilder[0])); r = sc.render
    r.resolution_x, r.resolution_y = im.size; r.resolution_percentage = 100; r.fps = 24
    sc.frame_start = 1; sc.frame_end = len(bilder)
    if hasattr(r.image_settings, "media_type"): r.image_settings.media_type = "VIDEO"
    r.image_settings.file_format = "FFMPEG"; e = r.ffmpeg
    e.format = "OGG"; e.codec = "THEORA"; e.constant_rate_factor = "NONE"; e.gopsize = 24
    e.video_bitrate = int(os.environ.get("KBIT", "6000")); e.maxrate = 12000; e.minrate = 0; e.buffersize = 4000
    e.audio_codec = "VORBIS"; e.audio_bitrate = 160; e.audio_channels = "STEREO"
    r.use_file_extension = False; r.filepath = a[3]
    bpy.ops.render.render(animation=True)
    print("[SCHNITT]", a[3], len(bilder), "Bilder", os.path.getsize(a[3]) // 1024, "KB")
