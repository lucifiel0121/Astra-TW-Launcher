[CmdletBinding()]
param([string]$ModelPath,[ValidateSet('Claude','Browser')][string]$Client,
    [ValidateSet('Long','JSON','Balanced','Lite','FastJSON')][string]$Preset,[switch]$Check,[switch]$LibraryOnly)
$ErrorActionPreference='Stop'
$root=Join-Path $env:LOCALAPPDATA 'AstraTW-Launcher'
$bin=Join-Path $root 'b13385'
$server=Join-Path $bin 'llama-server.exe'
$name='Astra-TW-v2-Q4_K_M.gguf'
$engine=$null

function Get-AstraHash([string]$Path) {
    $hasher=[Security.Cryptography.SHA256]::Create()
    $file=[IO.File]::OpenRead($Path)
    try {return [BitConverter]::ToString($hasher.ComputeHash($file)).Replace('-','')}
    finally {$file.Dispose(); $hasher.Dispose()}
}
function Get-VerifiedAsset($Url,$FileName,$Expected) {
    $path=Join-Path $root $FileName
    if ((Test-Path -LiteralPath $path) -and (Get-AstraHash $path) -eq $Expected) {return $path}
    $tmp=Join-Path $root ($FileName+'.partial')
    Write-Host "下載並核對 / Downloading and verifying $FileName"
    & "$env:SystemRoot\System32\curl.exe" -q --fail --location --proto '=https' --proto-redir '=https' --retry 2 --continue-at - --progress-bar --output $tmp $Url
    if ($LASTEXITCODE -ne 0) {throw '下載失敗。請確認網路後重試。 / Download failed. Check your connection and retry.'}
    if ((Get-AstraHash $tmp) -ne $Expected) {Remove-Item -LiteralPath $tmp; throw 'SHA-256 驗證失敗，停止安裝。 / SHA-256 mismatch. Installation stopped.'}
    Move-Item -LiteralPath $tmp -Destination $path -Force
    return $path
}

function Install-AstraEngine {
    if (Test-Path -LiteralPath $server) {return}
    $base='https://github.com/ggml-org/llama.cpp/releases/download/b13385/'
    $first='llama-b13385-bin-win-cuda-12.4-x64.zip'
    $second='cudart-llama-bin-win-cuda-12.4-x64.zip'
    Write-Host '首次從 llama.cpp 官方 GitHub 下載約 782 MB。 / First run downloads about 782 MB from the official llama.cpp GitHub repository.'
    $a=Get-VerifiedAsset ($base+$first) $first 'F2CF227A24A7664F54CF96E8919499819A1B34DECCE31D54C074979702F567B7'
    $b=Get-VerifiedAsset ($base+$second) $second '8C79A9B226DE4B3CACFD1F83D24F962D0773BE79F1E7B75C6AF4DED7E32AE1D6'
    $stage=Join-Path $root ([guid]::NewGuid().ToString())
    Expand-Archive -LiteralPath $a -DestinationPath $stage
    Expand-Archive -LiteralPath $b -DestinationPath $stage -Force
    if (!(Test-Path -LiteralPath (Join-Path $stage 'llama-server.exe'))) {throw '引擎內容不完整 / Incomplete engine package.'}
    Move-Item -LiteralPath $stage -Destination $bin
}

function Get-AstraTemplate {
    $src=Get-VerifiedAsset 'https://huggingface.co/OS-Software/Swift-Qwen4-35B-A3B-Uncensored-Heretic/resolve/957ef262b83d3512d6b193741c1046c667105d21/tokenizer-compat/chat_template.jinja' 'original.jinja' '33D8FE1CBC49B3320AF4AFE54B00B9CB14DBF26745E2284FA601BBF46EB958E0'
    $text=[IO.File]::ReadAllText($src).Replace("enable_thinking = enable_thinking | default(none)","enable_thinking = false").Replace("reasoning_effort = reasoning_effort | default(none)","reasoning_effort = 'off'")
    $dst=Join-Path $root 'ClaudeCode-Astra.jinja'
    [IO.File]::WriteAllText($dst,$text,[Text.UTF8Encoding]::new($false))
    return $dst
}

