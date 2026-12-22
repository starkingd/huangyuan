using System;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Http;
using System.Text;
using System.Threading;
using System.Threading.Tasks;

class Fixture : HttpMessageHandler {
    public string root, fault="";
    public int chunks;
    protected override Task<HttpResponseMessage> SendAsync(HttpRequestMessage req,CancellationToken ct){
        var relative=req.RequestUri.AbsolutePath.TrimStart('/');
        if(fault=="offline")throw new HttpRequestException("offline");
        var data=File.ReadAllBytes(Path.Combine(root,relative));
        if(relative=="latest.json" && fault=="signature"){
            var json=Encoding.UTF8.GetString(data);
            int i=json.IndexOf("\"signature\":\"")+13;
            data[i]=(byte)(data[i]=='a'?'b':'a');
        }
        if(relative.StartsWith("assets/")){
            chunks++;
            if(fault=="bad-part")data[data.Length/2]^=63;
        }
        return Task.FromResult(new HttpResponseMessage(HttpStatusCode.OK){Content=new ByteArrayContent(data)});
    }
}

class TestClientUpdate {
    static void Check(bool ok,string why){if(!ok)throw new Exception(why);}
    static void Reject(Action a){try{a();}catch{return;}throw new Exception("Invalid update accepted");}
    static int Main(string[] args){
        var cache=Path.Combine(Path.GetTempPath(),"elemental-update-test-"+Guid.NewGuid().ToString("N"));
        var fixture=new Fixture{root=args[0]};
        try{
            using(var net=new HttpClient(fixture){BaseAddress=new Uri("https://test.invalid/")}){
                var u=new Updater(net,cache,(s,p)=>{});
                Func<string[]> prepare=()=>u.Prepare(CancellationToken.None).GetAwaiter().GetResult();
                var paths=prepare();
                Check(paths.All(File.Exists) && fixture.chunks>=2,"First install");
                var previous=File.ReadAllBytes(Path.Combine(cache,"installed.json"));
                fixture.chunks=0;prepare();Check(fixture.chunks==0,"Fresh install must not download twice");
                fixture.fault="offline";Reject(()=>prepare());
                fixture.fault="signature";Reject(()=>prepare());
                File.WriteAllText(paths[1],"corrupt cache");
                fixture.fault="bad-part";Reject(()=>prepare());
                Check(previous.SequenceEqual(File.ReadAllBytes(Path.Combine(cache,"installed.json"))),"Failed update activated");
                fixture.fault="";fixture.chunks=0;prepare();
                Check(fixture.chunks==1,"Only the game data should need repair");
                Check(!Directory.EnumerateFiles(cache,"*.tmp*").Any(),"Staging leftovers");
                if(args.Length==2){
                    fixture.root=args[1];fixture.fault="bad-part";
                    Reject(()=>prepare());
                    Check(paths.All(File.Exists) && previous.SequenceEqual(File.ReadAllBytes(Path.Combine(cache,"installed.json"))),"Interrupted release lost last install");
                    fixture.fault="";fixture.chunks=0;
                    var updated=prepare();
                    Check(updated[0]==paths[0] && updated[1]!=paths[1] && fixture.chunks==1,"Upgrade should reuse unchanged engine");
                    fixture.root=args[0];Reject(()=>prepare());
                    Console.WriteLine("Signed upgrade and rollback rejection passed.");
                }
            }
            Console.WriteLine("Updater passed: cold/warm start, offline, bad signature, bad download, repair.");return 0;
        }finally{if(Directory.Exists(cache))Directory.Delete(cache,true);}
    }
}
