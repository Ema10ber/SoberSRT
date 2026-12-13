using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Windows.Forms;

sealed class FrameMeter {
 readonly object gate=new object();
 readonly Dictionary<string,Queue<double>> chains=new Dictionary<string,Queue<double>>();
 int pidIndex=-1,chainIndex=-1,timeIndex=-1; readonly int pid;
 DateTime updated=DateTime.MinValue; double latest;
 public FrameMeter(int target){pid=target;}
 public void Line(string line){
  if(String.IsNullOrEmpty(line))return;
  string[] c=line.Split(',');
  lock(gate){
   if(line.StartsWith("Application,")){pidIndex=Array.IndexOf(c,"ProcessID");chainIndex=Array.IndexOf(c,"SwapChainAddress");timeIndex=Array.IndexOf(c,"TimeInSeconds");return;}
   if(pidIndex<0||chainIndex<0||timeIndex<0||c.Length<=Math.Max(timeIndex,Math.Max(chainIndex,pidIndex)))return;
   int id; double t; if(!Int32.TryParse(c[pidIndex],out id)||id!=pid||!Double.TryParse(c[timeIndex],NumberStyles.Float,CultureInfo.InvariantCulture,out t))return;
   string key=c[chainIndex]; Queue<double> q;
   if(!chains.TryGetValue(key,out q)){if(chains.Count>=8)chains.Clear();q=new Queue<double>();chains[key]=q;}
   latest=t; q.Enqueue(t);while(q.Count>512||(q.Count>1&&t-q.Peek()>1.0))q.Dequeue();updated=DateTime.UtcNow;
  }
 }
 public double Fps(){lock(gate){if((DateTime.UtcNow-updated).TotalSeconds>3)return 0;double best=0;foreach(var q in chains.Values){if(q.Count<2)continue;double[] a=q.ToArray();if(latest-a[a.Length-1]>1.0)continue;double dt=a[a.Length-1]-a[0];if(dt>0)best=Math.Max(best,(a.Length-1)/dt);}return best;}}
}
sealed class Overlay:Form {
 [DllImport("user32.dll")]static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int cx,int cy,uint flags);
 readonly Process game; Process capture; readonly FrameMeter meter; readonly Timer timer=new Timer();
 readonly Font big=new Font("Consolas",30,FontStyle.Bold),small=new Font("Consolas",10),label=new Font("Consolas",22,FontStyle.Bold);
 string status="Waiting for frames"; double fps; bool stopped;
 protected override bool ShowWithoutActivation {get{return true;}}
 protected override CreateParams CreateParams {get{var p=base.CreateParams;p.ExStyle|=0x08000000|0x80|0x20;return p;}}
 public Overlay(int pid){
  game=Process.GetProcessById(pid);meter=new FrameMeter(pid);
  Text="SoberSRT FPS";FormBorderStyle=FormBorderStyle.None;ShowInTaskbar=false;TopMost=true;BackColor=Color.FromArgb(15,21,30);Opacity=.92;ClientSize=new Size(230,94);DoubleBuffered=true;
  timer.Interval=250;timer.Tick+=Tick;
 }
 protected override void OnShown(EventArgs e){base.OnShown(e);
  string exe=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"telemetry","PresentMon.exe");
  try{
   capture=new Process();capture.StartInfo=new ProcessStartInfo(exe,"--process_id "+game.Id+" --output_stdout --v1_metrics --no_console_stats --no_track_gpu --no_track_input --no_track_display --session_name SoberSRT-"+Process.GetCurrentProcess().Id){UseShellExecute=false,CreateNoWindow=true,RedirectStandardOutput=true,RedirectStandardError=true};
   capture.OutputDataReceived+=(s,a)=>meter.Line(a.Data);
   capture.ErrorDataReceived+=(s,a)=>{if(a.Data!=null&&a.Data.StartsWith("error",StringComparison.OrdinalIgnoreCase)){status="Capture error";try{File.AppendAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"fps-error.log"),a.Data+Environment.NewLine);}catch{}}};
   capture.Start();capture.BeginOutputReadLine();capture.BeginErrorReadLine();
  }catch(Exception ex){status="PresentMon unavailable";File.WriteAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"fps-error.log"),ex.ToString());}
  timer.Start();Tick(this,EventArgs.Empty);
 }
 void Tick(object sender,EventArgs e){
  try{game.Refresh();if(game.HasExited){Close();return;}
   Rectangle b=Screen.FromHandle(game.MainWindowHandle).Bounds;
   SetWindowPos(Handle,new IntPtr(-1),b.Right-Width,b.Top,0,0,0x0011|0x0040);
   fps=meter.Fps();if(capture!=null&&capture.HasExited)status="Capture ended";
   Invalidate();
  }catch{Close();}
 }
 protected override void OnPaint(PaintEventArgs e){base.OnPaint(e);e.Graphics.TextRenderingHint=System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;
  using(var green=new SolidBrush(Color.FromArgb(110,231,207)))using(var amber=new SolidBrush(Color.FromArgb(255,176,0)))using(var white=new SolidBrush(Color.White))using(var muted=new SolidBrush(Color.FromArgb(154,170,193))){
   e.Graphics.DrawString("FPS",label,green,8,7);
   string n=fps>0?fps.ToString("0.0",CultureInfo.InvariantCulture):"--";SizeF size=e.Graphics.MeasureString(n,big);e.Graphics.DrawString(n,big,amber,Width-size.Width-4,0);
   string detail=fps>0?(1000/fps).ToString("0.0",CultureInfo.InvariantCulture)+" ms":status;size=e.Graphics.MeasureString(detail,small);e.Graphics.DrawString(detail,small,white,Width-size.Width-8,47);
   e.Graphics.DrawString("PRESENT / 250 ms",small,muted,70,70);
  }
 }
 protected override void OnFormClosed(FormClosedEventArgs e){if(!stopped){stopped=true;timer.Stop();if(capture!=null){try{if(!capture.HasExited)capture.Kill();capture.Dispose();}catch{}}big.Dispose();small.Dispose();label.Dispose();game.Dispose();}base.OnFormClosed(e);}
 [STAThread]static int Main(string[] args){
  if(args.Length>0&&args[0]=="--test"){
   var m=new FrameMeter(42);m.Line("Application,ProcessID,SwapChainAddress,TimeInSeconds");for(int i=0;i<60;i++)m.Line("game,42,0x1,"+(i/60.0).ToString(CultureInfo.InvariantCulture));
   if(Math.Abs(m.Fps()-60)>.01)return 2;m.Line("broken");m.Line("game,99,0x1,100");return Math.Abs(m.Fps()-60)<.01?0:3;
  }
  int pid;if(args.Length!=1||!Int32.TryParse(args[0],out pid))return 1;
  Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
  try{Application.Run(new Overlay(pid));return 0;}catch(Exception ex){File.WriteAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"fps-error.log"),ex.ToString());return 1;}
 }
}
