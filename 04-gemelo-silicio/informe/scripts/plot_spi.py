"""Plot one flash SPI frame from a sigrok .sr capture (D0 CS#, D1 CLK, D2 MOSI, D3 MISO).

Usage: python plot_spi.py capture.sr out.png "06 14 20 00" "title" [zoom_bits]
Finds the first complete frame whose MOSI bytes start with the given prefix and draws it in black.
"""

import sys
import zipfile

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib import font_manager

for _f in ("/mnt/c/Windows/Fonts/arial.ttf", "/mnt/c/Windows/Fonts/arialbd.ttf",
           "/usr/share/fonts/truetype/msttcorefonts/Arial.ttf", "/usr/share/fonts/truetype/msttcorefonts/arialbd.ttf"):
    try:
        font_manager.fontManager.addfont(_f)
    except (FileNotFoundError, RuntimeError):
        pass

plt.rcParams.update({"font.family": "Arial", "font.size": 9, "text.color": "black",
                     "axes.labelcolor": "black", "xtick.color": "black", "ytick.color": "black"})

CS, CLK, MOSI, MISO = 0, 1, 2, 3
RATE = 24e6


def load(path):
    z = zipfile.ZipFile(path)
    data = b"".join(z.read(n) for n in sorted(z.namelist()) if n.startswith("logic-1"))
    return data


def frames(data):
    """Yield (start, end, rising_edge_indices) for each CS-low interval."""
    n = len(data)
    i = 1
    while i < n:
        if (data[i - 1] >> CS) & 1 and not (data[i] >> CS) & 1:
            start = i
            j = i
            edges = []
            while j < n and not (data[j] >> CS) & 1:
                if j > start and not (data[j - 1] >> CLK) & 1 and (data[j] >> CLK) & 1:
                    edges.append(j)
                j += 1
            if j < n:
                yield start, j, edges
            i = j
        i += 1


def bytes_at(data, edges, bit):
    bits = [(data[e] >> bit) & 1 for e in edges]
    out = []
    for k in range(0, len(bits) - len(bits) % 8, 8):
        v = 0
        for b in bits[k:k + 8]:
            v = (v << 1) | b
        out.append(v)
    return out


def main():
    path, out, prefix, title = sys.argv[1:5]
    zoom = int(sys.argv[5]) if len(sys.argv) > 5 else 0
    want = [int(x, 16) for x in prefix.split()]
    data = load(path)
    for start, end, edges in frames(data):
        mosi = bytes_at(data, edges, MOSI)
        if mosi[:len(want)] == want:
            break
    else:
        sys.exit(f"no frame starting with {prefix}")
    miso = bytes_at(data, edges, MISO)
    a = max(0, start - 40)
    b = end + 40
    if zoom:
        b = edges[zoom - 1] + (edges[1] - edges[0]) if zoom < len(edges) else b
    t0 = start
    xs = [(k - t0) / RATE * 1e6 for k in range(a, b)]
    fig, ax = plt.subplots(figsize=(7.2, 3.2), dpi=200)
    names = ["CS#", "CLK", "MOSI", "MISO"]
    for row, bit in enumerate([CS, CLK, MOSI, MISO]):
        y0 = (3 - row) * 2.2
        ys = [y0 + ((data[k] >> bit) & 1) for k in range(a, b)]
        ax.step(xs, ys, where="post", color="black", linewidth=0.8)
        ax.text(xs[0] - (xs[-1] - xs[0]) * 0.01, y0 + 0.4, names[row], ha="right", va="center")
    # byte labels under MOSI and MISO
    nbytes = len(edges) // 8 if not zoom else max(1, zoom // 8)
    for k in range(nbytes):
        e0, e1 = edges[8 * k], edges[min(8 * k + 7, len(edges) - 1)]
        xm = ((e0 + e1) / 2 - t0) / RATE * 1e6
        ax.text(xm, 2.2 - 0.45, f"{mosi[k]:02X}", ha="center", va="top", fontsize=8)
        ax.text(xm, -0.45, f"{miso[k]:02X}", ha="center", va="top", fontsize=8)
        ax.axvline((e0 - t0) / RATE * 1e6, color="0.75", linewidth=0.5, zorder=0)
    if zoom:
        for k, e in enumerate(edges[:zoom]):
            x = (e - t0) / RATE * 1e6
            ax.text(x, 2.2 + 1.35, str((data[e] >> MOSI) & 1), ha="center", fontsize=8)
    ax.set_yticks([])
    for s in ("left", "right", "top"):
        ax.spines[s].set_visible(False)
    ax.set_xlabel("tiempo desde que baja CS# (µs)")
    ax.set_title(title, fontsize=9)
    ax.set_ylim(-1.3, 7.9)
    fig.tight_layout()
    fig.savefig(out)
    print(out, "MOSI", " ".join(f"{v:02X}" for v in mosi), "| MISO", " ".join(f"{v:02X}" for v in miso),
          f"| {len(edges)} flancos de subida, SCK ≈ {RATE / (edges[1] - edges[0]) / 1e6:.3f} MHz")


if __name__ == "__main__":
    main()
