// Small CPU orthographic texture rasterizer used to bake user-supplied animation assets.
// In: pixel-space projected vertices (xy), source UVs and triangle index buffer,
// decoded RGBA source texels and source colour. Accumulates emissive RGB (linear additive approximation).
#include <cmath>
#include <algorithm>
#include <cstdint>
static inline float edge(float ax,float ay,float bx,float by,float x,float y){return (x-ax)*(by-ay)-(y-ay)*(bx-ax);}
extern "C" void mesh(float* dest,int W,int H,const float* xy,const float* uv,int nv,const int* tri,int nt,const uint8_t* tex,int tw,int th,const float* col,int nc){
 for(int ti=0;ti<nt;ti++){
 int a=tri[3*ti],b=tri[3*ti+1],c=tri[3*ti+2];if(a<0||b<0||c<0||a>=nv||b>=nv||c>=nv)continue;
 float ax=xy[a*2],ay=xy[a*2+1],bx=xy[b*2],by=xy[b*2+1],cx=xy[c*2],cy=xy[c*2+1],ar=edge(ax,ay,bx,by,cx,cy);
 if(!std::isfinite(ar)||std::abs(ar)<.0001f)continue;
 int x0=std::max((int)std::floor(std::min(ax,std::min(bx,cx))),0), x1=std::min((int)std::ceil(std::max(ax,std::max(bx,cx))),W-1);
 int y0=std::max((int)std::floor(std::min(ay,std::min(by,cy))),0), y1=std::min((int)std::ceil(std::max(ay,std::max(by,cy))),H-1);
 for(int y=y0;y<=y1;y++){for(int x=x0;x<=x1;x++){float px=x+.5f,py=y+.5f,w0=edge(bx,by,cx,cy,px,py)/ar,w1=edge(cx,cy,ax,ay,px,py)/ar,w2=1.f-w0-w1;
 if(w0<0||w1<0||w2<0)continue;
 float u=uv[a*2]*w0+uv[b*2]*w1+uv[c*2]*w2,v=uv[a*2+1]*w0+uv[b*2+1]*w1+uv[c*2+1]*w2;if(!std::isfinite(u)||!std::isfinite(v))continue;
 u-=std::floor(u);v-=std::floor(v);float tx=u*(tw-1),ty=v*(th-1);int ix=int(tx),iy=int(ty),jx=std::min(ix+1,tw-1),jy=std::min(iy+1,th-1);float uw=tx-ix,vw=ty-iy;
 const uint8_t *aa=tex+(iy*tw+ix)*4,*ab=tex+(iy*tw+jx)*4,*ba=tex+(jy*tw+ix)*4,*bb=tex+(jy*tw+jx)*4;
 float sample[4],shade[4];for(int k=0;k<4;k++){sample[k]=((aa[k]*(1-uw)+ab[k]*uw)*(1-vw)+(ba[k]*(1-uw)+bb[k]*uw)*vw)/255.f;shade[k]=nc==1?col[k]:nc==nv?col[4*a+k]*w0+col[4*b+k]*w1+col[4*c+k]*w2:1.f;}
 float alpha=sample[3]*std::min(1.f,std::max(0.f,shade[3]));float *dst=dest+(y*W+x)*3;for(int ch=0;ch<3;ch++)dst[ch]+=std::max(0.f,shade[ch])*sample[ch]*alpha;
 }}
 }
}
