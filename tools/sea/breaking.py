# python tools/sea/breaking.py OUT.npz [height depth]
# A breaking wave worked out from the equations of water, not drawn: two-dimensional, inviscid, irrotational flow with a
# free surface over a flat bottom (fully nonlinear; Longuet-Higgins & Cokelet 1976, Dold & Peregrine 1986). The surface is
# a row of water particles. Each step solves Laplace's equation for the flow under it (Cauchy's integral, periodic in x,
# bottom by reflection), then gravity moves the particles. Units: wave length 2 pi, g 1. Runs until the lip lands.
import sys,numpy as np
N=int(sys.argv[4]) if len(sys.argv)>4 else 256;DT=float(sys.argv[5]) if len(sys.argv)>5 else .005;TAU=2*np.pi
def run(height=.13,depth=.13,every=.025,tmax=12):
    H=height*TAU;h=depth*TAU;e=np.arange(N)*TAU/N;k=np.fft.fftfreq(N,1/N)
    keep=np.exp(-36*(np.abs(k)/(N/2)*1.15)**18)  # takes out the saw-tooth only
    d=lambda f:np.fft.ifft(1j*k*np.fft.fft(f))
    smooth=lambda f:np.fft.ifft(keep*np.fft.fft(f))
    w=np.sqrt(np.tanh(h));A=H/2
    z=e+1j*(h+A*np.cos(e));phi=A/w*np.cosh(h+A*np.cos(e))/np.cosh(h)*np.sin(e)
    odd=(np.subtract.outer(np.arange(N),np.arange(N))%2)==1
    def vel(z,phi):
        ze=1+d(z-e);pe=d(phi).real;dz=z[None,:]-z[:,None]
        K=np.zeros((N,N),complex);K[odd]=.5/np.tan(dz[odd]/2)*2       # every other point: no singular term
        J=.5/np.tan((np.conj(z)[None,:]-z[:,None])/2)
        a=-ze[:,None]*K*(TAU/N);b=ze[:,None]*J*(TAU/N)
        # pi i (p + i s) = a (p + i s) + b (p - i s); the real part gives s
        M=np.pi*np.eye(N)+(-a.imag+b.imag)
        s=np.linalg.solve(M,-(a.real+b.real)@pe)
        return np.conj((pe+1j*s)/ze)
    def f(z,phi):
        u=vel(z,phi);return u,.5*np.abs(u)**2-(z.imag-h)
    t=0;nxt=0;T=[];Z=[];U=[];E=[]
    while t<tmax:
        u,p=f(z,phi)
        if t>=nxt-1e-9:
            T.append(t);Z.append(z-1j*h);U.append(u);nxt+=every
            ze=1+d(z-e);E.append((.5*phi*(u.conjugate()*ze).imag*-1+.5*(z.imag-h)**2*ze.real).mean())
            if lands(z) or np.abs(z.imag-h).max()>3*H:break
        dt=max(min(DT,nxt-t),1e-4)  # the points ride with the water, so steps can be long
        try:u2,p2=f(z+dt/2*u,phi+dt/2*p);u3,p3=f(z+dt/2*u2,phi+dt/2*p2);u4,p4=f(z+dt*u3,phi+dt*p3)
        except np.linalg.LinAlgError:print('blew up',t);break
        z=z+dt/6*(u+2*u2+2*u3+u4);phi=phi+dt/6*(p+2*p2+2*p3+p4);t+=dt
        z=e+smooth(z-e);phi=smooth(phi).real
        if not np.isfinite(z).all():print('blew up',t);break
    return dict(t=np.array(T),z=np.array(Z),u=np.array(U),energy=np.array(E),H=H,h=h)
def lands(z):
    # the lip's tip is where x turns back; it has landed when the water right below it is that high
    x,y=z.real,z.imag
    for j in range(1,N-1):
        if x[j]>x[j-1] and x[j]>=x[j+1]:
            r=np.nonzero(x[j+1:]>x[j])[0]
            if len(r) and len(r)<N and r[0]>12 and y[j:j+r[0]//2+1].min()-y[j+1+r[0]]<.012:return True
    return False
if __name__=='__main__':
    a=[float(x) for x in sys.argv[2:4]] or [.13,.1]
    r=run(*a);np.savez(sys.argv[1],**r);o=r['z'][-1]
    print(a,'t',r['t'][-1],'frames',len(r['t']),'energy drift',np.ptp(r['energy'])/r['energy'][0],'top',r['z'].imag.max(),'overhang',np.diff(o.real).min()<0)
