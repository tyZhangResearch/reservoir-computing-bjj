"""Figure 1. Compare phase-space overlap and mean energies across couplings."""
from plot_common import np, plt, Line2D, BLACK, RED, run_single

def plot(self):
    d=self.read(self.cfg['figure1']['file'],['uab','M_model','M_rc','h_a_model','h_b_model','h_a_rc','h_b_rc'])
    ix=np.argsort(d['uab']);d={k:v[ix] for k,v in d.items()};x=d['uab']
    fig,axs=plt.subplots(2,1,figsize=(3.4,4.1),sharex=True)
    fig.subplots_adjust(left=.20,right=.97,bottom=.11,top=.98,hspace=0)
    self.pair(axs[0],x,d['M_model'],d['M_rc'])
    for ax in axs:
        for val in self.cfg['training_uab']: ax.axvline(val,color='.45',lw=.8,ls=(0,(5,3)),zorder=0)
    train=Line2D([],[],color='.45',lw=.8,ls=(0,(5,3)),label='Training')
    axs[0].set_ylim(-.10,1.16)
    self.axis(axs[0],None,r'$M$','a')
    axs[0].legend(handles=axs[0].get_legend_handles_labels()[0]+[train],loc='center')
    for species,sty in [('a','-'),('b',':')]:
        axs[1].plot(x,d['h_'+species+'_model'],color=BLACK,lw=1,ls=sty)
        axs[1].plot(x,d['h_'+species+'_rc'],color=RED,lw=.9,ls='--',marker='v',
                    ms=2.7,mfc='none',mew=.7,markevery=max(1,len(x)//30))
    handles=[Line2D([],[],color=BLACK,label='Model'),
             Line2D([],[],color=RED,ls='--',marker='v',ms=2.7,
                    mfc='none',mew=.7,label='RC'),train]
    axs[1].legend(handles=handles,loc='center')
    self.axis(axs[1],r'$u_{ab}$',r'$\langle E_{a,b}\rangle$','b')
    # Both panels show Uab >= -0.10. The saved scan retains the full interval.
    axs[1].set_xlim(left=-0.10)
    self.save(fig,'Fig01_MS_transition')


if __name__ == '__main__':
    run_single(plot)
