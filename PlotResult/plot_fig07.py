"""Figure 7. Compare the negative transition points and draw the fitted RC line."""
from plot_common import np, plt, BLACK, RED, run_single

def plot(self):
    fig,ax=plt.subplots(figsize=(3.4,2.65));fig.subplots_adjust(left=.17,right=.98,bottom=.18,top=.98)
    for method,color,mark in [('model',BLACK,'o'),('rc',RED,'^')]:
        d=self.read(self.cfg['figure6'][method],['u','uc_negative','up_negative'])
        ix=np.argsort(d['u']);d={k:v[ix] for k,v in d.items()}
        x,y=d['uc_negative'],d['up_negative']
        ax.plot(x,y,color=color,marker=mark,ms=3.5,mfc='white' if method=='rc' else color,
                lw=0 if method=='rc' else .85,label='RC' if method=='rc' else 'Model')
        if method=='rc':
            valid=np.isfinite(x)&np.isfinite(y)
            # Read the Step 6 coefficients and verify the number of points before plotting.
            fit = self.read(self.cfg['figure7']['fit'], ['intercept', 'slope', 'n'])
            if len(fit['n']) != 1 or fit['n'][0] != valid.sum():
                raise ValueError('Figure 7 fit count differs from the valid RC boundary count. Run Step 6 again.')
            b, slope = float(fit['intercept'][0]), float(fit['slope'][0])
            if np.unique(x[valid]).size < 2 or not np.isfinite([b, slope]).all():
                print('Figure 7 has too few valid points or no finite fit. Showing the data only.')
                self.report['fits']['figure7_rc']={'status':'not_identifiable','n':int(valid.sum())}
                continue
            xx=np.linspace(x[valid].min(),x[valid].max(),100)
            ax.plot(xx,slope*xx+b,color=RED,ls='--',lw=.85,label='RC linear fit')
            self.report['fits']['figure7_rc']={'slope':float(slope),'intercept':float(b),'n':int(valid.sum())}
    ax.legend(loc='lower right');self.axis(ax,r'$u_c$',r'$u_p$')
    ax.set_xticks([-.12,-.08,-.04,0]);ax.set_xlim(*self.cfg.get('figure7', {}).get('xlim', [-.13,.008]))
    self.save(fig,'Fig07_boundary_relation')

if __name__=='__main__':run_single(plot)
