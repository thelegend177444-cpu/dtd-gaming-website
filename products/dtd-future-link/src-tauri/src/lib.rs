#[tauri::command]
fn direct_link_status() -> String {
    #[cfg(target_os = "windows")]
    { return "Windows Wi-Fi Direct adapter is under development.".into(); }
    #[cfg(target_os = "macos")]
    { return "macOS Apple peer-to-peer adapter is under development.".into(); }
    #[cfg(not(any(target_os = "windows", target_os = "macos")))]
    { "Direct peer adapter is not available on this platform yet.".into() }
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![direct_link_status])
        .run(tauri::generate_context!())
        .expect("error while running DTD FUTURE LINK");
}