function Find-AstraModel {
    $saved=Join-Path $root 'model.txt'
    $previous=if (Test-Path -LiteralPath $saved) {[IO.File]::ReadAllText($saved)}
    $file=$ModelPath
    if (!$file) {
        foreach ($candidate in @((Join-Path $PSScriptRoot $name),$previous,(Join-Path $env:USERPROFILE "Downloads\$name"))) {
            if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {$file=$candidate;break}
        }
    }
    if (!$file) {
        $dialog=New-Object System.Windows.Forms.OpenFileDialog
        $dialog.Title='選擇 Astra TW v2 Q4_K_M 模型 / Select the Astra TW v2 Q4_K_M model'
        $dialog.Filter='GGUF|*.gguf'
        $dialog.RestoreDirectory=$true
        if ($dialog.ShowDialog() -ne 'OK') {throw '已取消選檔 / File selection cancelled.'}
        $file=$dialog.FileName
    }
    $item=Get-Item -LiteralPath $file
    if ($item.Length -ne 36078207520) {throw "大小不符，請重新下載 $name / Size mismatch. Download the complete file."}
    $stamp="$($item.FullName)|$($item.LastWriteTimeUtc.Ticks)"
    $mark=Join-Path $root 'verified.txt'
    if (!(Test-Path -LiteralPath $mark) -or [IO.File]::ReadAllText($mark) -ne $stamp) {
        Write-Host '首次驗證 36.08 GB 模型，可能要等幾分鐘。 / Verifying the 36.08 GB model. This can take several minutes.'
        if ((Get-AstraHash $item.FullName) -ne 'F3CECC12C6A8F2DCA60B99E12F731FFAC33EEA9708FF6986A9193ABC8C9AE261') {throw '模型 SHA-256 不符，請重新下載正確版本。 / Model SHA-256 mismatch. Download the correct GGUF again.'}
        [IO.File]::WriteAllText($mark,$stamp)
    }
    [IO.File]::WriteAllText($saved,$item.FullName)
    return $item.FullName
}

