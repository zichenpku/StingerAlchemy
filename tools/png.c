// Pass-through decoder for the source PNGs. Rows are premultiplied RGBA.
#include <CoreGraphics/CoreGraphics.h>
#include <stdio.h>
#include <stdlib.h>
int main(int argc,char **argv){
 if(argc!=2)return 1;
 CGDataProviderRef in=CGDataProviderCreateWithFilename(argv[1]);
 if(!in)return 2;
 CGImageRef im=CGImageCreateWithPNGDataProvider(in,NULL,false,kCGRenderingIntentDefault);
 if(!im)return 3;
 unsigned w=CGImageGetWidth(im),h=CGImageGetHeight(im);
 unsigned char *data=calloc(w*h,4);
 CGColorSpaceRef cs=CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
 CGContextRef g=CGBitmapContextCreate(data,w,h,8,w*4,cs,kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
 if(!g)return 4;
 CGContextDrawImage(g,CGRectMake(0,0,w,h),im);
 fwrite(&w,4,1,stdout);fwrite(&h,4,1,stdout);fwrite(data,4,w*h,stdout);
 CGContextRelease(g);CGColorSpaceRelease(cs);CGImageRelease(im);CGDataProviderRelease(in);free(data);
 return 0;
}
