use serde::Serialize;
use std::net::UdpSocket;
use std::sync::{Arc, Mutex, atomic::{AtomicBool, Ordering}};
use std::thread;
use std::time::{Duration, Instant};

const DISCOVERY_PORT: u16 = 39871;
const MAGIC: &str = "DTD_FL_DEVICE|v1";

#[derive(Clone, Serialize)]
struct NearbyDevice { name: String, kind: String, address: String }

#[derive(Default)]
struct DiscoveryState {
    running: Mutex<Option<Arc<AtomicBool>>>,
    devices: Arc<Mutex<Vec<NearbyDevice>>>,
}

#[tauri::command]
fn start_discovery(state: tauri::State<'_, DiscoveryState>) -> Result<(), String> {
    let mut running = state.running.lock().map_err(|e| e.to_string())?;
    if running.as_ref().is_some_and(|flag| flag.load(Ordering::Relaxed)) { return Ok(()); }
    let active = Arc::new(AtomicBool::new(true));
    *running = Some(active.clone());
    let devices = state.devices.clone();
    thread::spawn(move || {
        let socket = match UdpSocket::bind("0.0.0.0:0") { Ok(s) => s, Err(_) => { active.store(false, Ordering::Relaxed); return; } };
        if socket.set_broadcast(true).is_err() { active.store(false, Ordering::Relaxed); return; }
        let _ = socket.set_read_timeout(Some(Duration::from_millis(350)));
        let mut last_beacon = Instant::now() - Duration::from_secs(3);
        let mut buffer = [0u8; 2048];
        while active.load(Ordering::Relaxed) {
            if last_beacon.elapsed() >= Duration::from_secs(2) {
                let host = std::env::var("COMPUTERNAME").or_else(|_| std::env::var("HOSTNAME")).unwrap_or_else(|_| "DTD Desktop".into()).replace('|', "-");
                let beacon = format!("DTD_FL_DISCOVER|v1|desktop|{}|0", host);
                let _ = socket.send_to(beacon.as_bytes(), format!("255.255.255.255:{}", DISCOVERY_PORT));
                last_beacon = Instant::now();
            }
            if let Ok((n, peer)) = socket.recv_from(&mut buffer) {
                if let Ok(message) = std::str::from_utf8(&buffer[..n]) {
                    let parts: Vec<&str> = message.split('|').collect();
                    if parts.len() >= 4 && parts[0] == MAGIC && parts[1] == "v1" && parts[2] == "android" {
                        let device = NearbyDevice { name: parts[3].chars().take(64).collect(), kind: "Android".into(), address: peer.ip().to_string() };
                        if let Ok(mut list) = devices.lock() {
                            if let Some(existing) = list.iter_mut().find(|d| d.address == device.address) { *existing = device; }
                            else if list.len() < 32 { list.push(device); }
                        }
                    }
                }
            }
        }
    });
    Ok(())
}

#[tauri::command]
fn stop_discovery(state: tauri::State<'_, DiscoveryState>) -> Result<(), String> {
    if let Some(flag) = state.running.lock().map_err(|e| e.to_string())?.as_ref() { flag.store(false, Ordering::Relaxed); }
    Ok(())
}

#[tauri::command]
fn list_devices(state: tauri::State<'_, DiscoveryState>) -> Result<Vec<NearbyDevice>, String> {
    Ok(state.devices.lock().map_err(|e| e.to_string())?.clone())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .manage(DiscoveryState::default())
        .invoke_handler(tauri::generate_handler![start_discovery, stop_discovery, list_devices])
        .run(tauri::generate_context!())
        .expect("error while running DTD FUTURE LINK");
}
