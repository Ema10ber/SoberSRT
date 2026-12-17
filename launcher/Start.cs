using System;
using System.IO;
using System.Diagnostics;
using System.Windows.Forms;
using System.Drawing;
using System.Threading.Tasks;
using System.Linq;
using System.Security.Cryptography;
using System.Reflection;
[assembly: AssemblyTitle("SoberSRT")]
[assembly: AssemblyVersion("1.1.0.0")]
[assembly: AssemblyProduct("SoberSRT")]
[assembly: AssemblyCompany("Ema10ber")]
[assembly: AssemblyFileVersion("1.1.0.0")]
[assembly: AssemblyInformationalVersion("1.1.0")]
class Start {
 static string root=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"app");
 static string path(string relative){return Path.Combine(root,relative);}
 static bool verified(string manifest) {
  foreach(string entry in File.ReadAllLines(path(manifest))) {
   if(String.IsNullOrWhiteSpace(entry)) continue;
   string file=path(entry.Substring(66));
   if(!File.Exists(file))return false;
   using(var sha=SHA256.Create())using(var stream=File.OpenRead(file))
    if(BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","")!=entry.Substring(0,64)) return false;
  }
  return true;
 }
 static int run(string script,string args) {
  var psi=new ProcessStartInfo(Path.Combine(Environment.SystemDirectory,@"WindowsPowerShell\v1.0\powershell.exe"),
   "-NoProfile -NonInteractive -STA -ExecutionPolicy Bypass -File \""+path(script)+"\" "+args);
  psi.EnvironmentVariables["PSModulePath"]=Path.Combine(Environment.SystemDirectory,@"WindowsPowerShell\v1.0\Modules");psi.UseShellExecute=false;psi.WorkingDirectory=root;psi.CreateNoWindow=true;
  psi.RedirectStandardError=true;psi.RedirectStandardOutput=true;
  using(var p=Process.Start(psi)){
   p.OutputDataReceived+=(s,e)=>{};p.BeginOutputReadLine();
   string errors=p.StandardError.ReadToEnd();p.WaitForExit();
   if(p.ExitCode!=0)throw new Exception(errors.Length>0?errors:"Failed to start "+script);
   return p.ExitCode;
  }
 }
 [STAThread] static int Main(string[] args){
  bool test=args.Contains("--check");
  Application.EnableVisualStyles();
  try{
   if(!verified("core.sha256"))throw new Exception("Incomplete or changed files. Extract the entire ZIP into a new writable folder.");
   if(!verified("graphics.sha256")){
    using(var form=new Form()){
     form.Text="SoberSRT  |  First launch";form.ClientSize=new Size(500,132);
     form.StartPosition=FormStartPosition.CenterScreen;form.FormBorderStyle=FormBorderStyle.FixedDialog;form.ControlBox=false;
     form.BackColor=Color.FromArgb(15,21,30);form.ForeColor=Color.White;
     form.Controls.Add(new Label{Left=22,Top=18,Width=460,Height=62,Font=new Font("Segoe UI",11),Text="Downloading and verifying graphics components…\r\nDirectX  ·  DLSS  ·  Streamline  ·  SDL3"});
     form.Controls.Add(new ProgressBar{Left=24,Top=91,Width=450,Height=10,Style=ProgressBarStyle.Marquee});
     Exception failure=null;
     form.Shown+=async (sender,e)=>{try{await Task.Run(()=>run("scripts\\Setup.ps1",""));}catch(Exception ex){failure=ex;}finally{form.Close();}};
     form.ShowDialog();if(failure!=null)throw failure;
    }
    if(!verified("graphics.sha256"))throw new Exception("Graphics files could not be verified. Check your connection and restart SoberSRT.");
   }
   return run("Launcher.ps1",test?"-CheckOnly":"");
  }catch(Exception e){
   try{File.WriteAllText(path("startup-error.log"),e.ToString());}catch{}
   if(!test)MessageBox.Show(e.Message.Substring(0,Math.Min(700,e.Message.Length)),"SoberSRT",MessageBoxButtons.OK,MessageBoxIcon.Error);
   return 1;
  }
 }
}

