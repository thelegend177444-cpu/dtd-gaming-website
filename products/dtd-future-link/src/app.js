const $=s=>document.querySelector(s);
const dialog=$('#info');
const show=(h,m)=>{$('#dialog-title').textContent=h;$('#dialog-copy').textContent=m;dialog.showModal()};
const messages={
 devices:['Device connection','Android native Wi-Fi Direct peer discovery is implemented in the companion app. Windows Wi-Fi Direct and the macOS Apple peer-to-peer adapter are still being built.'],
 transfers:['Secure file transfer','File transfer is not enabled yet. It will be opened only after QR-based mutual approval, device identity verification, encrypted transport and integrity checks pass.'],
 messages:['Phone notifications','Notification mirroring and message sync are planned features. They are not active in this early-access build.'],
 features:['Platform roadmap','Android: Wi-Fi Direct discovery milestone. Windows: native Wi-Fi Direct adapter. macOS: Apple peer-to-peer (AWDL / Multipeer Connectivity). Next: trusted QR pairing, encrypted sessions and secure file transfer.']
};
const openView=view=>{const [h,m]=messages[view]||['DTD FUTURE LINK','Your devices stay local-first.'];show(h,m)};
$('#pair').addEventListener('click',()=>openView('devices'));
$('#explore').addEventListener('click',()=>openView('features'));
$('#settings').addEventListener('click',()=>show('About DTD FUTURE LINK','Version 0.1.0 · Early access. A quality product of DTD Group. Automatic update notices and verified platform installers will be enabled after signed release packages are available.'));
$('#close').addEventListener('click',()=>dialog.close());
$('#ok').addEventListener('click',()=>dialog.close());
document.querySelectorAll('[data-action]').forEach(button=>button.addEventListener('click',()=>openView(button.dataset.action)));
const titles={overview:'Your world, connected.',devices:'Your trusted devices.',transfers:'Move files, locally.',messages:'Your phone, in sync.',features:'A connected future.'};
const activate=view=>{
 document.querySelectorAll('[data-view]').forEach(n=>n.classList.toggle('active',n.dataset.view===view));
 $('#page-title').textContent=titles[view]||titles.overview;
 if(view!=='overview')openView(view);
};
document.querySelectorAll('[data-view]').forEach(button=>button.addEventListener('click',()=>activate(button.dataset.view)));
