$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$repoRoot = Split-Path -Parent $PSScriptRoot
$w1 = Get-Content -LiteralPath "$PSScriptRoot\chars_wave1_20.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$w2 = Get-Content -LiteralPath "$PSScriptRoot\chars_wave2_30.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$allPrompts = @($w1) + @($w2)

$v0Items = @(
    [PSCustomObject]@{ id = "c1_v00"; dst = "cg_frames/00_characters/01_酒剑仙_定妆母图.jpg"; title = "#00 初版定妆·月夜竹林中年剑仙"; prompt = "Initial V0 character sheet" },
    [PSCustomObject]@{ id = "c2_v00"; dst = "cg_frames/00_characters/02_赵灵儿_圣女祈雨定妆母图.jpg"; title = "#00 初版定妆·圣灵披风祈雨圣女"; prompt = "Initial V0 character sheet" },
    [PSCustomObject]@{ id = "c3_v00"; dst = "cg_frames/00_characters/03_赵灵儿_锁妖塔素衣定妆母图.jpg"; title = "#00 初版定妆·锁妖塔素白蓝衫"; prompt = "Initial V0 character sheet" },
    [PSCustomObject]@{ id = "c4_v00"; dst = "cg_frames/00_characters/04_李逍遥_定妆母图.jpg"; title = "#00 初版定妆·蜀山云峰蓝白少侠"; prompt = "Initial V0 character sheet" },
    [PSCustomObject]@{ id = "c5_v00"; dst = "cg_frames/00_characters/05_林月如_定妆母图.jpg"; title = "#00 初版定妆·暮色紫衣银铃侠女"; prompt = "Initial V0 character sheet" }
)

$combined = @($v0Items) + @($allPrompts)
$jpegCodec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }

function Convert-ToDataUri([string]$path, [int]$targetW = 1152, [int]$targetH = 648, [long]$quality = 85L) {
    $encParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $encParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, $quality)
    $srcImg = [System.Drawing.Image]::FromFile($path)
    try {
        $bmp = New-Object System.Drawing.Bitmap($targetW, $targetH)
        try {
            $g = [System.Drawing.Graphics]::FromImage($bmp)
            try {
                $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $g.DrawImage($srcImg, 0, 0, $targetW, $targetH)
            } finally { $g.Dispose() }
            $ms = New-Object System.IO.MemoryStream
            try {
                $bmp.Save($ms, $jpegCodec, $encParams)
                return "data:image/jpeg;base64," + [Convert]::ToBase64String($ms.ToArray())
            } finally { $ms.Dispose() }
        } finally { $bmp.Dispose() }
    } finally { $srcImg.Dispose() }
}

