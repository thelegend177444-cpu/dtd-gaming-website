const $=s=>document.querySelector(s);
const views=["home","transfer","devices","settings"];
const titles={home:"Your devices, in sync.",transfer:"Move files with ease.",devices:"Your trusted devices.",settings:"Make it yours."};
const notice=(title,copy)=>{$("#notice-title").textContent=title;$("#notice-copy").textContent=copy;$("#notice").showModal()};
$("#dialog-close").onclick=()=>$("#notice").close();$("#notice-ok").onclick=()=>$("#notice").close();
function go(view){views.forEach(v=>$("#view-"+v).classList.toggle("active",v===view));document.querySelectorAll("[data-view]").forEach(b=>b.classList.toggle("active",b.dataset.view===view));$("#page-title").textContent=titles[view]||titles.home;window.scrollTo({top:0,behavior:"smooth"});}
document.querySelectorAll("[data-view]").forEach(b=>b.addEventListener("click",()=>go(b.dataset.view)));
document.querySelectorAll("[data-go]").forEach(b=>b.addEventListener("click",()=>go(b.dataset.go)));
const get=(k,d)=>{try{const v=localStorage.getItem(k);return v===null?d:JSON.parse(v)}catch{return d}};
const set=(k,v)=>localStorage.setItem(k,JSON.stringify(v));
let files=[];
function fmt(n){if(n<1024)return n+" B";if(n<1048576)return (n/1024).toFixed(1)+" KB";return (n/1048576).toFixed(1)+" MB";}
function renderFiles(){const q=$("#file-queue");$("#queue-count").textContent=files.length?files.length+" file(s) selected":"No files selected";$("#send-btn").disabled=!files.length||!get("dtdTrustedMac",false);q.innerHTML=files.length?files.map((f,i)=>'<div class="file-row"><span class="file-type">'+(f.type.startsWith("image/")?"IMG":f.type.startsWith("video/")?"VID":"DOC")+'</span><span class="file-meta"><b>'+escapeHtml(f.name)+'</b><small>'+fmt(f.size)+'</small></span><button class="file-remove" data-remove="'+i+'" aria-label="Remove file">×</button></div>').join():'<div class="queue-empty">Your selected files will appear here.</div>';q.querySelectorAll("[data-remove]").forEach(b=>b.onclick=()=>{files.splice(+b.dataset.remove,1);renderFiles()});}
function escapeHtml(s){return s.replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
function addFiles(list){files=[...files,...Array.from(list||[])];renderFiles();}
$("#file-picker").addEventListener("change",e=>addFiles(e.target.files));
$("#clear-queue").onclick=()=>{files=[];$("#file-picker").value="";renderFiles()};
const dz=$("#drop-zone");["dragenter","dragover"].forEach(n=>dz.addEventListener(n,e=>{e.preventDefault();dz.classList.add("dragover")}));["dragleave","drop"].forEach(n=>dz.addEventListener(n,e=>{e.preventDefault();dz.classList.remove("dragover")}));dz.addEventListener("drop",e=>addFiles(e.dataTransfer.files));
function syncTrust(){const trusted=get("dtdTrustedMac",false);$("#mac-device-state").textContent=trusted?"TRUSTED · SAVED":"NOT PAIRED";$("#mac-device-desc").textContent=trusted?"Trusted Mac saved on this device · Auto-reconnect enabled":"Not paired yet · Available when the Mac app is running";$("#target-device").textContent=trusted?get("dtdTrustedMacName","Trusted Mac"):"No trusted Mac paired";$("#send-btn").disabled=!files.length||!trusted;$("#home-devices .device-card:first-child small").textContent=trusted?"Trusted device · Auto-reconnect on":"Waiting for first pairing";$("#home-devices .device-card:first-child .device-state").textContent=trusted?"TRUSTED":"OFFLINE";$("#home-devices .device-card:first-child .device-state").classList.toggle("current",trusted);$("#connection-chip").classList.toggle("connected",trusted);$("#connection-chip").innerHTML=trusted?"<i></i> TRUSTED DEVICE SAVED":"<i></i> NOT CONNECTED";$("#connection-title").innerHTML=trusted?"Your Mac is<br>remembered.":"Everything<br>starts with a link.";$("#connection-copy").textContent=trusted?"Your Mac is saved as a trusted device. FUTURE LINK will reconnect when the local companion service is available.":"Pair your phone and Mac once. Your trusted device will be remembered for next time.";$("#connection-foot-state").textContent=trusted?"Trusted device profile saved":"Waiting for a trusted device";}
$("#connect-btn").onclick=()=>notice("Connect your Mac","Open DTD FUTURE LINK on your Mac and complete the secure pairing flow. This preview can remember a trusted-device preference, but the native secure pairing service is not yet connected.");
$("#add-device").onclick=$("#pair-device").onclick=()=>notice("Pair a new device","Open the Mac companion and approve the same pairing code on both devices. The native desktop pairing adapter is still being integrated; no device will be marked trusted until verification is complete.");
$("#send-btn").onclick=()=>notice("Transfer service not ready","Your files are selected and queued. Actual transfer will start only after the encrypted local transport is connected on both devices. No files have been uploaded or sent.");
$("#auto-reconnect").checked=get("dtdAutoReconnect",true);$("#remember-devices").checked=get("dtdRememberDevices",true);$("#transfer-notifications").checked=get("dtdTransferNotifications",true);
$("#auto-reconnect").onchange=e=>set("dtdAutoReconnect",e.target.checked);$("#remember-devices").onchange=e=>set("dtdRememberDevices",e.target.checked);$("#transfer-notifications").onchange=e=>set("dtdTransferNotifications",e.target.checked);
syncTrust();renderFiles();
$("#scan-nearby").onclick=()=>{const out=$("#nearby-devices");out.textContent="Searching for nearby devices…";if(window.DtdBridge&&window.DtdBridge.discoverPeers){window.DtdBridge.discoverPeers()}else{out.textContent="Desktop peer discovery is not connected yet. Open the Mac companion and use secure pairing when the native adapter is available."}};
window.dtdDiscoveryUpdate=(status,peers)=>{const out=$("#nearby-devices");if(!out)return;out.innerHTML="";const note=document.createElement("div");note.className="discovery-note";note.textContent=status;out.appendChild(note);(peers||[]).forEach(peer=>{const row=document.createElement("div");row.className="nearby-device";const name=document.createElement("b");name.textContent=peer.name||"Nearby device";const state=document.createElement("small");state.textContent=peer.status||"Available";row.append(name,state);out.appendChild(row)})};

window.dtdTransferProgress=(fileName,percent,detail)=>{const panel=$("#transfer-progress");const success=$("#transfer-success");if(!panel)return;success.hidden=true;panel.hidden=false;$("#progress-file").textContent=fileName||"Sending files…";const value=Math.max(0,Math.min(100,Number(percent)||0));$("#progress-percent").textContent=Math.round(value)+"%";$("#progress-fill").style.width=value+"%";$("#progress-detail").textContent=detail||"Transferring over the local connection";};
window.dtdTransferComplete=(fileCount,detail)=>{const panel=$("#transfer-progress");const success=$("#transfer-success");if(panel)panel.hidden=true;if(!success)return;$("#success-detail").textContent=detail||((fileCount||"Your")+" file(s) arrived safely.");success.hidden=false;};

window.dtdTrustedDeviceSaved=(deviceName)=>{set("dtdTrustedMac",true);set("dtdTrustedMacName",deviceName||"Trusted Mac");syncTrust();};
window.dtdConnectionStatus=(connected,deviceName)=>{const chip=$("#connection-chip");if(!chip)return;chip.classList.toggle("connected",!!connected);chip.innerHTML=connected?"<i></i> CONNECTED":"<i></i> NOT CONNECTED";$("#connection-foot-state").textContent=connected?"Secure local link active":"Trusted device saved · Waiting to reconnect";if(deviceName)set("dtdTrustedMacName",deviceName);};

async function loadLocalIdentity(){
  const state=$("#local-identity-state");
  const provider=$("#identity-provider");
  if(!state||!provider)return;
  try{
    let identity=null;
    if(window.DtdBridge&&typeof window.DtdBridge.getDeviceIdentity==="function"){
      identity=JSON.parse(window.DtdBridge.getDeviceIdentity());
    }else if(window.__TAURI__?.core?.invoke){
      identity=await window.__TAURI__.core.invoke("get_or_create_device_identity");
    }
    if(!identity||identity.error)throw new Error(identity?.error||"Native secure identity service is unavailable.");
    state.textContent="Fingerprint: "+String(identity.device_id||"").toUpperCase()+" · "+(identity.algorithm||"P-256");
    provider.textContent=identity.provider==="Android Keystore"?"ANDROID KEYSTORE":"OS KEYCHAIN";
  }catch(error){
    state.textContent="Secure identity unavailable · "+(error?.message||"Native service not connected");
    provider.textContent="NOT READY";
  }
}
loadLocalIdentity();
