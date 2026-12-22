using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Net.Http;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;

public sealed class Package {
    public string sha256 {get;set;}
    public long bytes {get;set;}
    public long compressedBytes {get;set;}
}
public sealed class Release {
    public string channel {get;set;}
    public long revision {get;set;}
    public string version {get;set;}
    public Package engine {get;set;}
    public Package game {get;set;}
}
public sealed class Envelope {
    public string payload {get;set;}
    public string signature {get;set;}
}

public sealed class Updater {
    const int Part = 8*1024*1024;
    readonly HttpClient net;
    readonly string dir;
    readonly Action<string,int> progress;
    public Updater(HttpClient client,string cache,Action<string,int> report) {
        net=client;dir=cache;progress=report;
    }
    static string Digest(string path) {
        using(var sha=SHA256.Create())using(var f=File.OpenRead(path))
            return BitConverter.ToString(sha.ComputeHash(f)).Replace("-","").ToLowerInvariant();
    }
    static void Check(bool ok) {if(!ok)throw new InvalidDataException("更新文件校验失败，未启动游戏。");}
    static void CheckFile(Package p) {
        Check(p!=null && Regex.IsMatch(p.sha256??"", @"\A[a-f0-9]{64}\z") &&
            p.bytes>0 && p.bytes<=512L*1024*1024 && p.compressedBytes>0 && p.compressedBytes<=256L*1024*1024);
    }
    public static Release Verify(byte[] manifest) {
        Check(manifest.Length<=16384);
        var json=new JavaScriptSerializer();
        var e=json.Deserialize<Envelope>(Encoding.UTF8.GetString(manifest));
        var body=Convert.FromBase64String(e.payload);
        using(var rsa=new RSACryptoServiceProvider(new CspParameters(24)))
        using(var resource=typeof(Updater).Assembly.GetManifestResourceStream("release-key"))
        using(var text=new StreamReader(resource)) {
            rsa.PersistKeyInCsp=false;
            rsa.FromXmlString(text.ReadToEnd());
            Check(rsa.VerifyData(body,"SHA256",Convert.FromBase64String(e.signature)));
        }
        var r=json.Deserialize<Release>(Encoding.UTF8.GetString(body));
        Check(r!=null && r.revision>0 && Regex.IsMatch(r.version??"", @"\A[0-9.]{1,28}\z"));
#if HUANGYUAN_3D
        Check(r.channel=="huangyuan-3d");
#else
        Check(String.IsNullOrEmpty(r.channel));
#endif
        CheckFile(r.engine);CheckFile(r.game);
        return r;
    }
    async Task<byte[]> Read(string path,int limit,CancellationToken ct,int seconds=90) {
        using(var timeout=CancellationTokenSource.CreateLinkedTokenSource(ct)){
            timeout.CancelAfter(TimeSpan.FromSeconds(seconds));
            using(var r=await net.GetAsync(path,HttpCompletionOption.ResponseHeadersRead,timeout.Token).ConfigureAwait(false)){
                r.EnsureSuccessStatusCode();
                Check((r.Content.Headers.ContentLength??0)<=limit);
                using(var stream=await r.Content.ReadAsStreamAsync().ConfigureAwait(false))
                using(var mem=new MemoryStream()){
                    var buf=new byte[65536];
                    int n;
                    while((n=await stream.ReadAsync(buf,0,buf.Length,timeout.Token).ConfigureAwait(false))>0){
                        Check(mem.Length+n<=limit);mem.Write(buf,0,n);
                    }
                    return mem.ToArray();
                }
            }
        }
    }
    async Task<string> Install(Package p,string label,string ext,CancellationToken ct,bool offline=false) {
        var dest=Path.Combine(dir,p.sha256+ext);
        if(File.Exists(dest) && new FileInfo(dest).Length==p.bytes && Digest(dest)==p.sha256)return dest;
        Check(!offline);
        string tmp=Path.Combine(dir,Guid.NewGuid().ToString("N")+".tmp"),zip=tmp+".gz";
        try {
            using(var w=new FileStream(zip,FileMode.CreateNew,FileAccess.Write,FileShare.None)){
                for(int i=0;w.Length<p.compressedBytes;i++){
                    int len=(int)Math.Min(Part,p.compressedBytes-w.Length);
                    progress("正在更新"+label+"  "+(w.Length/1048576)+" / "+((p.compressedBytes+1048575)/1048576)+" MB",(int)(100*w.Length/p.compressedBytes));
                    byte[] data=await Read("assets/"+p.sha256+"-"+i+".bin",len,ct).ConfigureAwait(false);
                    Check(data.Length==len);w.Write(data,0,len);
                }
            }
            progress("正在校验"+label,100);
            using(var f=File.OpenRead(zip))using(var z=new GZipStream(f,CompressionMode.Decompress))
            using(var w=new FileStream(tmp,FileMode.CreateNew,FileAccess.Write,FileShare.None)){
                var buf=new byte[65536];int n;
                while((n=z.Read(buf,0,buf.Length))>0){
                    ct.ThrowIfCancellationRequested();Check(w.Length+n<=p.bytes);w.Write(buf,0,n);
                }
                Check(w.Length==p.bytes);
            }
            Check(Digest(tmp)==p.sha256);
            if(File.Exists(dest))File.Replace(tmp,dest,null);else File.Move(tmp,dest);
            return dest;
        }finally{File.Delete(tmp);File.Delete(zip);}
    }
    public async Task<string[]> Prepare(CancellationToken ct,bool allowCached=false) {
        Directory.CreateDirectory(dir);
        using(var guard=new FileStream(Path.Combine(dir,"update.lock"),FileMode.OpenOrCreate,FileAccess.Write,FileShare.None)){
            var committed=Path.Combine(dir,"installed.json");
            var previous=File.Exists(committed)?Verify(File.ReadAllBytes(committed)):null;
            try {
                progress("正在检查云端版本…",0);
                var raw=await Read("latest.json?check="+DateTime.UtcNow.Ticks,16384,ct,allowCached && previous!=null?8:90).ConfigureAwait(false);
                var r=Verify(raw);
                if(previous!=null)Check(r.revision>=previous.revision);
                var engine=await Install(r.engine,"游戏引擎",".exe",ct).ConfigureAwait(false);
                var game=await Install(r.game,"游戏内容",".pck",ct).ConfigureAwait(false);
                if(previous==null || previous.revision!=r.revision){
                    var tmp=committed+".new";
                    File.WriteAllBytes(tmp,raw);
                    if(File.Exists(committed))File.Replace(tmp,committed,null);else File.Move(tmp,committed);
                }
                progress("版本 "+r.version+" 已就绪",100);
                return new[]{engine,game};
            }catch(Exception){
                if(!allowCached || previous==null || ct.IsCancellationRequested)throw;
            }
            // Never run a partial download. Recheck both files against the last signed release.
            progress("更新未完成，正在校验本地版本 "+previous.version,0);
            var cachedEngine=await Install(previous.engine,"游戏引擎",".exe",ct,true).ConfigureAwait(false);
            var cachedGame=await Install(previous.game,"游戏内容",".pck",ct,true).ConfigureAwait(false);
            return new[]{cachedEngine,cachedGame};
        }
    }
}

