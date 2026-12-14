using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Media;
using System.Runtime.InteropServices;
using System.Text;
using System.Windows.Forms;

[assembly: System.Reflection.AssemblyTitle("Snowlit")]
[assembly: System.Reflection.AssemblyVersion("1.7.3.0")]
namespace Snowlit {
    static class Program {
        [STAThread] static int Main(string[] args) {
            Directory.SetCurrentDirectory(AppDomain.CurrentDomain.BaseDirectory);
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            bool test=args.Length>1 && args[0]=="--self-test";
            bool first;
            using(var mutex=new System.Threading.Mutex(true,@"Local\SnowlitDesktop"+(test?"Test":""),out first)) {
                if(!first) return 0;
                try {
                    using(var panel=new Dashboard(test)) {
                        if(test) { Directory.CreateDirectory(args[1]); panel.Test(args[1]); }
                        else Application.Run(panel);
                    }
                    return 0;
                } catch(Exception ex) {
                    if(test && Directory.Exists(args[1])) File.WriteAllText(Path.Combine(args[1],"error.txt"),ex.ToString());
                    else MessageBox.Show(ex.Message,"Snowlit");
                    return 1;
                }
            }
        }
    }

    sealed class Music : IDisposable {
        [DllImport("winmm.dll",CharSet=CharSet.Unicode)]
        static extern int mciSendString(string command,StringBuilder result,int size,IntPtr hwnd);
        readonly List<string> songs=new List<string>();
        readonly string local;
        int current=-1;
        bool paused;
        public bool Playing { get; private set; }
        public readonly ListBox List=new ListBox();
        public string State="点击歌曲即可播放";
        public Music(string folder) {
            local=Path.Combine(folder,"playlist.txt");
            foreach(var file in Directory.GetFiles("Music","*.mp3")) Add(Path.GetFullPath(file));
            if(File.Exists(local)) foreach(string path in File.ReadAllLines(local))
                if(Path.IsPathRooted(path) && !path.StartsWith(@"\\") && File.Exists(path)) Add(path);
            if(songs.Count>0) List.SelectedIndex=0;
            List.MouseClick+=(s,e)=>{int i=List.IndexFromPoint(e.Location); if(i>=0) Play(i);};
            List.KeyDown+=(s,e)=>{if(e.KeyCode==Keys.Enter) Play(List.SelectedIndex);};
        }
        int Add(string path) {
            int i=songs.FindIndex(f=>String.Equals(f,path,StringComparison.OrdinalIgnoreCase));
            if(i>=0) return i;
            songs.Add(path); List.Items.Add(Path.GetFileNameWithoutExtension(path)); return songs.Count-1;
        }
        public void Import() {
            using(var dlg=new OpenFileDialog { Multiselect=true,Filter="本地音乐|*.mp3;*.wav;*.m4a",RestoreDirectory=true }) {
                if(dlg.ShowDialog()!=DialogResult.OK) return;
                int i=Add(dlg.FileNames[0]);
                foreach(string path in dlg.FileNames) Add(path);
                File.WriteAllLines(local,songs.FindAll(f=>!String.Equals(Path.GetDirectoryName(f),Path.GetFullPath("Music"),StringComparison.OrdinalIgnoreCase)));
                Play(i);
            }
        }
        int Cmd(string text) { return mciSendString(text,null,0,IntPtr.Zero); }
        public void Play(int i) {
            if(i<0 || i>=songs.Count) return;
            List.SelectedIndex=i;
            if(current==i && Playing) return;
            if(current==i && paused && Cmd("play snowTrack")==0) {
                paused=false; Playing=true; State="正在播放"; return;
            }
            Cmd("close snowTrack");
            paused=Playing=false; current=i;
            if(!File.Exists(songs[i]) || songs[i].Contains("\"") ||
               Cmd("open \""+songs[i]+"\" type mpegvideo alias snowTrack")!=0 || Cmd("play snowTrack")!=0) {
                State="请检查文件或系统解码器"; return;
            }
            Playing=true; State="正在播放";
        }
        public void Pause() {
            if(Playing) { paused=Cmd("pause snowTrack")==0; if(!paused) Cmd("close snowTrack"); }
            Playing=false; State="已暂停";
        }
        public void CheckEnd() {
            if(!Playing) return;
            var sb=new StringBuilder(64);
            if(mciSendString("status snowTrack mode",sb,64,IntPtr.Zero)==0 && sb.ToString()=="stopped") {
                Playing=false; Play((current+1)%songs.Count);
            }
        }
        public void Dispose() { Cmd("close snowTrack"); }
    }

