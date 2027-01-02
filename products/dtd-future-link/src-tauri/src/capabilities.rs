use serde::Serialize;

pub const PROTOCOL_VERSION: u16 = 1;

#[derive(Debug, Clone, Copy, Serialize, PartialEq, Eq)]
#[serde(rename_all = "snake_case")]
pub enum CapabilityState {
    Available,
    PermissionRequired,
    Planned,
    Unsupported,
}

#[derive(Debug, Clone, Serialize)]
pub struct Capability {
    pub id: &'static str,
    pub group: &'static str,
    pub state: CapabilityState,
    pub detail: &'static str,
}

#[derive(Debug, Clone, Serialize)]
pub struct CapabilityManifest {
    pub protocol_version: u16,
    pub platform: &'static str,
    pub capabilities: Vec<Capability>,
}

fn platform_name() -> &'static str {
    if cfg!(target_os = "android") { "android" }
    else if cfg!(target_os = "macos") { "macos" }
    else if cfg!(target_os = "windows") { "windows" }
    else { "unknown" }
}

/// Returns truthful native capability state. A planned capability is never
/// promoted to available merely because its UI or protocol type exists.
pub fn manifest() -> CapabilityManifest {
    let platform = platform_name();
    let mut capabilities = vec![
        Capability { id: "device_identity", group: "security", state: CapabilityState::Available, detail: "P-256 device identity primitives are present; mutual trust pairing is not implemented." },
        Capability { id: "nearby_discovery", group: "connectivity", state: if platform == "android" { CapabilityState::PermissionRequired } else { CapabilityState::Planned }, detail: if platform == "android" { "Android Wi-Fi Direct peer discovery is available after runtime permission; it does not authenticate or connect peers." } else { "Native discovery adapter is not implemented on this platform." } },
        Capability { id: "mutual_pairing", group: "security", state: CapabilityState::Planned, detail: "Mutual transcript authentication, user confirmation and trusted-device persistence are not implemented." },
        Capability { id: "encrypted_sessions", group: "security", state: CapabilityState::Planned, detail: "No authenticated encrypted peer session is implemented yet." },
        Capability { id: "auto_reconnect", group: "connectivity", state: CapabilityState::Planned, detail: "Trusted-peer reconnect and revocation are not implemented." },
        Capability { id: "file_transfer", group: "sharing", state: CapabilityState::Planned, detail: "The file picker is local UI only; no peer transfer service is active." },
        Capability { id: "transfer_resume", group: "sharing", state: CapabilityState::Planned, detail: "Chunk resume, integrity verification and transfer history are not implemented." },
        Capability { id: "folder_sharing", group: "sharing", state: CapabilityState::Planned, detail: "Scoped folder grants and remote browsing are not implemented." },
        Capability { id: "clipboard_sync", group: "productivity", state: CapabilityState::Planned, detail: "Clipboard synchronization is not implemented." },
        Capability { id: "mesh_sessions", group: "connectivity", state: CapabilityState::Planned, detail: "Multi-device sessions and routing are not implemented." },
        Capability { id: "keyboard_mouse", group: "control", state: CapabilityState::Planned, detail: "Cross-device input and emergency stop are not implemented." },
        Capability { id: "screen_streaming", group: "media", state: CapabilityState::Planned, detail: "Screen capture, consent flow and streaming transport are not implemented." },
        Capability { id: "remote_apps", group: "control", state: CapabilityState::Planned, detail: "Remote application/window streaming is not implemented." },
        Capability { id: "phone_notifications", group: "phone", state: CapabilityState::Planned, detail: "Notification access and per-app permissions are not implemented." },
        Capability { id: "calls_messages", group: "phone", state: CapabilityState::Planned, detail: "Call and messaging integrations require platform-specific permissions and are not implemented." },
        Capability { id: "camera_microphone", group: "media", state: CapabilityState::Planned, detail: "Camera and microphone sharing with explicit capture consent are not implemented." },
        Capability { id: "plugins", group: "extensions", state: CapabilityState::Planned, detail: "A permissioned extension runtime and package verification are not implemented." },
        Capability { id: "terminal_wol", group: "power", state: CapabilityState::Planned, detail: "Terminal integration and Wake-on-LAN are not implemented." },
    ];
    // Do not report a native capability as available on an unknown target.
    if platform == "unknown" {
        capabilities[0].state = CapabilityState::Unsupported;
        capabilities[0].detail = "No supported native platform adapter was detected.";
    }
    CapabilityManifest { protocol_version: PROTOCOL_VERSION, platform, capabilities }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn manifest_is_versioned_and_contains_integrated_feature_families() {
        let manifest = manifest();
        assert_eq!(manifest.protocol_version, 1);
        for id in ["mutual_pairing", "file_transfer", "clipboard_sync", "mesh_sessions", "keyboard_mouse", "screen_streaming", "phone_notifications", "plugins"] {
            assert!(manifest.capabilities.iter().any(|capability| capability.id == id), "missing capability: {id}");
        }
    }

    #[test]
    fn unimplemented_features_never_report_available() {
        let manifest = manifest();
        for capability in &manifest.capabilities {
            if capability.id != "device_identity" && capability.id != "nearby_discovery" {
                assert_ne!(capability.state, CapabilityState::Available, "false available state: {}", capability.id);
            }
        }
    }

    #[test]
    fn manifest_has_unique_capability_ids() {
        let manifest = manifest();
        let mut ids = manifest.capabilities.iter().map(|capability| capability.id).collect::<Vec<_>>();
        ids.sort_unstable();
        ids.dedup();
        assert_eq!(ids.len(), manifest.capabilities.len());
    }
}
