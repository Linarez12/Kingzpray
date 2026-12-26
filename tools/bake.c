// Horneado de luz por vertice: neones con sombra, luna y oclusion ambiental contra las colisiones reales.
#include <math.h>
#include <stdlib.h>
#include <string.h>
typedef struct{float c[3],h[3],b[9];int ty;float r;}O; static O*Q;static int nq;
#define GN 64
#define GS 2.0f
static int*cel[GN][GN],cn[GN][GN];
static int gi(float x){int i=(int)floorf(x/GS)+GN/2;return i<0?0:i>=GN?GN-1:i;}
static void build(const float*C,int n){ if(Q)free(Q);Q=malloc(sizeof(O)*n);nq=0;
 for(int i=0;i<n;i++){const float*c=C+i*17;O o;memcpy(o.c,c+1,12);memcpy(o.h,c+4,12);memcpy(o.b,c+7,36);o.ty=c[0]>.5;if(o.h[0]>60)continue;if(o.h[0]<.06&&o.h[2]<.06)continue;o.r=sqrtf(o.h[0]*o.h[0]+o.h[1]*o.h[1]+o.h[2]*o.h[2]);Q[nq++]=o;}
 for(int p=0;p<2;p++){ if(p)for(int i=0;i<GN;i++)for(int j=0;j<GN;j++){free(cel[i][j]);cel[i][j]=malloc(4*(cn[i][j]+1));} memset(cn,0,sizeof cn);
  for(int k=0;k<nq;k++){O*o=Q+k;float ex=0,ez=0;for(int a=0;a<3;a++){ex+=fabsf(o->b[a*3])*o->h[a];ez+=fabsf(o->b[a*3+2])*o->h[a];}
   for(int i=gi(o->c[0]-ex);i<=gi(o->c[0]+ex);i++)for(int j=gi(o->c[2]-ez);j<=gi(o->c[2]+ez);j++){if(p)cel[i][j][cn[i][j]]=k;cn[i][j]++;}}}}
static int hit(const O*o,const float*p,const float*d,float L){float t0=.0f,t1=L;float q[3]={p[0]-o->c[0],p[1]-o->c[1],p[2]-o->c[2]};
 for(int a=0;a<3;a++){const float*x=o->b+a*3;float e=x[0]*q[0]+x[1]*q[1]+x[2]*q[2],f=x[0]*d[0]+x[1]*d[1]+x[2]*d[2],h=o->h[a]*(o->ty&&a!=1?.85f:1.f);if(fabsf(f)<1e-6f){if(fabsf(e)>h)return 0;}else{float a0=(-h-e)/f,a1=(h-e)/f;if(a0>a1){float s=a0;a0=a1;a1=s;}if(a0>t0)t0=a0;if(a1<t1)t1=a1;if(t0>t1)return 0;}}
 return 1;}
static int occ(const float*p,const float*d,float L){ // recorre celdas en planta
 float x=p[0]/GS+GN/2,z=p[2]/GS+GN/2,dx=d[0]/GS,dz=d[2]/GS;int i=(int)floorf(x),j=(int)floorf(z);int si=dx>0?1:-1,sj=dz>0?1:-1;float tx=fabsf(dx)<1e-7f?1e9f:((dx>0?i+1-x:x-i)/fabsf(dx)),tz=fabsf(dz)<1e-7f?1e9f:((dz>0?j+1-z:z-j)/fabsf(dz)),ddx=fabsf(dx)<1e-7f?1e9f:1/fabsf(dx),ddz=fabsf(dz)<1e-7f?1e9f:1/fabsf(dz),t=0;
 while(t<L){if(i<0||j<0||i>=GN||j>=GN)return 0;for(int k=0;k<cn[i][j];k++)if(hit(Q+cel[i][j][k],p,d,L))return 1;if(tx<tz){t=tx;tx+=ddx;i+=si;}else{t=tz;tz+=ddz;j+=sj;}}
 return 0;}
void bake(const float*V,const float*N,int n,const float*C,int nc,const float*Li,int nl,const float*key,float*out){build(C,nc);
 #pragma omp parallel for schedule(dynamic,256)
 for(int i=0;i<n;i++){const float*v=V+i*3,*m=N+i*3;float*o=out+i*5;float p[3]={v[0]+m[0]*.06f,v[1]+m[1]*.06f,v[2]+m[2]*.06f};float a[3]={0,0,0};
  if(fabsf(v[0])>64||fabsf(v[2])>64){o[0]=o[1]=o[2]=0;o[3]=1;o[4]=1;continue;}
  for(int l=0;l<nl;l++){const float*L=Li+l*8;float R=L[7]*1.35f;float d[3]={L[0]-p[0],L[1]-p[1],L[2]-p[2]};float D=sqrtf(d[0]*d[0]+d[1]*d[1]+d[2]*d[2]);if(D>R||D<1e-4f)continue;float u[3]={d[0]/D,d[1]/D,d[2]/D};float nd=u[0]*m[0]+u[1]*m[1]+u[2]*m[2];float k=1-D/R;k*=k;
   float dir=nd>0?(.15f+.85f*nd):0;float vis=0;if(nd>-.05f){static const float J[4][3]={{0,0,0},{.35f,.1f,.0f},{-.2f,.15f,.3f},{-.1f,-.2f,-.33f}};for(int s=0;s<4;s++){float e[3]={d[0]+J[s][0],d[1]+J[s][1],d[2]+J[s][2]};float Z=sqrtf(e[0]*e[0]+e[1]*e[1]+e[2]*e[2]);e[0]/=Z;e[1]/=Z;e[2]/=Z;vis+=occ(p,e,Z-.35f)?0:.25f;}}
   float g=L[6]*k*(1.15f*dir*vis+.10f);for(int c=0;c<3;c++)a[c]+=L[3+c]*g;}
  // oclusion: 40 rayos cortos
  float ao=0,wt=0;float h[3]={fabsf(m[1])<.9f?0.f:1.f,fabsf(m[1])<.9f?1.f:0.f,0};float t[3]={h[1]*m[2]-h[2]*m[1],h[2]*m[0]-h[0]*m[2],h[0]*m[1]-h[1]*m[0]};float q=1/sqrtf(t[0]*t[0]+t[1]*t[1]+t[2]*t[2]+1e-9f);t[0]*=q;t[1]*=q;t[2]*=q;float b[3]={m[1]*t[2]-m[2]*t[1],m[2]*t[0]-m[0]*t[2],m[0]*t[1]-m[1]*t[0]};
  for(int s=0;s<40;s++){float r=sqrtf((s+.5f)/40),f=s*2.399963f,x=r*cosf(f),y=r*sinf(f),z=sqrtf(1-r*r);float d[3]={t[0]*x+b[0]*y+m[0]*z,t[1]*x+b[1]*y+m[1]*z,t[2]*x+b[2]*y+m[2]*z};wt+=1;if(!occ(p,d,.55f))ao+=.45f;if(!occ(p,d,3.2f))ao+=.55f;}
  o[0]=a[0];o[1]=a[1];o[2]=a[2];o[3]=ao/wt;o[4]=(m[0]*key[0]+m[1]*key[1]+m[2]*key[2]>.02f&&!occ(p,key,60))?1:0;}}
