#!/usr/bin/env python3
"""生成 EpochSeal 的 1024×1024 App 图标（无透明通道）。

深蓝表盘 + 黄铜刻度 + 一枚火漆印，跟 App 内的配色同一套。
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SS = 3          # 超采样倍数
SIZE = 1024
W = SIZE * SS
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                   "Resources", "AppIcon-1024.png")
FONT = "/workspace/downloads/fonts/NotoSerifSC.ttf"


def vertical_gradient(size, top, bottom):
    img = Image.new("RGB", (size, size), top)
    px = img.load()
    for y in range(size):
        t = y / (size - 1)
        row = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(size):
            px[x, y] = row
    return img


def radial_glow(size, color, center, radius, strength):
    layer = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(layer)
    steps = 64
    for i in range(steps, 0, -1):
        r = radius * i / steps
        alpha = int(strength * 255 * (1 - i / steps) ** 1.4)
        draw.ellipse([center[0] - r, center[1] - r, center[0] + r, center[1] + r], fill=alpha)
    layer = layer.filter(ImageFilter.GaussianBlur(size * 0.02))
    glow = Image.new("RGB", (size, size), color)
    return glow, layer


def blob_points(center, radius, seed=0.4, steps=180):
    pts = []
    for i in range(steps):
        a = 2 * math.pi * i / steps
        wob = 1 + 0.030 * math.sin(a * 3 + seed) + 0.018 * math.cos(a * 5 - seed)
        pts.append((center[0] + math.cos(a) * radius * wob,
                    center[1] + math.sin(a) * radius * wob))
    return pts


def main():
    # 底色：深蓝自上而下
    base = vertical_gradient(W, (26, 38, 62), (6, 12, 24))
    glow, mask = radial_glow(W, (217, 169, 93), (int(W * 0.74), int(W * 0.10)), int(W * 0.72), 0.34)
    base.paste(glow, (0, 0), mask)

    draw = ImageDraw.Draw(base, "RGBA")

    cx, cy = W * 0.5, W * 0.5

    # 黄铜外圈 + 12 个刻度
    ring_r = W * 0.405
    draw.ellipse([cx - ring_r, cy - ring_r, cx + ring_r, cy + ring_r],
                 outline=(217, 169, 93, 105), width=int(W * 0.007))
    inner_r = W * 0.372
    draw.ellipse([cx - inner_r, cy - inner_r, cx + inner_r, cy + inner_r],
                 outline=(217, 169, 93, 54), width=int(W * 0.004))
    for i in range(12):
        a = 2 * math.pi * i / 12 - math.pi / 2
        major = i % 3 == 0
        r1 = ring_r - W * (0.030 if major else 0.018)
        r2 = ring_r - W * 0.004
        width = int(W * (0.010 if major else 0.005))
        draw.line([(cx + math.cos(a) * r1, cy + math.sin(a) * r1),
                   (cx + math.cos(a) * r2, cy + math.sin(a) * r2)],
                  fill=(217, 169, 93, 190 if major else 120), width=width)

    # 指针不画了：火漆本身就是主角，刻度已经说清这是钟表

    # 火漆印压在表盘正中
    seal_c = (cx, cy)
    seal_r = W * 0.255
    draw.polygon(blob_points(seal_c, seal_r, 0.7), fill=(112, 25, 21, 255))
    draw.polygon(blob_points((seal_c[0] - W * 0.008, seal_c[1] - W * 0.010), seal_r * 0.97, 0.7),
                 fill=(163, 43, 37, 255))
    draw.polygon(blob_points((seal_c[0] - W * 0.024, seal_c[1] - W * 0.030), seal_r * 0.85, 0.7),
                 fill=(198, 71, 61, 255))
    # 高光
    hi = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hi)
    hd.ellipse([seal_c[0] - seal_r * 0.74, seal_c[1] - seal_r * 0.86,
                seal_c[0] - seal_r * 0.02, seal_c[1] - seal_r * 0.24],
               fill=(255, 238, 228, 58))
    hi = hi.filter(ImageFilter.GaussianBlur(W * 0.012))
    base = Image.alpha_composite(base.convert("RGBA"), hi).convert("RGB")
    draw = ImageDraw.Draw(base, "RGBA")

    # 印章内圈：一圈压印齿 + 一道细线，像真蜡封被章压过
    ir = seal_r * 0.70
    draw.ellipse([seal_c[0] - ir, seal_c[1] - ir, seal_c[0] + ir, seal_c[1] + ir],
                 outline=(255, 240, 230, 58), width=int(W * 0.004))
    teeth = 56
    for i in range(teeth):
        a = 2 * math.pi * i / teeth
        r1 = ir + W * 0.012
        r2 = ir + W * 0.030
        draw.line([(seal_c[0] + math.cos(a) * r1, seal_c[1] + math.sin(a) * r1),
                   (seal_c[0] + math.cos(a) * r2, seal_c[1] + math.sin(a) * r2)],
                  fill=(255, 240, 230, 34), width=int(W * 0.0035))

    # 「封」字
    try:
        font = ImageFont.truetype(FONT, int(seal_r * 0.88))
    except OSError:
        font = ImageFont.load_default()
    text = "封"
    box = draw.textbbox((0, 0), text, font=font)
    tw, th = box[2] - box[0], box[3] - box[1]
    tx = seal_c[0] - tw / 2 - box[0]
    ty = seal_c[1] - th / 2 - box[1]
    # 阴影 + 字
    draw.text((tx + W * 0.002, ty + W * 0.003), text, font=font, fill=(90, 14, 10, 150))
    draw.text((tx, ty), text, font=font, fill=(255, 233, 220, 255))

    # 整体暗角，让边缘沉下去
    vignette = Image.new("L", (W, W), 0)
    vd = ImageDraw.Draw(vignette)
    vd.ellipse([-W * 0.25, -W * 0.25, W * 1.25, W * 1.25], fill=255)
    vignette = vignette.filter(ImageFilter.GaussianBlur(W * 0.10))
    dark = Image.new("RGB", (W, W), (4, 8, 16))
    base = Image.composite(base, dark, vignette)

    icon = base.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")
    icon.save(OUT, "PNG")
    print("wrote", OUT, icon.size, icon.mode)


if __name__ == "__main__":
    main()
