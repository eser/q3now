// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Canvas assets are instance-local. Neither the font nor the sprites enter
// the process-wide font registry or the game's virtual filesystem.
struct CanvasArt {
    struct Image { char name[32]; CGImageRef image; };
    Image images[64]{};
    unsigned count=0;
    CGFontRef font=nullptr;
    ~CanvasArt() {
        for (unsigned i=0;i<count;i++) CGImageRelease(images[i].image);
        if (font) CGFontRelease(font);
    }
    bool load(const unsigned char *p,unsigned length) {
        size_t pixels=0;
        while (length>=36) {
            unsigned size;
            memcpy(&size,p+32,4);
            if (p[31] || !size || size>length-36 || count>=64) return false;
            auto data=CFDataCreate(nullptr,p+36,size);
            if (!data) return false;
            auto provider=CGDataProviderCreateWithCFData(data);
            CFRelease(data);
            if (!provider) return false;
            if (!strcmp((const char *)p,"font") && !font) {
                font=CGFontCreateWithDataProvider(provider);
                CGDataProviderRelease(provider);
                if (!font) return false;
            } else {
                auto image=CGImageCreateWithPNGDataProvider(provider,nullptr,true,kCGRenderingIntentDefault);
                CGDataProviderRelease(provider);
                if (!image) return false;
                memcpy(images[count].name,p,32);
                images[count++].image=image;
                if (CGImageGetWidth(image)>2048 || CGImageGetHeight(image)>2048) return false;
                pixels+=CGImageGetWidth(image)*CGImageGetHeight(image);
                if (pixels>16000000) return false;
            }
            p+=36+size;
            length-=36+size;
        }
        return !length && font && count;
    }
    void paint(wired_picture_t *frame) {
        auto rgb=CGColorSpaceCreateDeviceRGB();
        auto ctx=CGBitmapContextCreate(frame->rgba,1280,720,8,5120,rgb,
            kCGImageAlphaPremultipliedLast|kCGBitmapByteOrder32Big);
        if (!ctx) { CGColorSpaceRelease(rgb); return; }
        CGContextSetLineJoin(ctx,kCGLineJoinRound);
        CGContextSetRGBStrokeColor(ctx,.255,.149,.027,1);
        for (int i=0;i<frame->count;i++) {
            auto &a=frame->items[i];
            const char *s=a.label>=0 ? frame->text+a.label : nullptr;
            CGFloat x=a.x,y=720-a.y,w=a.w;
            CGContextSetRGBFillColor(ctx,((a.rgb>>16)&255)/255.,((a.rgb>>8)&255)/255.,(a.rgb&255)/255.,1);
            if (!s) CGContextFillRect(ctx,CGRectMake(x,y-a.h,w,a.h));
            else if (*s=='@') {
                bool round=s[1]=='*';
                const char *name=s+(round?2:1);
                auto n=strcspn(name,"/");
                for (unsigned j=0;j<count;j++) if (strlen(images[j].name)==n && !strncmp(images[j].name,name,n)) {
                    CGFloat h=a.rgb;
                    CGContextSaveGState(ctx);
                    CGContextTranslateCTM(ctx,x,y);
                    if (name[n]) CGContextRotateCTM(ctx,-atoi(name+n+1)*M_PI/180.);
                    CGRect rect=CGRectMake(-w/2,-h/2,w,h);
                    if (round) {
                        CGContextAddEllipseInRect(ctx,rect);
                        CGContextClip(ctx);
                    }
                    CGContextDrawImage(ctx,rect,images[j].image);
                    CGContextRestoreGState(ctx);
                    break;
                }
            } else if (*s=='~') {
                unsigned v=(unsigned)strtoul(s+1,nullptr,16);
                CGFloat r=(v>>24)/255.,g=((v>>16)&255)/255.,b=((v>>8)&255)/255.;
                CGFloat colors[]={r,g,b,(v&255)/255.,r,g,b,0};
                auto gradient=CGGradientCreateWithColorComponents(rgb,colors,nullptr,2);
                CGPoint center=CGPointMake(x,y);
                CGContextDrawRadialGradient(ctx,gradient,center,.68*w,center,w,kCGGradientDrawsBeforeStartLocation);
                CGGradientRelease(gradient);
            } else {
                id face=[(id)CTFontCreateWithGraphicsFont(font,w,nullptr,nullptr) autorelease];
                NSString *text=[NSString stringWithUTF8String:s];
                if (!text || !face) continue;
                auto str=[[[NSAttributedString alloc] initWithString:text attributes:@{
                    (id)kCTFontAttributeName:face,(id)kCTForegroundColorFromContextAttributeName:@YES}] autorelease];
                auto line=CTLineCreateWithAttributedString((CFAttributedStringRef)str);
                CGFloat width=CTLineGetTypographicBounds(line,nullptr,nullptr,nullptr);
                CGContextSetLineWidth(ctx,fmax(1.4,w*.125));
                for (auto mode : {kCGTextStroke,kCGTextFill}) {
                    CGContextSetTextDrawingMode(ctx,mode);
                    CGContextSetTextPosition(ctx,x-width*.5,y-w*.34);
                    CTLineDraw(line,ctx);
                }
                CFRelease(line);
            }
        }
        CGContextRelease(ctx);
        CGColorSpaceRelease(rgb);
        frame->count=0;
    }
};
