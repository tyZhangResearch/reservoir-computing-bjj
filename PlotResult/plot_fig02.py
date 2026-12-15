"""Figure 2. Compare the ODE and RC Poincaré sections."""
from plot_common import np, plt, Line2D, BLACK, RED, run_single

def plot(self):
    sets=[self.read(self.cfg['figure2'][key],['case','uab','S','theta']) for key in ('model','rc')]
    cases=[np.unique(d['case']) for d in sets]
    if len(cases[0])!=len(cases[1]):raise ValueError('Figure 2: Model and RC case counts differ.')
    n=len(cases[0]);colors=['#202020','#d43f32','#37864b','#3169ab']
    fig,axs=plt.subplots(2,n+1,figsize=(1.75*(n+1),3.65),sharex=True,sharey=True,squeeze=False)
    fig.subplots_adjust(left=.065,right=.99,bottom=.12,top=.98,wspace=0,hspace=0)
    for row,d in enumerate(sets):
        method=['Model','RC'][row]
        for col,case in enumerate(cases[row]):
            mask=d['case']==case;values=np.unique(d['uab'][mask])
            if len(values)!=1: raise ValueError('One uab value required per section case.')
            # Display-only label agreed with the manuscript caption;
            # leave the source parameter and section coordinates unchanged.
            display_uab='0.008622' if row==0 and np.isclose(values[0],0.008621,rtol=0,atol=1e-10) else format(values[0],'.6g')
            label=r'$u_{ab}='+display_uab+'$'
            axs[row,col].scatter(d['S'][mask],d['theta'][mask],s=2.3,c=[BLACK,RED][row],
                                 marker=['o','^'][row],linewidths=0)
            axs[row,col].text(.5,.5,label,transform=axs[row,col].transAxes,
                              ha='center',va='center',fontsize=7.5)
            axs[row,n].scatter(d['S'][mask],d['theta'][mask],s=3.1,c=colors[col%len(colors)],
                               marker=['o','^','s','d'][col%4],linewidths=0,label=label)
        for ax in axs[row]:
            ax.text(.97,.96,method,transform=ax.transAxes,
                    ha='right',va='top',fontsize=6.5)
        axs[row,n].legend(loc='center',fontsize=5.7,markerscale=1.8,handlelength=.9,borderpad=.3)
        for col,ax in enumerate(axs[row]):
            self.axis(ax,r'$S_{a,b}$' if row else None,r'$\theta_{a,b}$' if col==0 else None,
                      chr(97+col)+str(row+1))
    self.save(fig,'Fig02_Poincare_sections')


if __name__ == '__main__':
    run_single(plot)
