"""Figure 5. Compare the oscillation frequency and phase drift across couplings."""
from plot_common import np, plt, Line2D, BLACK, RED, run_single

def plot(self):
    cfg=self.cfg['figure5'];cols=['uab','f_1_over_T','eta']
    m,r=[self.read(cfg[k],cols) for k in ('model','rc')]
    for d in (m,r):
        ix=np.argsort(d['uab'])
        for k in d:d[k]=d[k][ix]
        if not np.all(np.diff(d['uab'])>0):raise ValueError('Figure 5 uab must be unique.')
    draw5(self,m,r)


def draw5(self,m,r):
    cfg=self.cfg['figure5']
    def curves(ax):
        for d,color,label,style,eta_mark in [
                (m,BLACK,'Model','-','^'),
                (r,RED,'RC','--','v')]:
            # Use open markers. Model markers are larger, and RC triangles are larger than RC circles.
            marker_size=1.5 if label=='RC' else 3.0
            eta_size=2.5 if label=='RC' else 3.0
            marker_width=.4 if label=='RC' else .65
            line_width=.45 if label=='RC' else .7
            zorder=4 if label=='RC' else 3
            # Plot the saved frequency and leave gaps at NaN values.
            ax.plot(d['uab'],d['f_1_over_T'],color=color,
                    ls=style,lw=line_width,marker='o',ms=marker_size,mfc='none',mew=marker_width,
                    zorder=zorder,label=label+' $f$')
            ax.plot(d['uab'],d['eta'],color=color,ls=style,lw=line_width,
                    marker=eta_mark,ms=eta_size,mfc='none',mew=marker_width,
                    zorder=zorder,
                    label=label+r' $\eta$')
    fig,ax=plt.subplots(figsize=(3.4,2.75));fig.subplots_adjust(left=.145,right=.98,bottom=.18,top=.98)
    curves(ax);self.axis(ax,r'$u_{ab}$',r'$f,\ \eta$')
    # These midpoints of the sampled ODE jumps are visual guides only.
    for boundary in cfg.get('slip_guides', []):
        ax.axvline(boundary,color='0.65',ls='--',lw=.55,zorder=1)
    ax.set_ylim(*cfg.get('ylim', [-.002,.056]))
    ax.set_xticks([-.15,-.10,-.05,0])
    ax.legend(loc='upper left',ncol=2,columnspacing=.7,handlelength=1.2,fontsize=6.5)
    ax.text(.97,.82,r'$u='+str(cfg['u'])+'$',transform=ax.transAxes,ha='right',va='top')
    self.save(fig,'Fig05_order_parameters')


if __name__ == '__main__':
    run_single(plot)
