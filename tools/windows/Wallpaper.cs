// Windows x64 host. Explorer keeps ownership of icons and normal input.
// The child renderer uses Godot's --wid option. No startup or wallpaper registry writes.
using System;
using System.IO;
using System.Drawing;
using System.Diagnostics;
using System.Windows.Forms;
using System.Runtime.InteropServices;
using System.Text;
using System.Globalization;

sealed class Wallpaper : Form {
    const string Game="SRT4 Simulator.exe";
    static readonly IntPtr Nil=IntPtr.Zero;
    const int Style=-16, ExStyle=-20;
    delegate bool Callback(IntPtr w, IntPtr l);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindow(string cls,string title);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr p,IntPtr after,string cls,string title);
    [DllImport("user32.dll")] static extern bool EnumWindows(Callback cb,IntPtr arg);
    [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr parent,Callback cb,IntPtr arg);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr w,uint m,IntPtr wp,IntPtr lp,uint flags,uint ms,out IntPtr result);
    [DllImport("user32.dll",SetLastError=true)] static extern IntPtr SetParent(IntPtr w,IntPtr parent);
    [DllImport("user32.dll")] static extern IntPtr GetParent(IntPtr w);
    [DllImport("user32.dll")] static extern bool IsWindow(IntPtr w);
    [DllImport("user32.dll")] static extern IntPtr GetAncestor(IntPtr w,uint flags);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr w,int n);
    [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr w,int n,int value);
    [DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr w,IntPtr after,int x,int y,int cx,int cy,uint flags);
    [DllImport("user32.dll")] static extern bool SetLayeredWindowAttributes(IntPtr w,uint key,byte alpha,uint flags);
    [DllImport("user32.dll")] static extern bool ScreenToClient(IntPtr w,ref Point p);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr w,out uint pid);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int k);
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point p);
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [StructLayout(LayoutKind.Sequential)] struct Rect {public int left,top,right,bottom;}
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr w,out Rect r);
    [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr mode);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr w,uint m,IntPtr wp,IntPtr lp);
    readonly Timer timer=new Timer();
    readonly Stopwatch clock=new Stopwatch();
    readonly NotifyIcon tray=new NotifyIcon();
    readonly string path=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,Game);
    readonly string channel=Path.Combine(Path.GetTempPath(),"srt4-"+Guid.NewGuid().ToString("N")+".txt");
    readonly bool test;
    readonly string log;
    readonly ToolStripMenuItem[] modes=new ToolStripMenuItem[6];
    IntPtr desktop,icons,prog,child;
    bool raised,preview,drag,rev,paused,auto,slow,covered,stopping;
    int x,y,mode,zoom,reset,step;
    string last="";
    Rectangle area;
    Point previous;
    Process game;
    ToolStripMenuItem spin,pause,motion;
    public Wallpaper(string[] args) {
        test=Array.IndexOf(args,"--test-preview")>=0 || Array.IndexOf(args,"--test-host")>=0;
        preview=Array.IndexOf(args,"--test-preview")>=0 || Array.IndexOf(args,"--preview")>=0;
        log=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"..","wallpaper-check.log");
        if(test) File.WriteAllText(log,"Explorer available "+(FindWindow("Progman",null)!=Nil)+"\r\n");
        if(!File.Exists(path)) throw new FileNotFoundException("Keep both SRT4 launchers in the same extracted folder.");
        area=Screen.PrimaryScreen.Bounds;
        if(!preview) {
            if(test){
                area=new Rectangle(0,0,1024,576);
                desktop=CreateWindowEx(0x8000080,"Static","SRT-4 host test",unchecked((int)0x96000000),0,0,area.Width,area.Height,Nil,Nil,Nil,Nil);
                icons=CreateWindowEx(0,"Static","Test icon layer",0x50000000,0,0,1,1,desktop,Nil,Nil,Nil);
                raised=true;
            }
            try{ if(!test) FindDesktop(); Attach(); }
            catch(Exception ex){
                if(IsWindow(host))DestroyWindow(host);
                if(test)throw;
                if(MessageBox.Show(ex.Message+"\n\nOpen an interactive preview instead?","SRT-4 Wallpaper",MessageBoxButtons.YesNo)!=DialogResult.Yes)throw new OperationCanceledException();
                preview=true;
            }
        }
        Text="SRT-4  |  Interactive wallpaper preview";
        Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        StartPosition=FormStartPosition.Manual;
        BackColor=Color.FromArgb(8,17,30);
        AutoScaleMode=AutoScaleMode.None;
        if(preview) {
            ClientSize=new Size(Math.Min(960,area.Width-60),Math.Min(540,area.Height-100));
            Location=new Point((area.Width-Width)/2,(area.Height-Height)/2);
        } else {
            FormBorderStyle=FormBorderStyle.None;
            ShowInTaskbar=false;
            Bounds=new Rectangle(-30000,-30000,1,1);
            Opacity=0;
        }
        BuildMenu();
        timer.Interval=32;
        timer.Tick+=TickHost;
    }
    protected override bool ShowWithoutActivation {get{return !preview;}}
    protected override CreateParams CreateParams {
        get {
            var p=base.CreateParams;
            if(!preview) p.ExStyle|=0x08000080;
            return p;
        }
    }
    void TraceStep(string text){if(test)File.AppendAllText(log,text+"\r\n");}
    void FindDesktop() {
        prog=FindWindow("Progman",null);
        if(prog==Nil) throw new Exception("Windows Explorer is unavailable. Start Explorer, then reopen the wallpaper.");
        IntPtr result;
        SendMessageTimeout(prog,0x052c,new IntPtr(13),new IntPtr(1),2,1200,out result);
        icons=FindWindowEx(prog,Nil,"SHELLDLL_DefView",null);
        raised=icons!=Nil && ((GetWindowLong(prog,ExStyle)&0x200000)!=0 ||
            FindWindowEx(prog,Nil,"WorkerW",null)!=Nil);
        if(raised) desktop=prog;
        else EnumWindows(delegate(IntPtr w,IntPtr unused) {
            var view=FindWindowEx(w,Nil,"SHELLDLL_DefView",null);
            if(view==Nil) return true;
            icons=view;
            desktop=FindWindowEx(Nil,w,"WorkerW",null);
            return desktop==Nil;
        },Nil);
        TraceStep("Found host "+(desktop!=Nil)+" raised "+raised);
        if(desktop==Nil) throw new Exception("Explorer has no usable desktop layer. Close other live wallpaper apps and try again.");
    }
    [DllImport("user32.dll",CharSet=CharSet.Unicode,SetLastError=true)]
    static extern IntPtr CreateWindowEx(int ex,string cls,string name,int style,int x,int y,int width,int height,IntPtr parent,IntPtr menu,IntPtr instance,IntPtr data);
    [DllImport("user32.dll")] static extern bool DestroyWindow(IntPtr window);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    IntPtr host;
    Size RenderSize {get{return preview?ClientSize:area.Size;}}
    void Attach() {
        // Use a native child, keeping the WinForms message loop independent of Explorer.
        host=CreateWindowEx(0x8000080,"Static","SRT4 Live",unchecked((int)0x86000000),0,0,area.Width,area.Height,Nil,Nil,Nil,Nil);
        if(host==Nil) throw new Exception("Cannot open host. Error "+Marshal.GetLastWin32Error());
        SetWindowLong(host,Style,0x46000000);
        SetParent(host,desktop);
        int code=Marshal.GetLastWin32Error();
        if(raised) SetWindowLong(host,ExStyle,GetWindowLong(host,ExStyle)|0x80000);
        TraceStep("Created "+(host!=Nil));
        if(host==Nil || GetParent(host)!=desktop)throw new Exception("Could not create wallpaper layer. Windows error "+code);
        if(raised && !SetLayeredWindowAttributes(host,0,255,2)) throw new Exception("Windows could not compose the desktop layer.");
        TraceStep("Composed");
        PositionHost();
        TraceStep("Desktop child visible "+IsWindowVisible(host));
    }
    void PositionHost(){
        Point origin=area.Location;
        ScreenToClient(desktop,ref origin);
        TraceStep("Positioning");
        if(!SetWindowPos(host,raised?icons:Nil,origin.X,origin.Y,area.Width,area.Height,0x50))
            throw new Exception("Unable to place the wallpaper on this desktop.");
    }
    protected override void OnLoad(EventArgs e) {
        base.OnLoad(e);
        TraceStep("Form loaded");
        if(preview)host=Handle;
        WriteControls(false);
        var start=new ProcessStartInfo(path,"--wid "+host.ToInt64()+" --resolution "+RenderSize.Width+"x"+RenderSize.Height+
            " --position 0,0 --borderless --audio-driver Dummy --max-fps 30 -- --srt-wallpaper");
        start.UseShellExecute=false;
        start.WorkingDirectory=AppDomain.CurrentDomain.BaseDirectory;
        start.EnvironmentVariables["SRT4_CHANNEL"]=channel;
        if(test) start.EnvironmentVariables["SRT4_CHECK"]=Path.Combine(Path.GetDirectoryName(log),"pf-desk");
        game=Process.Start(start);
        TraceStep("Started renderer");
        clock.Start();
        timer.Start();
        tray.Visible=true;
        if(!test) tray.ShowBalloonTip(3500,"SRT-4 wallpaper","Middle-drag to rotate. Hold Shift over the desktop to rev. Right-click this icon for controls.",ToolTipIcon.Info);
    }
    ToolStripMenuItem Option(ContextMenuStrip m,string label,Action act) {
        var item=new ToolStripMenuItem(label);
        item.Click+=delegate {act();};
        m.Items.Add(item);
        return item;
    }
    void SetMode(int i) {
        mode=i;
        for(int k=0;k<modes.Length;k++) modes[k].Checked=k==mode;
    }
    void BuildMenu(){
        var m=new ContextMenuStrip();
        m.Items.Add(new ToolStripMenuItem("SRT-4   /   2.4L TURBO"){Enabled=false});
        string[] labels={"Complete engine","Exposed cams","X-ray","Cutaway","Combustion strokes","Exploded view"};
        for(int i=0;i<labels.Length;i++){int j=i;modes[i]=Option(m,labels[i],delegate{SetMode(j);});}
        SetMode(0);
        m.Items.Add(new ToolStripSeparator());
        spin=Option(m,"Auto-rotate",delegate{spin.Checked=auto=!auto;});
        motion=Option(m,"Slow motion",delegate{motion.Checked=slow=!slow;});
        pause=Option(m,"Pause",delegate{pause.Checked=paused=!paused;});
        Option(m,"Zoom in",delegate{zoom=Math.Max(-6,zoom-1);});
        Option(m,"Zoom out",delegate{zoom=Math.Min(8,zoom+1);});
        Option(m,"Reset camera",delegate{reset++;zoom=0;spin.Checked=auto=false;});
        m.Items.Add(new ToolStripSeparator());
        Option(m,"Open simulator",delegate{Process.Start(path);});
        Option(m,"Exit wallpaper",delegate{Close();});
        tray.Text="SRT-4  |  Middle-drag to orbit, Shift to rev";
        tray.Icon=Icon;
        tray.ContextMenuStrip=m;
        tray.DoubleClick+=delegate{pause.PerformClick();};
    }
    void WriteControls(bool quit){
        string data=String.Join(",",x,y,rev?1:0,(paused||covered)?1:0,auto?1:0,mode,zoom,reset,slow?1:0,quit?1:0,clock.ElapsedMilliseconds/2000,"end");
        if(data==last)return;
        try {
            File.WriteAllText(channel,data,Encoding.ASCII);
            last=data;
        }catch(IOException){}
    }
    bool IsDesktop(IntPtr w) {
        if(w==Nil)return false;
        IntPtr root=GetAncestor(w,2);
        return w==child || w==Handle || root==Handle || (!preview && (root==prog || root==desktop || (icons!=Nil && root==GetAncestor(icons,2))));
    }
    void TickHost(object sender,EventArgs e) {
        if(game.HasExited || (!preview && !IsWindow(host))) {
            if(test && game.HasExited)File.AppendAllText(log,"child code "+game.ExitCode+"\r\n");
            if(!stopping && child==Nil) Fail("The simulator closed during wallpaper startup. Try launching the simulator directly.");
            else Close();
            return;
        }
        if(child==Nil){
            WriteControls(false);
            long value=0;
            try {if(File.Exists(channel+".hwnd"))long.TryParse(File.ReadAllText(channel+".hwnd"),out value);} catch(IOException){}
            if(value==0){
                if(clock.ElapsedMilliseconds>30000)Fail("The renderer could not attach to the wallpaper host.");
                return;
            }
            var render=new IntPtr(value);
            uint pid;
            GetWindowThreadProcessId(render,out pid);
            if(test)File.AppendAllText(log,"Renderer PID matches "+(pid==game.Id)+" embedded "+(GetParent(render)==host)+"\r\n");
            if(pid!=game.Id){Fail("The renderer window did not match the launched game.");return;}
            child=render;
            if(GetParent(child)!=host || (GetWindowLong(child,Style)&0x40000000)==0) {
                SetWindowLong(child,Style,(GetWindowLong(child,Style)&~unchecked((int)0x80cf0000))|0x40000000);
                SetParent(child,host);
                SetWindowPos(child,Nil,0,0,RenderSize.Width,RenderSize.Height,0x70);
                if(GetParent(child)!=host){Fail("Windows declined to embed the game.");return;}
            }
            FitChild();
            TraceStep("Renderer attached "+(GetParent(child)==host));
            clock.Restart();
        }
        if(test) { WriteControls(false); TestStep();return; }
        if(!preview && (++step%16)==0) {
            if(Screen.PrimaryScreen.Bounds!=area){area=Screen.PrimaryScreen.Bounds;PositionHost();FitChild();}
            var w=GetForegroundWindow(); Rect r;
            covered=!IsDesktop(w) && GetWindowRect(w,out r) && r.left<=area.Left && r.right>=area.Right && r.top<=area.Top && r.bottom>=area.Bottom;
        }
        Point p=Cursor.Position;
        bool over=!covered && area.Contains(p) && IsDesktop(WindowFromPoint(p));
        bool down=over && GetAsyncKeyState(4)<0;
        if(down && drag){x+=p.X-previous.X;y+=p.Y-previous.Y;spin.Checked=auto=false;}
        drag=down;previous=p;
        rev=over && GetAsyncKeyState(16)<0;
        WriteControls(false);
    }
    void FitChild(){
        if(child!=Nil && RenderSize.Width>0 && RenderSize.Height>0) SetWindowPos(child,Nil,0,0,RenderSize.Width,RenderSize.Height,0x14);
    }
    protected override void OnResize(EventArgs e){base.OnResize(e);FitChild();}
    void TestStep(){
        if(clock.ElapsedMilliseconds<4000+step*1100)return;
        Rect r; GetWindowRect(child,out r);
        File.AppendAllText(log,"Embedded "+(r.right-r.left)+"x"+(r.bottom-r.top)+" mode "+mode+"\r\n");
        if(!preview){
            Rect box;GetWindowRect(host,out box);
            File.AppendAllText(log,"Desktop parent "+(GetParent(host)==desktop)+" raised "+raised+" host "+box.left+","+box.top+" "+(box.right-box.left)+"x"+(box.bottom-box.top)+"\r\n");
        }
        if(step>=6){Close();return;}
        step++;
        SetMode(step%6);
        x+=40;rev=!rev;zoom=step%2;
        WriteControls(false);
    }
    void Fail(string msg) {
        timer.Stop();
        if(test)File.AppendAllText(log,msg+"\r\n");
        else MessageBox.Show(msg,"SRT-4 Wallpaper");
        Close();
    }
    protected override void OnFormClosing(FormClosingEventArgs e){
        stopping=true;timer.Stop();tray.Visible=false;
        WriteControls(true);
        if(game!=null && !game.HasExited){
            if(IsWindow(child))PostMessage(child,0x10,Nil,Nil);
            if(!game.WaitForExit(2500) && !game.HasExited){game.Kill();game.WaitForExit(1000);}
        }
        if(test)File.AppendAllText(log,"Exited "+(game==null || game.HasExited)+"\r\n");
        base.OnFormClosing(e);
    }
    protected override void Dispose(bool disposing){
        if(disposing) {
            TraceStep("Disposing host");
            if(!preview && IsWindow(host))DestroyWindow(host);
            if(test && !preview && IsWindow(desktop)) DestroyWindow(desktop);
            timer.Dispose();tray.Dispose();
            if(game!=null)game.Dispose();
            try{File.Delete(channel);File.Delete(channel+".hwnd");}catch(IOException){}
        }
        base.Dispose(disposing);
    }
    [STAThread] static void Main(string[] args) {
        bool first;
        using(var mutex=new System.Threading.Mutex(true,@"Local\SRT4WallpaperHostV1",out first)){
            if(!first){MessageBox.Show("SRT-4 is already running. Right-click its tray icon for controls or Exit wallpaper.");return;}
            try {
                SetProcessDpiAwarenessContext(new IntPtr(-4));
                Application.SetUnhandledExceptionMode(UnhandledExceptionMode.ThrowException);
                Application.EnableVisualStyles();
                using(var app=new Wallpaper(args))Application.Run(app);
            }catch(Exception ex){
                if(ex is OperationCanceledException)return;
                if(Array.IndexOf(args,"--test-preview")>=0 || Array.IndexOf(args,"--test-host")>=0) File.AppendAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"..","wallpaper-check.log"),ex.ToString());
                else MessageBox.Show(ex.Message,"SRT-4 Wallpaper",MessageBoxButtons.OK,MessageBoxIcon.Warning);
            }
        }
    }
}
