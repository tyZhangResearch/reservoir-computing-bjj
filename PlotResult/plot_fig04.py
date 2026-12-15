"""Figure 4. Show both phase-difference time series with a detail inset for each case."""
from plot_common import np, plt, BLACK, RED, run_single

def plot(self):
    cases=self.cfg['figure4']['cases']
    fig,axs=plt.subplots(len(cases),1,figsize=(3.4,5.1),squeeze=False)
    fig.subplots_adjust(left=.135,right=.98,bottom=.09,top=.98,hspace=0)
    for row,case in enumerate(cases):
        d=self.read(case['file'],['time_relative','phase_diff_model','phase_diff_rc'])
        t,m,r=d['time_relative'],d['phase_diff_model'],d['phase_diff_rc']
        if not np.all(np.diff(t)>0) or not np.isfinite(np.c_[t,m,r]).all():
            raise ValueError('Finite phase values and increasing time required.')
        lo,hi=case['zoom'];mask=(t>=lo)&(t<=hi)
        if mask.sum()<10:raise ValueError('Detail window has too few samples.')
        ax=axs[row,0]
        self.pair(ax,t/1000,m,r,False)
        ax.set_xlim(t[0]/1000,t[-1]/1000)
        ax.set_xticks([0,.5,1,1.5,2])
        if row==0:
            low=min(m.min(),r.min());high=max(m.max(),r.max());span=high-low
            ax.set_ylim(low-1.15*span,high+.38*span)
            ax.set_yticks([-1,0,1])
            bounds=[.22,.10,.44,.28]
        else:
            ax.set_ylim(min(m.min(),r.min())-28,15)
            ax.set_yticks([-80,-60,-40,-20,0])
            bounds=[.22,.10,.44,.28]
        ax.axvspan(lo/1000,hi/1000,ymin=0,ymax=1,
                   color=self.cfg['figure4']['highlight_color'],
                   alpha=self.cfg['figure4']['highlight_alpha'],lw=0,zorder=0)
        self.axis(ax,r'$t/10^3$',r'$\Delta\phi$',chr(97+row))
        if row < len(cases)-1:
            ax.set_xlabel('')
            ax.tick_params(axis='x',labelbottom=False)
        ax.yaxis.labelpad=1
        ax.tick_params(axis='y',pad=2)
        ax.legend(loc='upper right',
                  ncol=2,fontsize=7,handlelength=1.5,columnspacing=.9)
        az=ax.inset_axes(bounds)
        self.pair(az,t[mask],m[mask],r[mask],False)
        az.set_xlim(lo,hi);az.set_xticks([lo,(lo+hi)/2,hi])
        az.tick_params(labelsize=6,length=2,top=True,right=True)
        az.text(.98,.95,r'$t$',transform=az.transAxes,ha='right',va='top',fontsize=6)
        self.report['phase_windows'].append({'file':case['file'],'start':lo,'end':hi,
            'raw_values_unchanged':True,'rmse':float(np.sqrt(np.mean((m[mask]-r[mask])**2)))})
    self.save(fig,'Fig04_phase_dynamics')

if __name__=='__main__':run_single(plot)