if ($LibraryOnly) {return}
try {
    Add-Type -AssemblyName System.Windows.Forms
    [void][IO.Directory]::CreateDirectory($root)
    Write-Host 'Astra TW v2 | Launcher v1.2.0 | Windows x64 · NVIDIA'
    if (!$Client) {
        $choice=Read-Host '1 Claude Code 本機版（預設）  2 瀏覽器聊天 / 1 Local Claude Code (default)  2 Browser chat'
        if ($choice -notin @('','1','2')) {throw '請選 1 或 2 / Choose 1 or 2.'}
        $Client=if ($choice -eq '2') {'Browser'} else {'Claude'}
    }
    if (!$Preset) {
        Write-Host '1 長文件（原預設）  2 JSON（原設定） / 1 Long documents (default)  2 JSON'
        Write-Host '3 長文平衡（推薦）  4 長文省顯存  5 JSON 加速（實驗，全機曾用 11.25 GiB） / 3 Balanced (recommended)  4 Low VRAM  5 Fast JSON (experimental, 11.25 GiB observed)'
        $choice=Read-Host '請選 1 至 5，直接按 Enter 選 1 / Choose 1 to 5. Enter selects 1'
        if ($choice -eq '') {$choice='1'}
        if ($choice -notmatch '^[1-5]$') {throw '請選 1 至 5 / Choose 1 to 5.'}
        $Preset=@('Long','JSON','Balanced','Lite','FastJSON')[([int]$choice - 1)]
    }
    if ($Client -eq 'Claude') {
        $cli=(Get-Command claude.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
        if (!$cli) {$cli=Join-Path $env:USERPROFILE '.local\bin\claude.exe'}
        if (!(Test-Path -LiteralPath $cli)) {throw '找不到 claude.exe，請安裝官方 Claude Code 或選 2 用瀏覽器。 / Claude Code missing. Install the native CLI or choose 2 for browser chat. https://code.claude.com/docs/en/setup'}
        $project=Join-Path $root 'Projects'
        [void][IO.Directory]::CreateDirectory($project)
        if (!$Check) {
            $dlg=New-Object System.Windows.Forms.FolderBrowserDialog
            $dlg.Description='選擇允許 Claude Code 使用的工作資料夾。建議先用空白資料夾。 / Select a Claude Code workspace. Start with an empty folder.'
            $dlg.SelectedPath=$project
            if ($dlg.ShowDialog() -ne 'OK') {throw '已取消選擇工作資料夾 / Workspace selection cancelled.'}
            $project=$dlg.SelectedPath
        }
    }
    $model=Find-AstraModel
    Install-AstraEngine
    $listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
    $listener.Start()
    $port=$listener.LocalEndpoint.Port
    $listener.Stop()
    $url="http://127.0.0.1:$port"
    $opts=@('-m',('"'+$model+'"'),'--alias','Astra-TW-v2','--host','127.0.0.1','--port',$port,'--cors-origins','localhost','-c',17408,'-np',1,'-ngl',99,'--n-cpu-moe',40,'-ot','per_layer_token_embd=CPU','--jinja','-t',8,'--reasoning','off','--load-mode','none')
    Write-Host "Preset: $Preset"
    switch ($Preset) {
        'Long'     {$opts+=@('--moe-cache-mib',3072,'-b',8192,'-ub',8192)}
        'JSON'     {$opts+=@('--moe-cache-mib',5120,'-b',2048,'-ub',512,'--spec-type','draft-mtp','--spec-draft-n-max',3)}
        'Balanced' {$opts+=@('--moe-cache-mib',1536,'-b',17408,'-ub',17408)}
        'Lite'     {$opts+=@('--moe-cache-mib',512,'-b',17408,'-ub',17408)}
        'FastJSON' {$opts+=@('--moe-cache-mib',7168,'-b',2048,'-ub',128,'--spec-type','draft-mtp','--spec-draft-n-max',6)}
    }
    foreach ($key in [Environment]::GetEnvironmentVariables().Keys) {
        if ($key -match '^(LLAMA_|ANTHROPIC_|CLAUDE_CODE_USE_|CLAUDE_CODE_OAUTH_TOKEN$)') {[Environment]::SetEnvironmentVariable($key,$null,'Process')}
    }
    if ($Client -eq 'Claude') {
        $template=Get-AstraTemplate
        $opts+=@('--chat-template-file',('"'+$template+'"'))
        $env:LLAMA_API_KEY=[guid]::NewGuid().ToString('N')
    }
    Write-Host '正在載入模型，請保持此視窗開啟。 / Loading model. Keep this window open.'
    $log=Join-Path $root 'server.log'
    $engine=Start-Process -FilePath $server -WorkingDirectory $bin -ArgumentList $opts -PassThru -WindowStyle Hidden -RedirectStandardError $log -RedirectStandardOutput (Join-Path $root 'stdout.log')
    $ready=$false
    for ($i=0;$i -lt 300;$i++) {
        if ($engine.HasExited) {throw "啟動失敗，請檢查顯存、驅動和日誌 / Startup failed. Check VRAM, driver and log: $log"}
        try {
            $req=[Net.HttpWebRequest]::Create("$url/health")
            $req.Proxy=$null
            $req.Timeout=1500
            $req.AllowAutoRedirect=$false
            $res=$req.GetResponse()
            $ready=($res.StatusCode -eq 200)
            $res.Close()
            if ($ready) {break}
        } catch [Net.WebException] {if ($_.Exception.Response) {$_.Exception.Response.Close()}}
        Start-Sleep -Seconds 1
    }
    if (!$ready -or $engine.HasExited) {throw "模型尚未就緒，請查看日誌 / Server not ready. Check the log: $log"}
    Write-Host "本機服務 / Local server $url"
    if ($Client -eq 'Browser') {
        if (!$Check) {Start-Process $url; [void](Read-Host '按 Enter 關閉模型 / Press Enter to stop the model')}
    } else {
        $env:ANTHROPIC_BASE_URL=$url
        $env:NO_PROXY='localhost,127.0.0.1'
        $env:ANTHROPIC_API_KEY=$env:LLAMA_API_KEY
        $env:ANTHROPIC_AUTH_TOKEN=$env:LLAMA_API_KEY
        $env:CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC='1'
        $env:CLAUDE_CODE_MAX_OUTPUT_TOKENS='8192'
        $env:ANTHROPIC_DEFAULT_HAIKU_MODEL='Astra-TW-v2'
        $env:ANTHROPIC_DEFAULT_SONNET_MODEL='Astra-TW-v2'
        $env:ANTHROPIC_DEFAULT_OPUS_MODEL='Astra-TW-v2'
        $flags=@('--bare','--strict-mcp-config','--model','Astra-TW-v2')
        if ($Check) {$flags+=@('--tools','Read','--allowedTools','Read','--no-session-persistence','-p','Answer 12 times 7 with digits only.')}
        Push-Location -LiteralPath $project
        try { & $cli @flags; if ($LASTEXITCODE -ne 0) {throw 'Claude Code 未正常結束 / Claude Code exited with an error.'} } finally {Pop-Location}
    }
} catch {Write-Host $_.Exception.Message -ForegroundColor Red; exit 1}
finally {if ($engine -and !$engine.HasExited) {$engine.Kill(); $engine.WaitForExit()}}
