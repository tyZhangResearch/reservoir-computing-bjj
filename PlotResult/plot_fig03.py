"""Figure 3. Fit the critical exponents from the logarithms of the section gaps and coupling distances."""
from plot_common import np, plt, Line2D, BLACK, RED, run_single

def plot(self):
    keys=['ln_distance_model','ln_deltaS_model','ln_distance_rc','ln_deltaS_rc']
    d=self.read(self.cfg['figure3']['file'],keys)
    fig,ax=plt.subplots(figsize=(3.4,2.8));fig.subplots_adjust(left=.145,right=.98,bottom=.19,top=.97)
    for j,(method,col,mark) in enumerate([('model',BLACK,'o'),('rc',RED,'^')]):
        x,y=d['ln_distance_'+method],d['ln_deltaS_'+method];ok=np.isfinite(x)&np.isfinite(y)
        x,y=x[ok],y[ok]
        if len(x)<3 or np.ptp(x)==0:raise ValueError('Figure 3: insufficient finite fit points.')
        slope,intercept=np.polyfit(x,y,1);xx=np.linspace(x.min(),x.max(),200)
        ax.plot(xx,slope*xx+intercept,color=col,lw=1,ls='-' if j==0 else '--')
        ax.plot(x,y,ls='none',marker=mark,ms=4.1,mfc='white' if j else col,mec=col,label=method.title() if not j else 'RC')
        ax.text(.95,.18 if not j else .08,('Model' if not j else 'RC')+r': $\alpha='+format(slope,'.4f')+'$',
                transform=ax.transAxes,ha='right',fontsize=8,color=col)
        self.report['fits']['figure3_'+method]={'slope':float(slope),'intercept':float(intercept),'n':len(x)}
    self.axis(ax,r'$\ln(u_c-u_{ab})$',r'$\ln(\Delta S)$');ax.legend(loc='upper left')
    self.save(fig,'Fig03_critical_scaling')


if __name__ == '__main__':
    run_single(plot)
