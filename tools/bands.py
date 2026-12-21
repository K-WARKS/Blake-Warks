"""What a screenshot shows of an effect, by brightness: bands.py <image> <x0,y0,x1,y1> [<image> <box> ...]
Coloured pixels only (saturation over 0.25, value over 0.25), grouped by value; the mean colour and hue of each band.
For comparing an effect of ours with one of V's on screen: his lit cane goes 2d285b, 614c9e, 9e79d6, c9a0f5 (paler as it brightens)."""
import sys, colorsys
import numpy as np
from PIL import Image
for path, box in zip(sys.argv[1::2], sys.argv[2::2]):
    x0, y0, x1, y1 = map(int, box.split(','))
    p = (np.asarray(Image.open(path).convert('RGB')).astype(float) / 255)[y0:y1, x0:x1].reshape(-1, 3)
    v = p.max(1); s = (v - p.min(1)) / np.maximum(v, 1e-6); p, v = p[(s > 0.25) & (v > 0.25)], v[(s > 0.25) & (v > 0.25)]
    print(path)
    for lo, hi in ((0.25, 0.5), (0.5, 0.75), (0.75, 0.95), (0.95, 1.01)):
        m = (v >= lo) & (v < hi)
        if m.sum(): c = p[m].mean(0); print('  value %.2f-%.2f  %6d px  %s  hue %3d  saturation %.2f' % (lo, hi, m.sum(), bytes((c * 255).astype(int).tolist()).hex(), colorsys.rgb_to_hsv(*c)[0] * 360, colorsys.rgb_to_hsv(*c)[1]))
