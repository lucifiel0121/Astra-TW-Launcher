[CmdletBinding()]
param([string]$ModelPath,[switch]$Vision,[switch]$NoBrowser,
 [ValidateRange(1536,4096)][int]$ReserveMiB=2048,
 [ValidateRange(15,86400)][int]$IdleSeconds=300)
$ErrorActionPreference='Stop'
$inputModel=$ModelPath
. "$PSScriptRoot\Astra.ps1" -LibraryOnly -ModelPath $inputModel
Add-Type -AssemblyName System.Windows.Forms
[void][IO.Directory]::CreateDirectory($root)
function Get-FreePort {
    $probe=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
    $probe.Start()
    try {return $probe.LocalEndpoint.Port} finally {$probe.Stop()}
}
function Get-FreeGPU {
    $sample=@(& nvidia-smi.exe --query-gpu=memory.free --format=csv,noheader,nounits)
    if ($LASTEXITCODE -or $sample.Count -ne 1 -or $sample[0] -notmatch '^\s*\d+\s*$') {throw 'Need one NVIDIA GPU / 需要單張 NVIDIA 顯卡'}
    return [int]$sample[0]
}
function Get-FreeRAM {return [int]((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)}
function Get-Plan([int]$available) {
    foreach ($size in 1536,1024,512) {
        if ($available -ge (7168+$size+$ReserveMiB)) {return $size}
    }
    if ($available -ge (5888+$ReserveMiB)) {return 256}
    return 0
}
function Stop-Worker {
    if ($script:engine -and !$script:engine.HasExited) {
        $script:engine.Kill()
        $script:engine.WaitForExit()
    }
    $script:engine=$null
}
function Start-Worker([int]$ceiling=1536) {
    $ready=$false
    foreach ($size in 1536,1024,512,256) {
        if ($size -gt $ceiling -or $size -gt (Get-Plan (Get-FreeGPU))) {continue}
        if ((Get-FreeRAM) -lt 40960) {throw 'Need 40 GiB available RAM / 可用 RAM 低於 40 GiB'}
        $micro=if ($size -eq 256) {8192} else {17408}
        $cache=[math]::Max(512,$size)
        $port=Get-FreePort
        $script:backend="http://127.0.0.1:$port"
        $log=Join-Path $root "live-$port.log"
        $opts=@('-m',('"'+$model+'"'),'--alias','Astra-TW-v2','--host','127.0.0.1','--port',$port,'--cors-origins',$public,'-c',17408,'-np',1,'-ngl',99,'--n-cpu-moe',40,'-ot','per_layer_token_embd=CPU','--jinja','-t',8,'--reasoning','off','--load-mode','none','--moe-cache-mib',$cache,'-b',17408,'-ub',$micro)
        if ($Vision) {$opts+=@('--mmproj',('"'+$projector+'"'),'--no-mmproj-offload')}
        Write-Host "載入 / Loading: cache $cache MiB, microbatch $micro"
        $script:engine=Start-Process -FilePath $server -WorkingDirectory $bin -ArgumentList $opts -PassThru -WindowStyle Hidden -RedirectStandardError $log -RedirectStandardOutput (Join-Path $root "live-$port.stdout.log")
        for ($i=0;$i -lt 300;$i++) {
            if ($script:engine.HasExited) {break}
            try {
                $r=[Net.HttpWebRequest]::Create("$script:backend/health")
                $r.Proxy=$null
                $r.Timeout=1500
                $r.AllowAutoRedirect=$false
                $res=$r.GetResponse()
                $ready=($res.StatusCode -eq 200)
                $res.Close()
                if ($ready) {break}
            } catch [Net.WebException] {if ($_.Exception.Response) {$_.Exception.Response.Close()}}
            Start-Sleep -Milliseconds 900
        }
        if ($ready -and !$script:engine.HasExited) {
            $script:level=$size
            $script:lastChange=[datetime]::UtcNow
            $script:hits=0
            $script:up=0
            Write-Host "就緒 / Ready: $public"
            return
        }
        Stop-Worker
        if (![regex]::IsMatch([IO.File]::ReadAllText($log),'(?i)cuda.*out of memory|cudaMalloc.*failed|failed to allocate.*CUDA|CUDA.*failed to allocate')) {throw "Server failed / 啟動失敗 $log"}
        Start-Sleep -Seconds 2
    }
    throw 'Insufficient free VRAM / 可用顯存不足'
}
function Update-IdleWorker {
    if (!$script:engine) {return}
    if ($script:engine.HasExited) {Stop-Worker;return}
    $now=[datetime]::UtcNow
    if (($now-$script:lastRequest).TotalSeconds -ge $IdleSeconds) {
        Stop-Worker
        Write-Host '閒置，已釋放模型 / Idle, model unloaded'
        return
    }
    if (($now-$script:lastChange).TotalSeconds -lt 20) {return}
    $free=Get-FreeGPU
    if ($free -lt ($ReserveMiB-256)) {$script:hits++} else {$script:hits=0}
    if ($free -gt ($ReserveMiB+1152) -and $script:level -lt 1536) {$script:up++} else {$script:up=0}
    if ($script:hits -ge 3) {
        $next=$script:level-1
        Stop-Worker
        Write-Host '顯存壓力，降低配置 / VRAM pressure, stepping down'
        if ($next -ge 256) {Start-Sleep -Seconds 2;Start-Worker $next}
    } elseif ($script:up -ge 10 -and ($now-$script:lastChange).TotalSeconds -gt 60 -and ($now-$script:lastRequest).TotalSeconds -lt ($IdleSeconds-30)) {
        $next=if ($script:level -eq 256) {512} else {$script:level+512}
        Stop-Worker
        Start-Sleep -Seconds 2
        Start-Worker $next
    }
}

function Send-LocalRequest($ctx) {
    $req=$ctx.Request
    $resp=$ctx.Response
    $reply=$null
    try {
        if ($req.UserHostName -ne $public.Substring(7) -or ($req.Headers['Origin'] -and $req.Headers['Origin'] -ne $public) -or $req.Headers['Sec-Fetch-Site'] -eq 'cross-site') {$resp.StatusCode=403;return}
        if ($req.HttpMethod -notin 'GET','HEAD','POST') {$resp.StatusCode=405;return}
        if ($req.ContentLength64 -gt 32MB -or ($req.HasEntityBody -and $req.ContentLength64 -lt 0)) {$resp.StatusCode=413;return}
        if (!$script:engine -or $script:engine.HasExited) {Start-Worker}
        $target=[uri]($script:backend+$req.Url.PathAndQuery)
        if ($target.GetLeftPart([UriPartial]::Authority) -ne $script:backend) {throw 'Invalid target'}
        $r=[Net.HttpWebRequest]::Create($target)
        $r.Method=$req.HttpMethod
        $r.Proxy=$null
        $r.AllowAutoRedirect=$false
        $r.AutomaticDecompression=[Net.DecompressionMethods]::GZip
        $r.Timeout=600000
        $r.ReadWriteTimeout=600000
        $r.Headers['Authorization']="Bearer $env:LLAMA_API_KEY"
        $r.Accept=$req.Headers['Accept']
        if ($req.HasEntityBody) {
            $r.ContentType=$req.ContentType
            $r.ContentLength=$req.ContentLength64
            $stream=$r.GetRequestStream()
            try {$req.InputStream.CopyTo($stream)} finally {$stream.Dispose()}
        }
        try {$reply=$r.GetResponse()} catch [Net.WebException] {if (!$_.Exception.Response) {throw};$reply=$_.Exception.Response}
        $resp.StatusCode=[int]$reply.StatusCode
        $resp.ContentType=$reply.ContentType
        $resp.Headers['Cache-Control']='no-store'
        if ($req.HttpMethod -ne 'HEAD' -and $resp.StatusCode -notin 204,304) {
            if ($reply.ContentLength -ge 0) {$resp.ContentLength64=$reply.ContentLength} else {$resp.SendChunked=$true}
            $reply.GetResponseStream().CopyTo($resp.OutputStream)
        }
    } catch {
        Write-Warning $_.Exception.Message
        try {$resp.StatusCode=503} catch {}
    } finally {
        if ($reply) {$reply.Dispose()}
        try {$resp.Close()} catch {}
        $script:lastRequest=[datetime]::UtcNow
    }
}
$front=[Net.HttpListener]::new()
try {
    if (!(Get-Plan (Get-FreeGPU)) -or (Get-FreeRAM) -lt 40960) {throw 'Close other models first / 請先關閉其他模型'}
    $model=Find-AstraModel
    Install-AstraEngine
    if ($Vision) {
        $hash='1CC9C43B7D4EAA61D72849CD96EA6C9D3728DDAF4B021EF5CB5A0AFE010E013C'
        [void][IO.Directory]::CreateDirectory((Join-Path $root 'vision'))
        $projector=Get-VerifiedAsset 'https://huggingface.co/ukisai/Swift-Qwen4-35B-A3B-GGUF/resolve/660ec6cb76afef682697c24d03c331ee2d9c0d05/mmproj-BF16.gguf' 'vision\mmproj-BF16.gguf' $hash
    }
    foreach ($key in [Environment]::GetEnvironmentVariables().Keys) {
        if ($key -match '^LLAMA_') {[Environment]::SetEnvironmentVariable($key,$null,'Process')}
    }
    $env:LLAMA_API_KEY=[guid]::NewGuid().ToString('N')
    $public="http://127.0.0.1:$(Get-FreePort)"
    $front.Prefixes.Add("$public/")
    $front.Start()
    Start-Worker
    $script:lastRequest=[datetime]::UtcNow
    if (!$NoBrowser) {Start-Process $public}
    Write-Host '按 Enter 停止 / Press Enter to stop'
    $pending=$front.GetContextAsync()
    while ($true) {
        if ($NoBrowser -and (Test-Path -LiteralPath (Join-Path $root "stop-$($PID).tmp"))) {break}
        if (![Console]::IsInputRedirected -and [Console]::KeyAvailable -and [Console]::ReadKey($true).Key -eq 'Enter') {break}
        if ($pending.Wait(3000)) {
            Send-LocalRequest $pending.Result
            $pending=$front.GetContextAsync()
        } else {
            try {Update-IdleWorker} catch {Write-Warning $_.Exception.Message}
        }
    }
} catch {Write-Host $_.Exception.Message -ForegroundColor Red;exit 1}
finally {Stop-Worker;$front.Close()}