$dataList = New-Object System.Collections.Generic.List[object]
$readyCount = 0
foreach ($item in $combined) {
    $rel = $item.dst.Replace("d:\myvideo\", "").Replace("/", "\")
    $absPath = if ([System.IO.Path]::IsPathRooted($rel)) { $rel } else { Join-Path $repoRoot $rel }
    $exists = Test-Path -LiteralPath $absPath
    $uri = ""
    if ($exists) {
        $uri = Convert-ToDataUri -path $absPath
        $readyCount++
    }
    $dataList.Add([PSCustomObject]@{
        id     = $item.id
        title  = $item.title
        abs    = $rel.Replace("\", "/")
        prompt = $item.prompt
        ready  = $exists
        src    = $uri
    })
}

$groups = @(
    @{ prefix = "c1_"; name = "角色一：酒剑仙·司徒钟"; desc = "涵盖98原版半白发醉侠、真人电影真骨相、平凡淑芬手绘立体化、SE幻想风、追光国风、黑神话暗黑写实、青绿水墨与万剑诀动态版" },
    @{ prefix = "c2_"; name = "角色二：赵灵儿·南诏圣女祈雨造型"; desc = "全系保留鲜红白毛边圣灵披风与朱砂印设定，涵盖95/98无头饰原版还原、古典清冷真骨相、平凡淑芬风、苗疆银冠、SE神性风、追光风与天蛇杖版" },
    @{ prefix = "c3_"; name = "角色三：赵灵儿·仙灵岛/锁妖塔素衣造型"; desc = "涵盖98双丫髻蓝白仙灵装、真人清冷骨相、塔底战损素衣、水灵珠、宋制极简与双越女剑" },
    @{ prefix = "c4_"; name = "角色四：李逍遥·少年剑侠造型"; desc = "涵盖98斜刘海青白劲装、阳光俊朗真骨相、SE御剑战斗、追光少年、锁妖塔战损与余杭质朴布衣" },
    @{ prefix = "c5_"; name = "角色五：林月如·江南武林千金造型"; desc = "涵盖98紫衣金鞭千金、江南明艳真骨相、平凡淑芬风、SE越女剑、锁妖塔含泪银铃绝响与华贵云锦" }
)

$jsonPayload = $dataList | ConvertTo-Json -Depth 4 -Compress
$groupsJson  = $groups | ConvertTo-Json -Depth 4 -Compress

$html = @"
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>《仙剑奇侠传1》五大角色定妆选片台（Base64内嵌直显版）</title>
<style>
  :root { --bg:#0b0e14; --card:#151b26; --border:#283347; --gold:#e5bc6f; --green:#3fb950; --text:#e6edf3; --muted:#95a3b8; }
  * { box-sizing:border-box; margin:0; padding:0; }
  body { background:var(--bg); color:var(--text); font-family:"Microsoft YaHei",system-ui,sans-serif; padding-bottom:100px; }
  header { position:sticky; top:0; z-index:40; background:rgba(11,14,20,0.95); backdrop-filter:blur(10px); border-bottom:1px solid var(--border); padding:18px 20px 14px; text-align:center; }
  h1 { color:var(--gold); font-size:21px; margin-bottom:6px; }
  .sub { color:var(--muted); font-size:13px; margin-bottom:12px; }
  .tabs { display:flex; flex-wrap:wrap; gap:8px; justify-content:center; }
  .tab-btn { background:#1a2232; color:var(--text); border:1px solid var(--border); padding:7px 14px; border-radius:999px; cursor:pointer; font-size:13px; }
  .tab-btn.active { background:linear-gradient(135deg,#c9973f,#edd08d); color:#111; font-weight:700; border-color:transparent; }
  main { max-width:1420px; margin:22px auto; padding:0 18px; }
  .group-sec { margin-bottom:36px; }
  .group-head { background:rgba(229,188,111,0.08); border-left:4px solid var(--gold); padding:13px 18px; border-radius:8px; margin-bottom:16px; }
  .group-head h2 { color:var(--gold); font-size:18.5px; margin-bottom:4px; }
  .group-head p { color:var(--muted); font-size:13px; }
  .grid { display:grid; grid-template-columns:repeat(auto-fill,minmax(410px,1fr)); gap:18px; }
  @media (max-width:600px) { .grid { grid-template-columns:1fr; } }
  .card { background:var(--card); border:2px solid var(--border); border-radius:12px; overflow:hidden; display:flex; flex-direction:column; }
  .card.selected { border-color:var(--green); box-shadow:0 0 0 2px rgba(63,185,80,0.35); }
  .img-wrap { position:relative; background:#090c12; aspect-ratio:16/9; display:flex; align-items:center; justify-content:center; }
  .img-wrap img { width:100%; height:100%; object-fit:cover; display:block; cursor:zoom-in; }
  .pending-box { padding:20px; text-align:center; color:var(--muted); font-size:12.5px; line-height:1.6; }
  .pending-box strong { color:var(--gold); display:block; margin-bottom:6px; font-size:13.5px; }
  .badge-id { position:absolute; top:10px; left:10px; background:rgba(0,0,0,0.78); color:var(--gold); border:1px solid rgba(229,188,111,0.5); padding:2px 9px; border-radius:6px; font-size:12px; font-weight:700; }
  .card-foot { padding:12px 14px; display:flex; justify-content:space-between; align-items:center; gap:10px; border-top:1px solid #20293a; }
  .card-title { font-size:14px; font-weight:600; color:var(--text); }
  .card-sub { font-size:11.5px; color:var(--muted); margin-top:2px; }
  .btn-row { display:flex; gap:6px; flex-shrink:0; }
  .pick-btn,.cp-btn { background:#222d42; color:var(--text); border:1px solid #3c4d6e; padding:6px 11px; border-radius:6px; cursor:pointer; font-size:12px; font-weight:600; }
  .cp-btn { color:var(--gold); border-color:rgba(229,188,111,0.5); }
  .card.selected .pick-btn { background:var(--green); color:#081109; border-color:var(--green); }
  .bottom-bar { position:fixed; bottom:0; left:0; right:0; z-index:50; background:rgba(15,20,30,0.96); border-top:1px solid var(--gold); padding:12px 22px; display:flex; flex-wrap:wrap; justify-content:space-between; align-items:center; gap:12px; }
  .sel-summary { font-size:13.5px; }
  .sel-summary span { color:var(--gold); font-weight:700; }
  .copy-sel-btn { background:linear-gradient(135deg,#c9973f,#edd08d); color:#111; border:none; padding:9px 18px; border-radius:8px; font-weight:700; cursor:pointer; font-size:13.5px; }
  #lightbox { display:none; position:fixed; inset:0; background:rgba(0,0,0,0.93); z-index:999; flex-direction:column; justify-content:center; align-items:center; padding:20px; cursor:zoom-out; }
  #lightbox img { max-width:96vw; max-height:86vh; border-radius:8px; }
  #lb-cap { margin-top:10px; color:var(--gold); font-size:15px; font-weight:600; }
</style>
</head>
<body>
<header>
  <h1>《仙剑奇侠传1》五大角色定妆选片台（Base64图片内嵌直显版）</h1>
  <div class="sub">所有已生成图片均已100%内嵌为Base64数据，在任何浏览器双击打开均直接显示，绝无裂图 ｜ 点击图片可放大，选定后可一键复制选片结果</div>
  <div class="tabs" id="tabs"></div>
</header>
<main id="main"></main>
<div class="bottom-bar">
  <div class="sel-summary" id="sel-summary">当前已选定妆：<span>尚未选择</span></div>
  <button class="copy-sel-btn" onclick="copySelection(this)">一键复制我的选片结果</button>
</div>
<div id="lightbox" onclick="this.style.display='none'"><img id="lb-img" src=""><div id="lb-cap"></div></div>
<script>
const ITEMS = $jsonPayload;
const GROUPS = $groupsJson;
const PICKS = {};
let currentFilter = 'ONLY_READY';
function setFilter(f){ currentFilter=f; renderTabs(); renderMain(); window.scrollTo({top:0,behavior:'smooth'}); }
function renderTabs(){
  const readyTotal = ITEMS.filter(x=>x.ready).length;
  let h = '<button class="tab-btn '+(currentFilter==='ONLY_READY'?'active':'')+'" onclick="setFilter(\'ONLY_READY\')">已出图直显 ('+readyTotal+'张)</button>';
  h += '<button class="tab-btn '+(currentFilter==='ALL'?'active':'')+'" onclick="setFilter(\'ALL\')">全部方案与提示词 ('+ITEMS.length+'张)</button>';
  GROUPS.forEach(g=>{
    const picked = PICKS[g.prefix] ? ' ✓' : '';
    h += '<button class="tab-btn '+(currentFilter===g.prefix?'active':'')+'" onclick="setFilter(\''+g.prefix+'\')">'+g.name+picked+'</button>';
  });
  document.getElementById('tabs').innerHTML = h;
}
function togglePick(prefix,id,title){
  if(PICKS[prefix]&&PICKS[prefix].id===id) delete PICKS[prefix]; else PICKS[prefix]={id,title};
  updateSummary(); renderTabs(); renderMain();
}
function updateSummary(){
  const parts=[];
  GROUPS.forEach(g=>{ const sn=g.name.split('：')[1]; if(PICKS[g.prefix]) parts.push(sn+' => '+PICKS[g.prefix].title); });
  document.getElementById('sel-summary').innerHTML = parts.length ? '已选 ('+parts.length+'/5)：<span>'+parts.join(' ｜ ')+'</span>' : '当前已选定妆：<span>尚未选择</span>';
}
function copyPrompt(btn,id){
  const it=ITEMS.find(x=>x.id===id); if(!it) return;
  navigator.clipboard.writeText(it.prompt).then(()=>{ const o=btn.textContent; btn.textContent='已复制!'; setTimeout(()=>btn.textContent=o,1500); });
}
function copySelection(btn){
  const lines=['我选定的5个角色定妆图如下：'];
  GROUPS.forEach(g=>{ const sn=g.name.split('：')[1]; lines.push('- '+sn+'：'+(PICKS[g.prefix]?PICKS[g.prefix].title+' ['+PICKS[g.prefix].id+']':'（待选）')); });
  navigator.clipboard.writeText(lines.join('\n')).then(()=>{ const o=btn.textContent; btn.textContent='已复制！'; setTimeout(()=>btn.textContent=o,2000); });
}
function zoomImg(id){
  const it=ITEMS.find(x=>x.id===id); if(!it||!it.ready) return;
  document.getElementById('lb-img').src=it.src; document.getElementById('lb-cap').textContent=it.title+' ('+it.abs+')';
  document.getElementById('lightbox').style.display='flex';
}
function renderMain(){
  let h='';
  GROUPS.forEach(g=>{
    if(currentFilter!=='ALL'&&currentFilter!=='ONLY_READY'&&currentFilter!==g.prefix) return;
    let sub=ITEMS.filter(x=>x.id.startsWith(g.prefix));
    if(currentFilter==='ONLY_READY') sub=sub.filter(x=>x.ready);
    if(!sub.length) return;
    h+='<section class="group-sec"><div class="group-head"><h2>'+g.name+'</h2><p>'+g.desc+'</p></div><div class="grid">';
    sub.forEach(item=>{
      const isSel=PICKS[g.prefix]&&PICKS[g.prefix].id===item.id;
      const safeTitle=item.title.replace(/'/g,"\\'");
      const media=item.ready?'<img src="'+item.src+'" onclick="zoomImg(\''+item.id+'\')">':'<div class="pending-box"><strong>待生成</strong>'+item.prompt.substring(0,170)+'...</div>';
      h+='<div class="card '+(isSel?'selected':'')+'"><div class="img-wrap"><span class="badge-id">'+item.id.toUpperCase()+'</span>'+media+'</div><div class="card-foot"><div><div class="card-title">'+item.title+'</div><div class="card-sub">'+(item.ready?item.abs:'待续跑出图')+'</div></div><div class="btn-row"><button class="cp-btn" onclick="copyPrompt(this,\''+item.id+'\')">复制提示词</button><button class="pick-btn" onclick="togglePick(\''+g.prefix+'\',\''+item.id+'\',\''+safeTitle+'\')">'+(isSel?'✓ 已选':'选定此版')+'</button></div></div></div>';
    });
    h+='</div></section>';
  });
  document.getElementById('main').innerHTML=h;
}
renderTabs(); renderMain();
</script>
</body>
</html>
"@

$out1 = Join-Path $repoRoot "cg_frames\index.html"
$out2 = Join-Path $repoRoot "角色定妆选片台.html"
[System.IO.File]::WriteAllText($out1, $html, [System.Text.Encoding]::UTF8)
[System.IO.File]::WriteAllText($out2, $html, [System.Text.Encoding]::UTF8)
Write-Output "SUCCESS: Embedded $readyCount images into $out1 and $out2"
