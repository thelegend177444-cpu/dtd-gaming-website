mod capabilities;
#[cfg(not(target_os = "android"))]
mod device_identity;

#[tauri::command]
fn get_capability_manifest() -> capabilities::CapabilityManifest {
    capabilities::manifest()
}

#[cfg(not(target_os = "android"))]
#[tauri::command]
fn get_or_create_device_identity() -> Result<device_identity::DeviceIdentity, String> {
    device_identity::get_or_create_device_identity()
}

#[cfg(not(target_os = "android"))]
#[tauri::command]
fn sign_pairing_challenge(challenge_hex: String) -> Result<String, String> {
    device_identity::sign_pairing_challenge(challenge_hex)
}

#[cfg(not(target_os = "android"))]
#[tauri::command]
fn verify_peer_signature(public_key_hex: String, challenge_hex: String, signature_hex: String) -> Result<bool, String> {
    device_identity::verify_peer_signature(public_key_hex, challenge_hex, signature_hex)
}

#[cfg(not(target_os = "android"))]
#[tauri::command]
fn direct_link_status() -> String {
    #[cfg(target_os = "windows")]
    { return "Windows Wi-Fi Direct adapter is under development.".into(); }
    #[cfg(target_os = "macos")]
    { return "macOS Apple peer-to-peer adapter is under development.".into(); }
    #[cfg(not(any(target_os = "windows", target_os = "macos")))]
    { "Direct peer adapter is not available on this platform yet.".into() }
}

#[cfg(not(target_os = "android"))]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![
            get_capability_manifest,
            direct_link_status,
            get_or_create_device_identity,
            sign_pairing_challenge,
            verify_peer_signature
        ])
        .run(tauri::generate_context!())
        .expect("error while running DTD FUTURE LINK");
}

#[cfg(target_os = "android")]
#[tauri::mobile_entry_point]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![get_capability_manifest])
        .run(tauri::generate_context!())
        .expect("error while running DTD FUTURE LINK");
}
