#include <math.h>
/* tris: n*9 screen xyz (z = depth), cols n*3; zbuffer raster with flat shading done by the caller, smooth shades per vertex in sh n*3 */
void ras(int n,const float*t,const float*sh,const unsigned char*col,int W,int H,float*z,unsigned char*img,const unsigned char*id,unsigned char*ids){
 for(int i=0;i<n;i++){const float*p=t+9*i;float ax=p[0],ay=p[1],bx=p[3],by=p[4],cx=p[6],cy=p[7];float A=(bx-ax)*(cy-ay)-(by-ay)*(cx-ax);if(fabsf(A)<1e-9f)continue;
  int x0=(int)floorf(fminf(ax,fminf(bx,cx))),x1=(int)ceilf(fmaxf(ax,fmaxf(bx,cx))),y0=(int)floorf(fminf(ay,fminf(by,cy))),y1=(int)ceilf(fmaxf(ay,fmaxf(by,cy)));
  if(x0<0)x0=0;if(y0<0)y0=0;if(x1>=W)x1=W-1;if(y1>=H)y1=H-1;
  for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){float X=x+.5f,Y=y+.5f;float u=((bx-X)*(cy-Y)-(by-Y)*(cx-X))/A,v=((cx-X)*(ay-Y)-(cy-Y)*(ax-X))/A,w=1-u-v;if(u<0||v<0||w<0)continue;
   float d=u*p[2]+v*p[5]+w*p[8];int k=y*W+x;if(d>=z[k])continue;z[k]=d;float s=u*sh[3*i]+v*sh[3*i+1]+w*sh[3*i+2];for(int c=0;c<3;c++){float q=col[3*i+c]*s;img[3*k+c]=q>255?255:q<0?0:q;}ids[k]=id[i];}}}