static class Client {
#if HUANGYUAN_3D
    const string Origin="https://huangyuan-3d-67026365.pages.dev/";
    const string Product="荒原 3D";
    const string Folder="Huangyuan3D";
    const bool AllowCached=true;
    static int SecondaryScreen(Screen[] screens) {
        return Array.FindIndex(screens, screen => !screen.Primary);
    }
#else
    const string Origin="https://wuxing-client-67026365.pages.dev/";
    const string Product="五行边境";
    const string Folder="ElementalExpanseClient";
    const bool AllowCached=false;
#endif
    static readonly string Cache=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),Folder,"releases");
    [STAThread] static int Main(string[] args) {
        ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
        using(var http=new HttpClient(new HttpClientHandler{AllowAutoRedirect=false,AutomaticDecompression=DecompressionMethods.GZip|DecompressionMethods.Deflate})){
            http.BaseAddress=new Uri(Origin);
            if(args.Length==1 && args[0]=="--prepare"){
                try{new Updater(http,Cache,(s,p)=>{}).Prepare(CancellationToken.None).GetAwaiter().GetResult();return 0;}
                catch(Exception e){Console.Error.WriteLine(e.Message);return 1;}
            }
            Application.EnableVisualStyles();
            using(var cts=new CancellationTokenSource())
            using(var f=new Form{Text=Product+" · 启动器",ClientSize=new Size(422,147),StartPosition=FormStartPosition.CenterScreen,FormBorderStyle=FormBorderStyle.FixedDialog,MaximizeBox=false}){
#if HUANGYUAN_3D
                var screens=Screen.AllScreens;
                int target=SecondaryScreen(screens);
                if(target>=0){
                    var area=screens[target].WorkingArea;
                    f.StartPosition=FormStartPosition.Manual;
                    f.Location=new Point(area.Left+(area.Width-f.Width)/2,area.Top+(area.Height-f.Height)/2);
                }
#endif
                var status=new Label{Text="正在检查云端版本…",Location=new Point(20,18),Size=new Size(385,44)};
                var bar=new ProgressBar{Location=new Point(20,68),Size=new Size(382,12)};
                var retry=new Button{Text="重试",Location=new Point(322,100),Visible=false};
                f.Controls.AddRange(new Control[]{status,bar,retry});
                Action<string,int> report=(s,p)=>{if(!f.IsDisposed && f.IsHandleCreated)f.BeginInvoke((Action)(()=>{status.Text=s;bar.Value=p;}));};
                Func<Task> run=async ()=>{
                    retry.Visible=false;
                    try {
                        var files=await Task.Run(()=>new Updater(http,Cache,report).Prepare(cts.Token,AllowCached));
                        cts.Token.ThrowIfCancellationRequested();
                        string options="--main-pack \""+files[1]+"\"";
#if HUANGYUAN_3D
                        int screen=SecondaryScreen(Screen.AllScreens);
                        if(screen>=0)options+=" --screen "+screen;
#endif
                        Process.Start(new ProcessStartInfo(files[0],options){UseShellExecute=false,WorkingDirectory=Cache});
                        f.Close();
                    }catch(Exception ex){
                        if(cts.IsCancellationRequested || f.IsDisposed)return;
                        status.Text=ex is InvalidDataException?ex.Message:"未能完成更新。请检查网络、磁盘空间或其他启动器，再重试。";
                        retry.Visible=true;
                    }
                };
                f.Shown+=async(s,e)=>await run();retry.Click+=async(s,e)=>await run();
                f.FormClosing+=(s,e)=>cts.Cancel();Application.Run(f);
            }
        }
        return 0;
    }
}
