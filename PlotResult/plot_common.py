"""Shared plotting style, CSV readers and figure export for Figures 1–7."""
from pathlib import Path
import argparse, json

HERE = Path(__file__).resolve().parent
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.lines import Line2D
from matplotlib.ticker import AutoMinorLocator

BLACK, RED = '#202020', '#d43f32'

class PlotContext:
    def __init__(self, config_path):
        self.config_dir = config_path.parent
        self.cfg = json.loads(config_path.read_text(encoding='utf-8-sig'))
        self.data = (config_path.parent / self.cfg['data_dir']).resolve()
        self.out = (config_path.parent / self.cfg['output_dir']).resolve()
        if self.out == self.data or self.out in self.data.parents:
            raise ValueError('Output directory must not contain or equal input directory.')
        self.out.mkdir(parents=True, exist_ok=True)
        self.report = {'sources': [], 'figures': [], 'fits': {}, 'phase_windows': []}
        plt.rcParams.update({
            'font.family':'serif', 'font.serif':['Times New Roman','DejaVu Serif'],
            'mathtext.fontset':'stix', 'font.size':8, 'axes.labelsize':9,
            'axes.linewidth':.85, 'xtick.direction':'in', 'ytick.direction':'in',
            'xtick.top':True, 'ytick.right':True, 'legend.fontsize':7,
            'legend.framealpha':1, 'legend.fancybox':False, 'legend.edgecolor':'.6',
            'pdf.fonttype':42, 'svg.fonttype':'none',
        })


    def read(self, name, columns):
        path = (self.data / name).resolve()
        if not path.is_file():
            raise FileNotFoundError(f'Missing plot data at {path}. Run run_all.py to prepare the tables.')
        a = np.genfromtxt(path, delimiter=',', names=True, encoding='utf-8-sig', ndmin=1)
        missing = set(columns) - set(a.dtype.names or ())
        if missing: raise ValueError(f'{name}: missing columns {sorted(missing)}')
        if len(a) == 0: raise ValueError(f'{name}: no data rows')
        if str(path) not in self.report['sources']:
            self.report['sources'].append(str(path))
        return {key:np.asarray(a[key], dtype=float) for key in a.dtype.names}


    @staticmethod
    def axis(ax, x=None, y=None, panel=None):
        if x: ax.set_xlabel(x)
        if y: ax.set_ylabel(y)
        ax.xaxis.set_minor_locator(AutoMinorLocator(2))
        ax.yaxis.set_minor_locator(AutoMinorLocator(2))
        ax.tick_params(which='both',top=True,right=True)
        if panel: ax.text(.025,.96,f'({panel})',transform=ax.transAxes,fontsize=9,va='top')


    @staticmethod
    def pair(ax, x, m, r, markers=True):
        ax.plot(x,m,color=BLACK,lw=.9,marker='o' if markers else None,ms=2.7,label='Model')
        ax.plot(x,r,color=RED,lw=.9,ls='--',marker='^' if markers else None,
                ms=3,mfc='white',mew=.7,label='RC')


    def save(self, fig, name):
        for ext in self.cfg['formats']:
            if ext not in ('png','svg','pdf'): raise ValueError('Unsupported format: '+ext)
            target=self.out/(name+'.'+ext)
            temp=self.out/(name+'.writing.'+ext)
            fig.savefig(temp,dpi=self.cfg['dpi'],bbox_inches=None,pad_inches=0)
            temp.replace(target)
        self.report['figures'].append(name)
        plt.close(fig)


    def finish(self):
        (self.out/'run_report.json').write_text(json.dumps(self.report,ensure_ascii=False,indent=2),encoding='utf-8')
        print('Figures saved: ', ', '.join(self.report['figures']))
        print('Output directory: ',self.out)


def run_single(plot):
    parser=argparse.ArgumentParser(description=plot.__doc__)
    parser.add_argument('--config',type=Path,default=HERE/'config.json')
    args=parser.parse_args()
    job=PlotContext(args.config.resolve())
    plot(job)
    job.finish()
