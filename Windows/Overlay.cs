using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
using System.Windows.Forms;

namespace Snowlit {
    // A top-down, premultiplied DIB is reused between frames. Only the control panel receives clicks.
    sealed class Overlay : Form {
        [StructLayout(LayoutKind.Sequential)]
        struct Header {
            public int size, width, height;
            public ushort planes, bits;
            public int compression, bytes, xppm, yppm, used, important;
        }
        [StructLayout(LayoutKind.Sequential, Pack=1)]
        struct Blend { public byte op, flags, opacity, alpha; }
        [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr source);
        [DllImport("gdi32.dll")] static extern IntPtr CreateDIBSection(IntPtr h, ref Header info, uint usage, out IntPtr pixels, IntPtr file, uint offset);
        [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr h, IntPtr o);
        [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
        [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr h);
        [DllImport("user32.dll", SetLastError=true)]
        static extern bool UpdateLayeredWindow(IntPtr window, IntPtr dest, ref Point pos, ref Size size,
            IntPtr src, ref Point origin, uint key, ref Blend blend, uint flags);

        protected override bool ShowWithoutActivation { get { return true; } }
        protected override CreateParams CreateParams {
            get {
                var p = base.CreateParams;
                p.ExStyle |= 0x80000 | 0x20 | 0x80 | 0x08000000; // layered, transparent, tool window, no activate
                return p;
            }
        }
        IntPtr dc, dib, old;
        Bitmap surface;
        Graphics canvas;
        readonly Scene scene;
        public Overlay(Scene scene) {
            this.scene=scene;
            FormBorderStyle=FormBorderStyle.None;
            ShowInTaskbar=false;
            StartPosition=FormStartPosition.Manual;
            TopMost=true;
        }
        public void SetScreen(Screen screen) {
            Rectangle r=screen.Bounds;
            Bounds=r;
            ReleaseSurface();
            dc=CreateCompatibleDC(IntPtr.Zero);
            Header h=new Header { size=40, width=r.Width, height=-r.Height, planes=1, bits=32 };
            IntPtr bits;
            dib=CreateDIBSection(dc,ref h,0,out bits,IntPtr.Zero,0);
            if (dib==IntPtr.Zero) throw new InvalidOperationException("无法创建透明画布");
            old=SelectObject(dc,dib);
            surface=new Bitmap(r.Width,r.Height,r.Width*4,PixelFormat.Format32bppPArgb,bits);
            canvas=Graphics.FromImage(surface);
            scene.Resize(r.Width,screen.WorkingArea.Bottom-r.Top);
        }
        public void PaintFrame() {
            canvas.Clear(Color.Transparent);
            scene.Draw(canvas);
            canvas.Flush();
            Point a=Location,b=Point.Empty;
            Size s=surface.Size;
            var blend=new Blend { opacity=255, alpha=1 };
            if (!UpdateLayeredWindow(Handle,IntPtr.Zero,ref a,ref s,dc,ref b,0,ref blend,2))
                throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
        }
        void ReleaseSurface() {
            if(canvas!=null) canvas.Dispose();
            if(surface!=null) surface.Dispose();
            if(dc!=IntPtr.Zero) {
                SelectObject(dc,old); DeleteObject(dib); DeleteDC(dc);
                dc=IntPtr.Zero;
            }
        }
        protected override void Dispose(bool disposing) {
            if(disposing) ReleaseSurface();
            base.Dispose(disposing);
        }
    }

