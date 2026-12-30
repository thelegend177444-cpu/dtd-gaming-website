//! Transport-independent pairing protocol models and state machine.
//!
//! Cryptographic verification and network I/O must happen in the native core before
//! calling `record_verified_peer_approval`. The UI must never call this API directly.

use serde::{Deserialize, Serialize};

pub const PROTOCOL_VERSION: u16 = 1;
pub const PAIRING_NONCE_HEX_LEN: usize = 64;
pub const MAX_PAIRING_TTL_MS: u64 = 5 * 60 * 1000;

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq)]
pub struct DeviceHello {
    pub protocol_version: u16,
    pub device_id: String,
    pub public_key_hex: String,
    pub nonce_hex: String,
    pub capabilities: Vec<String>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum PairingState {
    AwaitingPeer,
    AwaitingLocalApproval,
    AwaitingPeerApproval,
    Trusted,
    Rejected,
    Expired,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum PairingError {
    InvalidExpiry,
    Expired,
    InvalidState,
    UnsupportedProtocol,
    SelfPairing,
    InvalidDeviceId,
    InvalidPublicKey,
    InvalidNonce,
    TooManyCapabilities,
    InvalidCapability,
    PeerIdentityMismatch,
}

#[derive(Debug, Clone)]
pub struct PairingMachine {
    local_device_id: String,
    expires_at_ms: u64,
    state: PairingState,
    peer: Option<DeviceHello>,
    local_approved: bool,
    peer_approval_verified: bool,
}

impl PairingMachine {
    pub fn new(
        local_device_id: impl Into<String>,
        now_ms: u64,
        expires_at_ms: u64,
    ) -> Result<Self, PairingError> {
        let local_device_id = local_device_id.into();
        if local_device_id.trim().is_empty() {
            return Err(PairingError::InvalidDeviceId);
        }
        if expires_at_ms <= now_ms || expires_at_ms - now_ms > MAX_PAIRING_TTL_MS {
            return Err(PairingError::InvalidExpiry);
        }
        Ok(Self {
            local_device_id,
            expires_at_ms,
            state: PairingState::AwaitingPeer,
            peer: None,
            local_approved: false,
            peer_approval_verified: false,
        })
    }

    pub fn state(&self) -> PairingState {
        self.state
    }

    pub fn peer(&self) -> Option<&DeviceHello> {
        self.peer.as_ref()
    }

    pub fn receive_peer_hello(
        &mut self,
        hello: DeviceHello,
        now_ms: u64,
    ) -> Result<(), PairingError> {
        self.ensure_live(now_ms)?;
        if self.state != PairingState::AwaitingPeer {
            return Err(PairingError::InvalidState);
        }
        if hello.protocol_version != PROTOCOL_VERSION {
            return Err(PairingError::UnsupportedProtocol);
        }
        if hello.device_id.trim().is_empty() {
            return Err(PairingError::InvalidDeviceId);
        }
        if hello.device_id == self.local_device_id {
            return Err(PairingError::SelfPairing);
        }
        if !is_hex(&hello.public_key_hex) || hello.public_key_hex.len() != 130 {
            return Err(PairingError::InvalidPublicKey);
        }
        if !is_hex(&hello.nonce_hex) || hello.nonce_hex.len() != PAIRING_NONCE_HEX_LEN {
            return Err(PairingError::InvalidNonce);
        }
        if hello.capabilities.len() > 32
            || hello.capabilities.iter().any(|item| {
                item.is_empty()
                    || item.len() > 64
                    || !item.chars().all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_')
            })
        {
            return Err(PairingError::InvalidCapability);
        }
        self.peer = Some(hello);
        self.state = PairingState::AwaitingLocalApproval;
        Ok(())
    }

    /// Records the explicit approval performed by the local user.
    pub fn approve_local(&mut self, now_ms: u64) -> Result<(), PairingError> {
        self.ensure_live(now_ms)?;
        if self.state != PairingState::AwaitingLocalApproval {
            return Err(PairingError::InvalidState);
        }
        self.local_approved = true;
        self.refresh_state();
        Ok(())
    }

    /// This is crate-private by design. Call only after the native core has
    /// verified the peer's signature over the canonical pairing transcript,
    /// including the peer's explicit approval and both fresh nonces.
    pub(crate) fn record_verified_peer_approval(
        &mut self,
        peer_device_id: &str,
        now_ms: u64,
    ) -> Result<(), PairingError> {
        self.ensure_live(now_ms)?;
        if !matches!(
            self.state,
            PairingState::AwaitingLocalApproval | PairingState::AwaitingPeerApproval
        ) {
            return Err(PairingError::InvalidState);
        }
        let expected = self.peer.as_ref().ok_or(PairingError::InvalidState)?;
        if expected.device_id != peer_device_id {
            return Err(PairingError::PeerIdentityMismatch);
        }
        self.peer_approval_verified = true;
        self.refresh_state();
        Ok(())
    }

    pub fn reject(&mut self) -> Result<(), PairingError> {
        if matches!(self.state, PairingState::Trusted | PairingState::Rejected | PairingState::Expired) {
            return Err(PairingError::InvalidState);
        }
        self.state = PairingState::Rejected;
        Ok(())
    }

    pub fn expire_if_needed(&mut self, now_ms: u64) -> PairingState {
        if now_ms >= self.expires_at_ms && self.state != PairingState::Trusted {
            self.state = PairingState::Expired;
        }
        self.state
    }

    fn ensure_live(&mut self, now_ms: u64) -> Result<(), PairingError> {
        if self.expire_if_needed(now_ms) == PairingState::Expired {
            return Err(PairingError::Expired);
        }
        if matches!(self.state, PairingState::Rejected | PairingState::Trusted) {
            return Err(PairingError::InvalidState);
        }
        Ok(())
    }

    fn refresh_state(&mut self) {
        self.state = if self.local_approved && self.peer_approval_verified {
            PairingState::Trusted
        } else if self.local_approved {
            PairingState::AwaitingPeerApproval
        } else {
            PairingState::AwaitingLocalApproval
        };
    }
}

fn is_hex(value: &str) -> bool {
    value.bytes().all(|byte| byte.is_ascii_hexdigit())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn hello(device_id: &str) -> DeviceHello {
        DeviceHello {
            protocol_version: PROTOCOL_VERSION,
            device_id: device_id.into(),
            public_key_hex: "04".to_owned() + &"ab".repeat(64),
            nonce_hex: "cd".repeat(32),
            capabilities: vec!["file-transfer".into()],
        }
    }

    fn machine() -> PairingMachine {
        PairingMachine::new("local-device", 1_000, 61_000).unwrap()
    }

    #[test]
    fn trust_requires_local_and_verified_peer_approval() {
        let mut pairing = machine();
        pairing.receive_peer_hello(hello("peer-device"), 2_000).unwrap();
        assert_eq!(pairing.state(), PairingState::AwaitingLocalApproval);

        pairing.approve_local(3_000).unwrap();
        assert_eq!(pairing.state(), PairingState::AwaitingPeerApproval);

        pairing.record_verified_peer_approval("peer-device", 4_000).unwrap();
        assert_eq!(pairing.state(), PairingState::Trusted);
    }

    #[test]
    fn peer_approval_alone_never_trusts_device() {
        let mut pairing = machine();
        pairing.receive_peer_hello(hello("peer-device"), 2_000).unwrap();
        pairing.record_verified_peer_approval("peer-device", 3_000).unwrap();
        assert_eq!(pairing.state(), PairingState::AwaitingLocalApproval);
    }

    #[test]
    fn rejects_self_pairing_and_wrong_peer_approval() {
        let mut pairing = machine();
        assert_eq!(
            pairing.receive_peer_hello(hello("local-device"), 2_000),
            Err(PairingError::SelfPairing)
        );

        pairing.receive_peer_hello(hello("peer-device"), 2_000).unwrap();
        assert_eq!(
            pairing.record_verified_peer_approval("other-device", 3_000),
            Err(PairingError::PeerIdentityMismatch)
        );
    }

    #[test]
    fn rejects_bad_nonce_key_and_protocol_version() {
        let mut pairing = machine();
        let mut bad_nonce = hello("peer-device");
        bad_nonce.nonce_hex = "00".into();
        assert_eq!(pairing.receive_peer_hello(bad_nonce, 2_000), Err(PairingError::InvalidNonce));

        let mut bad_key = hello("peer-device");
        bad_key.public_key_hex = "not-a-key".into();
        assert_eq!(pairing.receive_peer_hello(bad_key, 2_000), Err(PairingError::InvalidPublicKey));

        let mut wrong_version = hello("peer-device");
        wrong_version.protocol_version += 1;
        assert_eq!(
            pairing.receive_peer_hello(wrong_version, 2_000),
            Err(PairingError::UnsupportedProtocol)
        );
    }

    #[test]
    fn expires_pairing_and_rejects_replay_after_expiry() {
        let mut pairing = machine();
        assert_eq!(pairing.expire_if_needed(61_000), PairingState::Expired);
        assert_eq!(
            pairing.receive_peer_hello(hello("peer-device"), 61_001),
            Err(PairingError::Expired)
        );
    }

    #[test]
    fn rejects_duplicate_hello_and_post_trust_mutation() {
        let mut pairing = machine();
        pairing.receive_peer_hello(hello("peer-device"), 2_000).unwrap();
        assert_eq!(
            pairing.receive_peer_hello(hello("other-device"), 2_500),
            Err(PairingError::InvalidState)
        );
        pairing.approve_local(3_000).unwrap();
        pairing.record_verified_peer_approval("peer-device", 4_000).unwrap();
        assert_eq!(pairing.approve_local(5_000), Err(PairingError::InvalidState));
    }

    #[test]
    fn rejects_invalid_ttl() {
        assert_eq!(
            PairingMachine::new("local-device", 1_000, 1_000).err(),
            Some(PairingError::InvalidExpiry)
        );
        assert_eq!(
            PairingMachine::new("local-device", 1_000, 400_000).err(),
            Some(PairingError::InvalidExpiry)
        );
    }
}
