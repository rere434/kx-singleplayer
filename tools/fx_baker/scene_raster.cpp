// Local alpha-over scene rasterizer, same math as scene_prepare.blend.
#include <algorithm>
#include <cmath>
#include <cstdint>
extern "C" void scene_blend(float *dst,int w,int h,const float *xy,const float *uv,
                            const int32_t *tris,int count,const uint8_t *tex,int tw,int th,
                            float alpha,int wrap) {
    for(int t=0;t<count;t++){
        int i=tris[t*3],j=tris[t*3+1],k=tris[t*3+2];
        double ax=xy[2*i],ay=xy[2*i+1],bx=xy[2*j],by=xy[2*j+1],cx=xy[2*k],cy=xy[2*k+1];
        double abx=bx-ax,aby=by-ay,acx=cx-ax,acy=cy-ay,det=abx*acy-acx*aby;
        if(std::abs(det)<1e-5)continue;
        int x0=std::max(0,(int)std::floor(std::min({ax,bx,cx}))), y0=std::max(0,(int)std::floor(std::min({ay,by,cy})));
        int x1=std::min(w-1,(int)std::ceil(std::max({ax,bx,cx}))),y1=std::min(h-1,(int)std::ceil(std::max({ay,by,cy})));
        for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
            double dx=x+.5-ax,dy=y+.5-ay,p=(dx*acy-dy*acx)/det,q=(abx*dy-aby*dx)/det,r=1-p-q;
            if(p<0||q<0||r<0)continue;
            double u=r*uv[2*i]+p*uv[2*j]+q*uv[2*k],v=r*uv[2*i+1]+p*uv[2*j+1]+q*uv[2*k+1];
            if(wrap){u-=std::floor(u);v-=std::floor(v);}else{u=std::clamp(u,0.,1.);v=std::clamp(v,0.,1.);}
            int ix=(int)std::nearbyint(u*(tw-1)),iy=(int)std::nearbyint(v*(th-1));
            const uint8_t *s=tex+4*(iy*tw+ix);float *d=dst+4*(y*w+x);float a=s[3]/255.f*std::clamp(alpha,0.f,1.f);
            for(int z=0;z<3;z++)d[z]=s[z]/255.f*a+d[z]*(1.f-a);d[3]=a+d[3]*(1.f-a);
        }
    }
}
