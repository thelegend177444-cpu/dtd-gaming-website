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
function renderFiles(){const q=$("#file-queue");$("#queue-count").textContent=files.length?files.length+" file(s) selected":"No files selected";$("#send-btn").disabled=true;q.innerHTML=files.length?files.map((f,i)=>'<div class="file-row"><span class="file-type">'+(f.type.startsWith("image/")?"IMG":f.type.startsWith("video/")?"VID":"DOC")+'</span><span class="file-meta"><b>'+escapeHtml(f.name)+'</b><small>'+fmt(f.size)+'</small></span><button class="file-remove" data-remove="'+i+'" aria-label="Remove file">×</button></div>').join():'<div class="queue-empty">Your selected files will appear here.</div>';q.querySelectorAll("[data-remove]").forEach(b=>b.onclick=()=>{files.splice(+b.dataset.remove,1);renderFiles()});}
function escapeHtml(s){return s.replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));}
function addFiles(list){files=[...files,...Array.from(list||[])];renderFiles();}
$("#file-picker").addEventListener("change",e=>addFiles(e.target.files));
$("#clear-queue").onclick=()=>{files=[];$("#file-picker").value="";renderFiles()};
const dz=$("#drop-zone");["dragenter","dragover"].forEach(n=>dz.addEventListener(n,e=>{e.preventDefault();dz.classList.add("dragover")}));["dragleave","drop"].forEach(n=>dz.addEventListener(n,e=>{e.preventDefault();dz.classList.remove("dragover")}));dz.addEventListener("drop",e=>addFiles(e.dataTransfer.files));
function syncTrust(){const trusted=false;$("#mac-device-state").textContent="NOT PAIRED";$("#mac-device-desc").textContent="Secure pairing is not implemented yet";$("#target-device").textContent="No trusted Mac paired";$("#send-btn").disabled=true;$("#home-devices .device-card:first-child small").textContent="Waiting for secure pairing";$("#home-devices .device-card:first-child .device-state").textContent="OFFLINE";$("#home-devices .device-card:first-child .device-state").classList.remove("current");$("#connection-chip").classList.remove("connected");$("#connection-chip").innerHTML="<i></i> NOT CONNECTED";$("#connection-title").innerHTML="Everything<br>starts with a link.";$("#connection-copy").textContent="Secure one-time pairing and trusted-device reconnect are being built. This preview will not mark a device trusted until native verification is complete." ;$("#connection-foot-state").textContent="Waiting for secure pairing";}
$("#connect-btn").onclick=()=>notice("Secure pairing in progress","The device identity foundation is ready. The mutual verification and trusted-device save flow is the next development step. No device is marked trusted yet.");
$("#add-device").onclick=$("#pair-device").onclick=()=>notice("Pairing is not ready yet","The secure one-time pairing exchange is still being implemented. No device will be marked trusted until both devices verify each other and the user approves.");
$("#send-btn").onclick=()=>notice("Transfer service not ready","Your files are selected and queued. Actual transfer will start only after the encrypted local transport is connected on both devices. No files have been uploaded or sent.");
$("#auto-reconnect").checked=get("dtdAutoReconnect",true);$("#remember-devices").checked=get("dtdRememberDevices",true);$("#transfer-notifications").checked=get("dtdTransferNotifications",true);
$("#auto-reconnect").onchange=e=>set("dtdAutoReconnect",e.target.checked);$("#remember-devices").onchange=e=>set("dtdRememberDevices",e.target.checked);$("#transfer-notifications").onchange=e=>set("dtdTransferNotifications",e.target.checked);
syncTrust();renderFiles();
$("#scan-nearby").onclick=()=>{const out=$("#nearby-devices");out.textContent="Searching for nearby devices…";if(window.DtdBridge&&window.DtdBridge.discoverPeers){window.DtdBridge.discoverPeers()}else{out.textContent="Desktop peer discovery is not connected yet. Open the Mac companion and use secure pairing when the native adapter is available."}};
window.dtdDiscoveryUpdate=(status,peers)=>{const out=$("#nearby-devices");if(!out)return;out.innerHTML="";const note=document.createElement("div");note.className="discovery-note";note.textContent=status;out.appendChild(note);(peers||[]).forEach(peer=>{const row=document.createElement("div");row.className="nearby-device";const name=document.createElement("b");name.textContent=peer.name||"Nearby device";const state=document.createElement("small");state.textContent=peer.status||"Available";row.append(name,state);out.appendChild(row)})};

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


async function loadCapabilityManifest(){
  const list=$("#capability-list");
  if(!list)return;
  try{
    let manifest=null;
    if(window.DtdBridge&&typeof window.DtdBridge.getCapabilityManifest==="function"){
      manifest=JSON.parse(window.DtdBridge.getCapabilityManifest());
    }else if(window.__TAURI__?.core?.invoke){
      manifest=await window.__TAURI__.core.invoke("get_capability_manifest");
    }
    if(!manifest||!Array.isArray(manifest.capabilities))throw new Error("Native capability service is unavailable.");
    list.replaceChildren();
    const heading=document.createElement("div");
    heading.className="capability-platform";
    heading.textContent="PROTOCOL v"+manifest.protocol_version+" · "+String(manifest.platform||"unknown").toUpperCase();
    list.appendChild(heading);
    manifest.capabilities.forEach(capability=>{
      const row=document.createElement("div");
      row.className="capability-row";
      const copy=document.createElement("div");
      const title=document.createElement("b");
      title.textContent=String(capability.id||"feature").replaceAll("_"," ").replace(/\\b\\w/g,c=>c.toUpperCase());
      const detail=document.createElement("small");
      detail.textContent=capability.detail||"No native status details provided.";
      copy.append(title,detail);
      const state=document.createElement("span");
      state.className="capability-state state-"+String(capability.state||"planned");
      state.textContent=String(capability.state||"planned").replaceAll("_"," ").toUpperCase();
      row.append(copy,state);
      list.appendChild(row);
    });
  }catch(error){
    list.textContent="Native capability status unavailable · "+(error?.message||"Bridge not connected");
  }
}
loadCapabilityManifest();