    sealed class Dashboard : Form {
        [StructLayout(LayoutKind.Sequential)] struct Input { public uint size,tick; }
        [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref Input data);
        static uint Idle() {
            Input data=new Input{size=8};
            return GetLastInputInfo(ref data)? unchecked((uint)Environment.TickCount-data.tick):0;
        }
        readonly Color dark=Color.FromArgb(26,36,50), card=Color.FromArgb(41,55,73),
            accent=Color.FromArgb(255,218,159), ink=Color.FromArgb(245,244,238);
        readonly Scene scene=new Scene();
        readonly Overlay snow;
        readonly Music music;
        readonly NotifyIcon tray=new NotifyIcon();
        readonly Timer timer=new Timer {Interval=16};
        readonly Stopwatch clock=Stopwatch.StartNew();
        readonly SoundPlayer effect=new SoundPlayer();
        readonly ComboBox monitors=new ComboBox();
        readonly Panel[] pages={new Panel(),new Panel(),new Panel()};
        readonly Button[] tabs=new Button[3], modes=new Button[3];
        readonly string folder;
        readonly bool testing;
        Label playerState, plowState;
        Button play, pause;
        CheckBox sounds, hourly;
        ComboBox idleDelay;
        Form saver;
        string target;
        int mode=-1;
        bool stopped, quitting, refreshing;
        double previous, check;
        DateTime lastHour=DateTime.MinValue;
        Screen selected;
        public Dashboard(bool test) {
            testing=test;
            folder=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),test?"Snowlit-Test":"Snowlit");
            Directory.CreateDirectory(folder);
            music=new Music(folder);
            snow=new Overlay(scene);
            Text="Snowlit"; Icon=new Icon("Snowlit.ico");
            Font=new Font("Microsoft YaHei UI",9);
            BackColor=dark; ForeColor=ink;
            AutoScaleMode=AutoScaleMode.None; FormBorderStyle=FormBorderStyle.FixedSingle;
            MaximizeBox=false; StartPosition=FormStartPosition.CenterScreen;
            ClientSize=new Size(570,608);
            MakeUI();
            LoadSettings();
            Screens();
            scene.Cue=i=>{
                if(!testing && sounds.Checked && mode!=0 && mode!=2) {
                    effect.SoundLocation=Path.GetFullPath("effects/santa-"+i+".wav"); effect.Play();
                }
            };
            if(testing) return;
            tray.Icon=Icon; tray.Text="Snowlit · 单击打开"; tray.Visible=true;
            tray.MouseClick+=(s,e)=>{if(e.Button==MouseButtons.Left) RestorePanel();};
            var menu=new ContextMenuStrip();
            menu.Items.Add("打开 Snowlit",null,(s,e)=>RestorePanel());
            menu.Items.Add("一键嗨起来",null,(s,e)=>Mode(1));
            menu.Items.Add("立即铲雪",null,(s,e)=>Sweep());
            menu.Items.Add("退出 Snowlit",null,(s,e)=>Quit());
            tray.ContextMenuStrip=menu;
            Shown+=(s,e)=>{snow.Show(); TopMost=true; timer.Start();};
            Resize+=(s,e)=>{if(WindowState==FormWindowState.Minimized) Hide();};
            FormClosing+=(s,e)=>{if(!quitting && e.CloseReason==CloseReason.UserClosing) {e.Cancel=true; Hide();}};
            timer.Tick+=(s,e)=>Step();
            Microsoft.Win32.SystemEvents.DisplaySettingsChanged+=ScreenChange;
        }
        void RestorePanel() { StopSaver(); Show(); WindowState=FormWindowState.Normal; Activate(); }
        void Quit() { quitting=true; Close(); }
        void ScreenChange(object s,EventArgs e) { if(IsHandleCreated && !IsDisposed) BeginInvoke((Action)Screens); }
        void Screens() {
            StopSaver();
            refreshing=true;
            monitors.Items.Clear(); monitors.Items.Add("跟随主屏");
            selected=Screen.PrimaryScreen;
            int index=0;
            foreach(Screen scr in Screen.AllScreens) {
                var b=scr.Bounds;
                int id=monitors.Items.Add("屏幕 "+monitors.Items.Count+" · "+b.Width+" × "+b.Height+(scr.Primary?"  主屏":""));
                if(scr.DeviceName==target) { selected=scr; index=id; }
            }
            monitors.SelectedIndex=index;
            snow.SetScreen(selected);
            refreshing=false;
        }
        void LoadSettings() {
            string path=Path.Combine(folder,"preferences.txt");
            if(testing || !File.Exists(path)) return;
            string[] values=File.ReadAllLines(path);
            if(values.Length<3) return;
            target=values[0]; sounds.Checked=values[1]=="True"; hourly.Checked=values[2]=="True";
        }
        void SaveSettings() {
            if(!testing) File.WriteAllLines(Path.Combine(folder,"preferences.txt"),
                new[]{target??"",sounds.Checked.ToString(),hourly.Checked.ToString()});
        }
        T Put<T>(Control parent,T c,int x,int y,int w,int h) where T:Control {
            c.SetBounds(x,y,w,h); c.ForeColor=ink; c.BackColor=parent.BackColor;
            parent.Controls.Add(c); return c;
        }
        Label TextAt(Control parent,string value,int x,int y,int w,int h=26) {
            return Put(parent,new Label{ Text=value,AutoEllipsis=true,TextAlign=ContentAlignment.MiddleLeft },x,y,w,h);
        }
        Button Btn(Control parent,string text,int x,int y,int w,Action fn,bool primary=false) {
            var b=Put(parent,new Button{Text=text,FlatStyle=FlatStyle.Flat,Cursor=Cursors.Hand},x,y,w,33);
            b.FlatAppearance.BorderSize=0;
            b.BackColor=primary?accent:Color.FromArgb(56,72,93); b.ForeColor=primary?dark:ink;
            b.Click+=(s,e)=>fn(); return b;
        }
        CheckBox Check(Control parent,string title,int x,int y,int width,bool value,Action<bool> apply) {
            var c=Put(parent,new CheckBox{Text=title,Checked=value},x,y,width,30);
            c.CheckedChanged+=(s,e)=>apply(c.Checked); return c;
        }
        Panel Card(Control parent,int x,int y,int width,int height,string title) {
            var c=Put(parent,new Panel(),x,y,width,height); c.BackColor=card;
            var l=TextAt(c,title,14,9,width>300?width-28:125); l.ForeColor=accent; l.Font=new Font(Font,FontStyle.Bold);
            return c;
        }
        void Slider(Panel p,string title,int y,int min,int max,int value,Action<int> set) {
            TextAt(p,title,12,y,108);
            var number=TextAt(p,value.ToString(),164,y,70);
            number.TextAlign=ContentAlignment.MiddleRight;
            var bar=Put(p,new TrackBar{Minimum=min,Maximum=max,Value=value,TickStyle=TickStyle.None,AutoSize=false},8,y+26,236,28);
            bar.ValueChanged+=(s,e)=>{set(bar.Value); number.Text=bar.Value.ToString();};
        }
        void MenuAt(Control parent,ComboBox box,int x,int y,int width,string[] options) {
            box.DropDownStyle=ComboBoxStyle.DropDownList; box.FlatStyle=FlatStyle.Flat;
            Put(parent,box,x,y,width,28); box.BackColor=Color.FromArgb(56,72,93);
            if(options!=null) {box.Items.AddRange(options);box.SelectedIndex=0;}
        }
        void MakeUI() {
            var header=Put(this,new PictureBox{Image=new Bitmap("Art/winter.png"),SizeMode=PictureBoxSizeMode.StretchImage},15,12,540,110);
            header.Paint+=(s,e)=>{using(var f=new Font("Georgia",24,FontStyle.Bold)) {
                e.Graphics.DrawString("Snowlit",f,Brushes.FloralWhite,14,23);
                e.Graphics.DrawString("CHRISTMAS  EDITION",Font,Brushes.LightGoldenrodYellow,20,69);
            }};
            Point grab=Point.Empty;
            header.Cursor=Cursors.SizeAll;
            header.MouseDown+=(s,e)=>grab=e.Location;
            header.MouseMove+=(s,e)=>{if(e.Button==MouseButtons.Left) Location=new Point(Left+e.X-grab.X,Top+e.Y-grab.Y);};
            for(int i=0;i<3;i++) {
                int n=i;
                modes[i]=Btn(this,new[]{"安静模式","一键嗨起来","屏保模式"}[i],15+i*183,132,174,()=>Mode(n));
                tabs[i]=Btn(this,new[]{"雪夜","圣诞伙伴","桌面设置"}[i],15+i*107,175,101,()=>Tab(n));
                Put(this,pages[i],15,218,540,267);
            }
            pause=Btn(this,"暂停下雪",375,175,94,ToggleSnow);
            Btn(this,"退出",476,175,79,Quit);
            var weather=Card(pages[0],0,0,260,267,"雪与风");
            Slider(weather,"雪花数量",46,40,950,scene.Amount,x=>scene.Amount=x);
            Slider(weather,"风向与风速",114,-120,120,0,x=>scene.Wind=x);
            Check(weather,"顶部彩灯",14,184,104,true,v=>scene.Lights=v);
            Btn(weather,"放飞驯鹿",126,183,118,()=>scene.Fly());
            TextAt(weather,"负值向左吹，正值向右吹",14,227,228).ForeColor=Color.LightSteelBlue;
            var audio=Card(pages[0],271,0,269,267,"圣诞八音盒");
            Btn(audio,"+ 本地",177,6,78,()=>music.Import());
            Put(audio,music.List,13,47,243,128);
            music.List.IntegralHeight=false; music.List.BorderStyle=BorderStyle.None;
            music.List.BackColor=Color.FromArgb(32,45,62);
            playerState=TextAt(audio,"点歌播放",13,183,242);
            Btn(audio,"上一首",12,219,76,()=>ChangeSong(-1));
            play=Btn(audio,"播放",96,219,77,()=>{if(music.Playing) music.Pause(); else music.Play(music.List.SelectedIndex);},true);
            Btn(audio,"下一首",181,219,76,()=>ChangeSong(1));
            var friends=Card(pages[1],0,0,540,267,"桌面伙伴     ·     按住 Shift 一次增减 10 只");
            for(int i=0;i<6;i++) {
                int n=i,x=16+i%2*260,y=52+i/2*66;
                var label=TextAt(friends,new[]{"小狗","企鹅","麋鹿","姜饼人","北极熊","小精灵"}[n],x,y,88,34);
                var count=TextAt(friends,"1",x+137,y,50,34);
                count.TextAlign=ContentAlignment.MiddleCenter;
                Btn(friends,"−",x+91,y,42,()=>count.Text=scene.ChangePet(n,(ModifierKeys&Keys.Shift)!=0?-10:-1).ToString());
                Btn(friends,"+",x+192,y,42,()=>count.Text=scene.ChangePet(n,(ModifierKeys&Keys.Shift)!=0?10:1).ToString());
                label.Click+=(s,e)=>count.Text=scene.ChangePet(n,Int32.MinValue).ToString();
            }
            var plow=Card(pages[2],0,0,260,267,"铲雪车");
            Btn(plow,"立即铲雪",146,6,100,Sweep,true);
            var style=new ComboBox();
            MenuAt(plow,style,14,51,230,new[]{"经典黄","圣诞红","姜饼糖","冰晶雪"});
            style.SelectedIndexChanged+=(s,e)=>scene.Style=style.SelectedIndex;
            Slider(plow,"车速 (%)",89,50,220,100,v=>scene.Speed=v/100f);
            Check(plow,"自动铲雪",14,154,110,true,v=>scene.Auto=v);
            var interval=new ComboBox();
            MenuAt(plow,interval,129,155,115,new[]{"1 分钟","3 分钟","5 分钟","10 分钟"});
            interval.SelectedIndex=1;
            interval.SelectedIndexChanged+=(s,e)=>scene.PlowMinutes=new[]{1,3,5,10}[interval.SelectedIndex];
            plowState=TextAt(plow,"距出车 03:00",14,208,230,38);
            var away=Card(pages[2],271,0,269,267,"木屋屏保");
            TextAt(away,"开启屏保模式后，空闲多久进入？",12,49,247);
            idleDelay=new ComboBox();
            MenuAt(away,idleDelay,14,88,235,new[]{"30 秒","1 分钟","3 分钟","5 分钟","10 分钟"});
            idleDelay.SelectedIndex=1;
            Btn(away,"立即显示屏保",14,136,235,StartSaver);
            TextAt(away,"移动鼠标或按键退出，不锁屏。",14,192,238,48);
            Btn(this,"召唤圣诞老人",15,499,134,()=>{Resume(); scene.StartShow();Hide();},true);
            Btn(this,"立即铲雪",158,499,105,Sweep);
            sounds=Check(this,"音效",279,500,77,true,v=>{if(!v)effect.Stop();});
            hourly=Check(this,"整点礼物雨",367,500,157,true,v=>{});
            TextAt(this,"显示器",16,552,68);
            MenuAt(this,monitors,83,552,232,null);
            monitors.SelectedIndexChanged+=(s,e)=>{
                if(refreshing) return;
                int i=monitors.SelectedIndex-1;
                var all=Screen.AllScreens;
                target=i>=0 && i<all.Length?all[i].DeviceName:"";
                Screens(); SaveSettings();
            };
            Btn(this,"收起到托盘",420,547,135,Hide);
            Tab(0);
        }
        void ChangeSong(int dir) {
            int n=music.List.Items.Count;
            if(n>0) music.Play((music.List.SelectedIndex+n+dir)%n);
        }
        void Tab(int n) {
            for(int i=0;i<3;i++) {pages[i].Visible=i==n; tabs[i].BackColor=i==n?Color.FromArgb(88,84,117):card;}
        }
        void Mode(int n) {
            mode=n;
            for(int i=0;i<3;i++) modes[i].BackColor=i==n?Color.FromArgb(69,113,110):card;
            if(n==1) {
                Resume(); music.Play(music.List.SelectedIndex); scene.StartShow();
                if(!testing) Hide();
            } else if(n>=0) { music.Pause();effect.Stop();scene.StopShow(); }
        }
        void Resume() {if(stopped) ToggleSnow();}
        void Sweep() { Resume();scene.Plow(); }
        void ToggleSnow() {
            stopped=!stopped; pause.Text=stopped?"继续下雪":"暂停下雪";
            if(stopped) {snow.Hide();effect.Stop();scene.StopShow();} else snow.Show();
        }
        void StartSaver() {
            if(saver!=null) return;
            music.Pause(); effect.Stop(); scene.StopShow(); Hide(); snow.Hide();
            saver=new Form {FormBorderStyle=FormBorderStyle.None,StartPosition=FormStartPosition.Manual,Bounds=selected.Bounds,
                TopMost=true,ShowInTaskbar=false,BackgroundImage=new Bitmap("screensaver_bg.jpg"),BackgroundImageLayout=ImageLayout.Stretch};
            var time=TextAt(saver,DateTime.Now.ToString("HH:mm"),0,40,saver.Width,120);
            time.BackColor=Color.Transparent; time.TextAlign=ContentAlignment.MiddleCenter; time.Font=new Font("Segoe UI",52);
            saver.KeyDown+=(s,e)=>StopSaver(); saver.MouseDown+=(s,e)=>StopSaver();
            saver.FormClosed+=(s,e)=>{if(saver!=null)StopSaver();};
            saver.Show();
            saverStart=clock.Elapsed.TotalSeconds;
        }
        double saverStart;
        void StopSaver() {
            if(saver==null) return;
            var old=saver; saver=null; old.BackgroundImage.Dispose();old.Dispose();
            if(!stopped && !quitting) snow.Show();
        }
        void Step() {
            double now=clock.Elapsed.TotalSeconds;
            float dt=(float)Math.Min(.08,now-previous); previous=now;
            if(saver!=null) {
                saver.Controls[0].Text=DateTime.Now.ToString("HH:mm");
                if(now-saverStart>.65 && Idle()<500) StopSaver();
                return;
            }
            if(now>=check) {
                check=now+.25;
                music.CheckEnd();
                if((mode==0 || mode==2) && music.Playing || mode==1 && !music.Playing) Mode(-1);
                play.Text=music.Playing?"暂停":"播放"; playerState.Text=music.State;
                int left=Math.Max(0,(int)Math.Ceiling(60*scene.PlowMinutes-scene.Elapsed));
                plowState.Text=scene.Plowing?"正在铲雪…":!scene.Auto?"手动模式":String.Format("距定时出车     {0:00}:{1:00}",left/60,left%60);
                if(mode==2 && Idle()>=1000*new[]{30,60,180,300,600}[idleDelay.SelectedIndex]) {StartSaver();return;}
                DateTime t=DateTime.Now;
                if(t.Minute==0 && t.Second<5 && hourly.Checked && !stopped && t.Subtract(lastHour).TotalMinutes>45) {
                    lastHour=t; scene.StartShow();
                }
            }
            if(!stopped) {scene.Tick(dt);snow.PaintFrame();}
        }
        public void Test(string dir) {
            Show(); Application.DoEvents();
            scene.Resize(1280,720);
            for(int i=0;i<3;i++) {
                Tab(i); Application.DoEvents();
                using(var b=new Bitmap(Width,Height)) {
                    DrawToBitmap(b,new Rectangle(Point.Empty,b.Size));
                    b.Save(Path.Combine(dir,"panel"+i+".png"),System.Drawing.Imaging.ImageFormat.Png);
                }
            }
            for(int layer=0;layer<3;layer++) {
                var dot=scene.SoftDot(layer*8+7,2,2);
                if(dot.GetPixel(10,10).A<=dot.GetPixel(11,10).A || dot.GetPixel(11,10).A==0 || dot.GetPixel(0,0).A!=0)
                    throw new Exception("Snow alpha gradient");
            }
            using(var b=new Bitmap(1280,720)) using(var g=Graphics.FromImage(b)) {
                for(int i=0;i<120;i++) {
                    scene.Tick(1f/30);
                    g.Clear(dark); scene.Draw(g);
                    b.Save(Path.Combine(dir,"snow"+i.ToString("D3")+".jpg"),System.Drawing.Imaging.ImageFormat.Jpeg);
                    if(i==60)b.Save(Path.Combine(dir,"snow.png"),System.Drawing.Imaging.ImageFormat.Png);
                }
            }
            scene.StartShow();
            for(int i=0;i<300;i++) {
                scene.Tick(1f/30);
                if(i==120) using(var b=new Bitmap(1280,720)) using(var g=Graphics.FromImage(b)) {
                    g.Clear(dark); scene.Draw(g); b.Save(Path.Combine(dir,"show.png"),System.Drawing.Imaging.ImageFormat.Png);
                }
            }
            if(scene.BoxCount!=60 || scene.Performing || music.List.Items.Count<5) throw new Exception("gift or track count");
            Sweep(); if(!scene.Plowing) throw new Exception("dispatch");
            for(int i=0;i<360;i++) scene.Tick(1f/30);
            if(scene.Plowing || scene.ChangePet(1,10)!=11) throw new Exception("plow or pets");
            snow.SetScreen(selected);snow.Show();snow.PaintFrame();snow.Hide();
            File.WriteAllText(Path.Combine(dir,"passed.txt"),"Snowlit Windows smoke tests passed");
        }
        protected override void Dispose(bool disposing) {
            if(disposing && !IsDisposed) {
                quitting=true;
                if(!testing) {Microsoft.Win32.SystemEvents.DisplaySettingsChanged-=ScreenChange;SaveSettings();}
                timer.Dispose(); tray.Visible=false;tray.Dispose();StopSaver();snow.Dispose();scene.Dispose();music.Dispose();effect.Dispose();
            }
            base.Dispose(disposing);
        }
    }
}