    sealed class Scene : IDisposable {
        readonly Random rng=new Random(2512);
        readonly Bitmap objects=new Bitmap("Art/objects.png"), santa=new Bitmap("Art/santa.png");
        sealed class Body { public float x,y,vx,vy,age; public int kind; }
        readonly List<Body> boxes=new List<Body>(), pets=new List<Body>();
        // Inspired by Shi Yike's WINTER_IS_COMING windows-v0.1 (MIT).
        sealed class Snow {
            public float x,y,speed,wind,phase,freq,sway;
            public int texture;
        }
        readonly List<Snow> flakes=new List<Snow>();
        readonly Bitmap[] sprites=new Bitmap[24*16];
        PointF[] bank;
        // Cache quarter-pixel positions to keep slow flakes moving smoothly.
        internal Bitmap SoftDot(int variant,int dx,int dy) {
            int key=variant*16+dy*4+dx;
            if(sprites[key]!=null) return sprites[key];
            float q=(variant%8)/7f;
            int layer=variant/8;
            float radius=layer==0?2+1.3f*q:layer==1?3.3f+2*q:5.3f+2.9f*q;
            float opacity=layer==0?.31f+.18f*q:layer==1?.56f+.20f*q:.79f+.19f*q;
            var b=new Bitmap(20,20,PixelFormat.Format32bppPArgb);
            for(int y=0;y<20;y++) for(int x=0;x<20;x++) {
                double u=(x-9.5-dx*.25)/radius,v=(y-9.5-dy*.25)/radius;
                double r=Math.Sqrt(u*u+v*v);
                if(r>=1) continue;
                double falloff=(1-r*r)*(1-r*r)/(1+2.4*r*r);
                b.SetPixel(x,y,Color.FromArgb((int)Math.Round(255*opacity*falloff),248,252,255));
            }
            return sprites[key]=b;
        }
        void DrawSnow(Graphics g,bool near) {
            foreach(var f in flakes) {
                if((f.texture>=16)!=near) continue;
                int x=(int)Math.Round(f.x*4),y=(int)Math.Round(f.y*4);
                g.DrawImageUnscaled(SoftDot(f.texture,x&3,y&3),(x>>2)-10,(y>>2)-10);
            }
        }
        readonly SolidBrush ice=new SolidBrush(Color.FromArgb(225,240,248,255));
        readonly Brush[] bulbs={Brushes.Gold,Brushes.Tomato,Brushes.Aquamarine,Brushes.SkyBlue};
        int w,h;
        float[] drift;
        float clock,show=-1,truck=-1,deer=-1;
        int wave;
        public Action<int> Cue;
        public int Amount=260, Wind, Style, PlowMinutes=3;
        public float Speed=1, Elapsed;
        public bool Lights=true, Auto=true;
        public bool Performing { get { return show>=0; } }
        public bool Plowing { get { return truck>=0; } }
        public int BoxCount { get { return boxes.Count; } }
        public int PetCount { get { return pets.Count; } }
        public Scene() {
            Resize(1280,720);
            for(int i=0;i<6;i++) ChangePet(i,1);
        }
        public void Resize(int width,int height) {
            w=Math.Max(100,width); h=Math.Max(100,height);
            drift=new float[w/4+1]; bank=new PointF[drift.Length+2];
            boxes.Clear(); flakes.Clear(); truck=show=deer=-1;
            foreach(var pet in pets) pet.x=Rand(20,w-20);
        }
        float Rand(float a,float b) { return a+(b-a)*(float)rng.NextDouble(); }
        public int ChangePet(int kind,int delta) {
            int count=0;
            for(int i=pets.Count-1;i>=0;i--) if(pets[i].kind==kind) {
                if(delta<0) { pets.RemoveAt(i); delta++; } else count++;
            }
            for(int i=0;i<delta;i++) {
                pets.Add(new Body{kind=kind,x=Rand(20,w-20),vx=Rand(25,64)*(rng.Next(2)*2-1),age=Rand(0,6)});
                count++;
            }
            return count;
        }
        public void StartShow() {
            if(Performing) return;
            show=0; wave=0;
            if(Cue!=null) Cue(0);
            for(int i=0;i<170;i++) flakes.Add(Flake(true));
        }
        public void StopShow() { show=-1; }
        public void Plow() { if(!Plowing) { truck=w+62; Elapsed=0; } }
        public void Fly() { deer=-220; flying=true; }
        bool flying;
        Snow Flake(bool burst) {
            double roll=rng.NextDouble();
            int layer=roll<.40?0:roll<.68?1:2;
            float speed=layer==0?Rand(33,57):layer==1?Rand(60,97):Rand(105,157);
            return new Snow {
                x=Rand(0,w),y=burst?-Rand(10,190):Rand(0,h),
                speed=speed*(burst?1.45f:1), texture=layer*8+rng.Next(8),
                phase=Rand(0,6.283f),freq=Rand(.6f,1.6f),
                wind=layer==0?.5f:layer==1?.8f:1.1f,
                sway=layer==0?Rand(5,10):layer==1?Rand(9,16):Rand(14,24)
            };
        }
        float Scale { get { return Math.Min(h/700f,w/810f); } }
        void Throw() {
            for(int side=-1;side<=1;side+=2) for(int i=0;i<6;i++) {
                float x=w/2f+side*285*Scale, y=h-393*Scale;
                float dest=w/2f+side*w*(i+Rand(.1f,.9f))/12;
                float vy=(float)Math.Sqrt(680*Math.Max(1,y-Rand(0,h*.21f)));
                float duration=(vy+(float)Math.Sqrt(vy*vy+680*(h-y)))/340;
                boxes.Add(new Body{x=x,y=y,vx=(dest-x)/duration,vy=-vy,kind=rng.Next(4)});
            }
        }
        public void Tick(float dt) {
            clock+=dt;
            Elapsed+=dt;
            while(flakes.Count<Amount) flakes.Add(Flake(false));
            float breeze=Wind+(float)(14*Math.Sin(clock*.11)+9*Math.Sin(clock*.37+1.3)+6*Math.Sin(clock*.9+.4));
            for(int i=flakes.Count-1;i>=0;i--) {
                Snow f=flakes[i];
                f.x+=dt*(breeze*f.wind+f.sway*(float)Math.Sin(clock*f.freq+f.phase));
                f.y+=dt*f.speed;
                if(f.x < -10) f.x+=w+20;
                if(f.x > w+10) f.x-=w+20;
                int index=Math.Max(0,Math.Min(drift.Length-1,(int)(f.x/4)));
                if(f.y<h-drift[index]) continue;
                for(int n=Math.Max(0,index-2);n<=Math.Min(index+2,drift.Length-1);n++)
                    drift[n]=Math.Min(34,drift[n]+(3-Math.Abs(index-n))*.31f);
                if(flakes.Count>Amount) flakes.RemoveAt(i);
                else { f.y=-10; f.x=Rand(0,w); }
            }
            if(Auto && Elapsed>=PlowMinutes*60) Plow();
            if(Plowing) {
                float before=truck;
                truck-=(w+124)*Speed*dt/7;
                for(int i=Math.Max(0,(int)((truck-40)/4));i<=Math.Min(drift.Length-1,(int)((before+20)/4));i++) drift[i]=0;
                if(truck<0) { Array.Clear(drift,0,drift.Length); truck=-1; }
            }
            if(flying) { deer+=dt*(w+440)/10; if(deer>w+220) flying=false; }
            if(Performing) {
                show+=dt;
                while(wave<5 && show>=1.766f+wave*1.28f) { Throw(); wave++; if(Cue!=null) Cue(wave); }
                if(wave==5 && show>=7.65f) { wave++; if(Cue!=null) Cue(6); }
                if(show>=9.3f) show=-1;
            }
            for(int i=boxes.Count-1;i>=0;i--) {
                var p=boxes[i]; p.age+=dt; p.x+=p.vx*dt; p.y+=p.vy*dt; p.vy+=340*dt;
                if(p.y>=h-13) { p.y=h-13; p.vy=-Math.Abs(p.vy)*.22f; p.vx*=.45f; }
                if(p.age>19 || (Plowing && p.y>h-50 && Math.Abs(p.x-truck)<60)) boxes.RemoveAt(i);
            }
            foreach(var pet in pets) {
                pet.x+=pet.vx*dt;
                if(pet.x<22 || pet.x>w-22) { pet.vx=-pet.vx; pet.x=Math.Max(22,Math.Min(w-22,pet.x)); }
                pet.y=Math.Abs((float)Math.Sin(clock*6+pet.age))*5;
            }
        }
        void Item(Graphics g,Rectangle src,float x,float y,int width,int height) {
            g.DrawImage(objects,new Rectangle((int)x,(int)y,width,height),src,GraphicsUnit.Pixel);
        }
        public void Draw(Graphics g) {
            g.SmoothingMode=SmoothingMode.AntiAlias;
            DrawSnow(g,false);
            for(int i=0;i<drift.Length;i++) {
                float depth=(drift[Math.Max(0,i-1)]+2*drift[i]+drift[Math.Min(i+1,drift.Length-1)])*.25f;
                bank[i]=new PointF(i==drift.Length-1?w:i*4,h-depth);
            }
            bank[drift.Length]=new PointF(w,h);
            bank[drift.Length+1]=new PointF(0,h);
            g.FillPolygon(ice,bank);
            if(Lights) for(int i=0;i<w;i+=12) {
                float y=5+12*Math.Abs((float)Math.Sin(i*.018));
                g.FillEllipse(bulbs[(i/12+(int)(clock*.7))%4],i,y,5,7);
            }
            if(flying) Item(g,new Rectangle(340,161,600,110),deer-200,40+15*(float)Math.Sin(clock*3),400,74);
            if(Performing) {
                int f=show<1.1f ? (int)(show/.11f) : show>=7.5f ? 9-(int)((show-7.5f)*8)%5 : 10+(int)((show-1.1f)/.064f)%20;
                f=Math.Max(0,Math.Min(29,f));
                int width=(int)(512*Scale/.72f), height=(int)(500*Scale/.72f);
                float rise=Math.Min(1,Math.Min(show/.9f,(9.3f-show)/.95f));
                int bottom=h+(int)(height*(1-rise)*(1-rise));
                g.DrawImage(santa,new Rectangle((w-width)/2,bottom-height,width,height),new Rectangle(f%5*512,f/5*500,512,500),GraphicsUnit.Pixel);
            }
            foreach(var p in boxes) {
                int s=26+(int)(Math.Max(0,1-p.age)*26);
                Item(g,new Rectangle(80*p.kind,176,80,80),p.x-s/2,p.y-s/2,s,s);
            }
            foreach(var p in pets) Item(g,new Rectangle(160*p.kind,0,160,160),p.x-29,h-55-p.y,58,58);
            if(Plowing) {
                var state=g.Save();
                g.TranslateTransform(truck,h-72);
                g.ScaleTransform(-1,1);
                Item(g,new Rectangle(240*Style,272,240,144),-67,0,134,80);
                g.Restore(state);
            }
            DrawSnow(g,true);
        }
        public void Dispose() {
            objects.Dispose(); santa.Dispose(); ice.Dispose();
            foreach(var sprite in sprites) if(sprite!=null) sprite.Dispose();
        }
    }
}
