"""Figure 6. Plot the negative measure-synchronization and phase-slip boundaries against u."""
from plot_common import np, plt, Line2D, BLACK, RED, run_single

def plot(self):
    fig,ax=plt.subplots(figsize=(3.4,2.65));fig.subplots_adjust(left=.17,right=.98,bottom=.18,top=.98)
    for method,color,mark in [('model',BLACK,'^'),('rc',RED,'v')]:
        d=self.read(self.cfg['figure6'][method],['u','uc_negative','up_negative'])
        ix=np.argsort(d['u']);d={k:v[ix] for k,v in d.items()}
        for key,sty in [('uc_negative','-'),('up_negative','--')]:
            ax.plot(d['u'],d[key],color=color,ls=sty,lw=.85,marker=mark,
                    ms=2.35,mfc='none',mew=.65)
    handles=[
        Line2D([],[],color=BLACK,ls='-',marker='^',mfc='none',mew=.65,ms=3.0,
               label=r'Model $u_c$'),
        Line2D([],[],color=RED,ls='-',marker='v',mfc='none',mew=.65,ms=3.0,
               label=r'RC $u_c$'),
        Line2D([],[],color=BLACK,ls='--',marker='^',mfc='none',mew=.65,ms=3.0,
               label=r'Model $u_p$'),
        Line2D([],[],color=RED,ls='--',marker='v',mfc='none',mew=.65,ms=3.0,
               label=r'RC $u_p$')]
    ax.legend(handles=handles,ncol=2,loc='lower left',handlelength=1.4,columnspacing=.8)
    self.axis(ax,r'$u$',r'$u_{ab}$')
    ax.set_xticks([0,.5,1,1.5], labels=['0.0','0.5','1.0','1.5']);ax.set_yticks([0,-.02,-.04,-.06,-.08,-.10,-.12])
    self.save(fig,'Fig06_boundaries_vs_u')

if __name__=='__main__':run_single(plot)
