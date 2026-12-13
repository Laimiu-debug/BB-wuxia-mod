"""Write only the BB brush records for the prepacked 1024 x 512 texture."""
from pathlib import Path
from compile_wuxia_brushes import write_brush_binary

ROOT = Path(__file__).resolve().parents[1]
NAMES = ('pair', 'lone', 'turn', 'guard', 'rush', 'tide', 'heart', 'cloth', 'thread')


def write():
    # Two 504 x 504 plates with opposite facing. The terrain renderer reads
    # bottom-up. The optical centre of each ink stroke is slightly off grid.
    entries = []
    for i, name in enumerate(NAMES):
        row, col = divmod(i, 3)
        cy = (411, 256, 92)[row]
        for left in (False, True):
            x0 = 8 + (5-col if left else col) * 168 + 1
            u, v = x0 / 1024, (cy - 42) / 512
            label = 'wx_breath_fx_' + name + ('_L' if left else '')
            entries.append(dict(id=label, w=166, h=84, ox=0, oy=18,
                                src_rel='effects\\' + label + '.png', avg_rgba=(0,0,0,0),
                                uv_quad=(u,u+166/1024,v,v+84/512,-83.,83.,-42.,42.)))
    write_brush_binary(str(ROOT / 'mod_wuxia/brushes/wx_breath_trails_0.brush'),
                       'gfx/wx_breath_trails_0.png', (1024,512), entries, is_effect_sheet=True)


if __name__ == '__main__':
    write()
