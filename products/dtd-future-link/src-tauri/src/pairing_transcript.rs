//! Canonical, versioned pairing transcript and peer-approval verification.
//!
//! The caller must persist nonce replay state and obtain explicit local approval.
//! This module only constructs the exact bytes that both peers must sign/verify.

use crate::protocol::{DeviceHello, PROTOCOL_VERSION};
use p256::ecdsa::{signature::Verifier, Signature, VerifyingKey};
use sha2::{Digest, Sha256};

const TRANSCRIPT_DOMAIN: &[u8] = b"DTD-FUTURE-LINK/PAIRING-APPROVAL/v1";
const NONCE_BYTES: usize = 32;

#[derive(Debug, Clone, PartialEq, Eq)]
pub enum TranscriptError {
    UnsupportedProtocol,
    SameDevice,
    InvalidDeviceId,
    InvalidPublicKey,
    DeviceIdPublicKeyMismatch,
    InvalidNonce,
    InvalidCapability,
    InvalidSignature,
}

fn decode_hex(value: &str) -> Option<Vec<u8>> {
    if value.len() % 2 != 0 { return None; }
    value.as_bytes().chunks_exact(2).map(|pair| {
        let digit = |c: u8| -> Option<u8> {
            match c {
                b'0'..=b'9' => Some(c - b'0'),
                b'a'..=b'f' => Some(c - b'a' + 10),
                b'A'..=b'F' => Some(c - b'A' + 10),
                _ => None,
            }
        };
        Some((digit(pair[0])? << 4) | digit(pair[1])?)
    }).collect()
}

fn put_field(out: &mut Vec<u8>, value: &[u8]) {
    out.extend_from_slice(&(value.len() as u32).to_be_bytes());
    out.extend_from_slice(value);
}

fn validate_hello(hello: &DeviceHello) -> Result<Vec<u8>, TranscriptError> {
    if hello.protocol_version != PROTOCOL_VERSION {
        return Err(TranscriptError::UnsupportedProtocol);
    }
    if hello.device_id.is_empty() {
        return Err(TranscriptError::InvalidDeviceId);
    }
    let public_key_bytes = decode_hex(&hello.public_key_hex)
        .ok_or(TranscriptError::InvalidPublicKey)?;
    if public_key_bytes.len() != 65 {
        return Err(TranscriptError::InvalidPublicKey);
    }
    let verifying_key = VerifyingKey::from_sec1_bytes(&public_key_bytes)
        .map_err(|_| TranscriptError::InvalidPublicKey)?;
    let canonical_key = verifying_key.to_encoded_point(false);
    if canonical_key.as_bytes() != public_key_bytes.as_slice() {
        return Err(TranscriptError::InvalidPublicKey);
    }
    let expected_id = hex_encode(&Sha256::digest(canonical_key.as_bytes())[..16]);
    if !hello.device_id.eq_ignore_ascii_case(&expected_id) {
        return Err(TranscriptError::DeviceIdPublicKeyMismatch);
    }
    let nonce = decode_hex(&hello.nonce_hex).ok_or(TranscriptError::InvalidNonce)?;
    if nonce.len() != NONCE_BYTES {
        return Err(TranscriptError::InvalidNonce);
    }
    if hello.capabilities.len() > 32 || hello.capabilities.iter().any(|cap| {
        cap.is_empty() || cap.len() > 64 ||
        !cap.bytes().all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
    }) {
        return Err(TranscriptError::InvalidCapability);
    }
    let mut capabilities = hello.capabilities.clone();
    capabilities.sort();
    if capabilities.windows(2).any(|pair| pair[0] == pair[1]) {
        return Err(TranscriptError::InvalidCapability);
    }
    Ok(canonical_key.as_bytes().to_vec())
}

/// Returns deterministic bytes for one peer's approval of the same two-device
/// transcript. Device records are ordered by device ID, never by connection role.
pub fn pairing_approval_challenge(
    first: &DeviceHello,
    second: &DeviceHello,
    approving_device_id: &str,
) -> Result<Vec<u8>, TranscriptError> {
    if first.device_id.eq_ignore_ascii_case(&second.device_id) {
        return Err(TranscriptError::SameDevice);
    }
    let first_key = validate_hello(first)?;
    let second_key = validate_hello(second)?;
    let mut peers = vec![(first, first_key), (second, second_key)];
    peers.sort_by(|a, b| a.0.device_id.to_ascii_lowercase().cmp(&b.0.device_id.to_ascii_lowercase()));
    if !peers.iter().any(|(hello, _)| hello.device_id.eq_ignore_ascii_case(approving_device_id)) {
        return Err(TranscriptError::InvalidDeviceId);
    }

    let mut out = Vec::with_capacity(512);
    put_field(&mut out, TRANSCRIPT_DOMAIN);
    out.extend_from_slice(&PROTOCOL_VERSION.to_be_bytes());
    for (hello, public_key) in peers {
        put_field(&mut out, hello.device_id.to_ascii_lowercase().as_bytes());
        put_field(&mut out, &public_key);
        put_field(&mut out, &decode_hex(&hello.nonce_hex).ok_or(TranscriptError::InvalidNonce)?);
        let mut capabilities = hello.capabilities.clone();
        capabilities.sort();
        out.extend_from_slice(&(capabilities.len() as u32).to_be_bytes());
        for capability in capabilities {
            put_field(&mut out, capability.as_bytes());
        }
    }
    put_field(&mut out, approving_device_id.to_ascii_lowercase().as_bytes());
    Ok(out)
}

/// Verifies a raw 64-byte P-256 ECDSA signature over the canonical approval
/// challenge. The signature is bound to both identities, both nonces,
/// negotiated protocol version, capabilities and the approving peer.
pub fn verify_peer_approval_signature(
    approving_peer: &DeviceHello,
    other_peer: &DeviceHello,
    signature_hex: &str,
) -> Result<bool, TranscriptError> {
    let challenge = pairing_approval_challenge(
        approving_peer,
        other_peer,
        &approving_peer.device_id,
    )?;
    let public_key = decode_hex(&approving_peer.public_key_hex)
        .ok_or(TranscriptError::InvalidPublicKey)?;
    let verifying_key = VerifyingKey::from_sec1_bytes(&public_key)
        .map_err(|_| TranscriptError::InvalidPublicKey)?;
    let signature_bytes = decode_hex(signature_hex).ok_or(TranscriptError::InvalidSignature)?;
    let signature = Signature::from_slice(&signature_bytes)
        .map_err(|_| TranscriptError::InvalidSignature)?;
    Ok(verifying_key.verify(&challenge, &signature).is_ok())
}

fn hex_encode(bytes: &[u8]) -> String {
    const HEX: &[u8; 16] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        out.push(HEX[(byte >> 4) as usize] as char);
        out.push(HEX[(byte & 0x0f) as usize] as char);
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;
    use p256::ecdsa::{signature::Signer, SigningKey};

    fn hello(secret: u8, nonce: u8, capabilities: Vec<&str>) -> (DeviceHello, SigningKey) {
        let key = SigningKey::from_slice(&[secret; 32]).unwrap();
        let public_key = key.verifying_key().to_encoded_point(false);
        let id = hex_encode(&Sha256::digest(public_key.as_bytes())[..16]);
        (DeviceHello {
            protocol_version: PROTOCOL_VERSION,
            device_id: id,
            public_key_hex: hex_encode(public_key.as_bytes()),
            nonce_hex: hex_encode(&[nonce; NONCE_BYTES]),
            capabilities: capabilities.into_iter().map(str::to_owned).collect(),
        }, key)
    }

    #[test]
    fn transcript_is_independent_of_peer_argument_order_and_capability_order() {
        let (mut a, _) = hello(1, 7, vec!["file-transfer", "clipboard"]);
        let (b, _) = hello(2, 8, vec!["file-transfer"]);
        let first = pairing_approval_challenge(&a, &b, &a.device_id).unwrap();
        a.capabilities.reverse();
        let second = pairing_approval_challenge(&b, &a, &a.device_id).unwrap();
        assert_eq!(first, second);
    }

    #[test]
    fn verifies_peer_signature_and_rejects_transcript_tampering() {
        let (a, key_a) = hello(1, 7, vec!["file-transfer"]);
        let (b, _) = hello(2, 8, vec!["file-transfer"]);
        let challenge = pairing_approval_challenge(&a, &b, &a.device_id).unwrap();
        let signature: Signature = key_a.sign(&challenge);
        let signature_hex = hex_encode(&signature.to_bytes());
        assert_eq!(verify_peer_approval_signature(&a, &b, &signature_hex), Ok(true));

        let (changed_b, _) = hello(2, 9, vec!["file-transfer"]);
        assert_eq!(verify_peer_approval_signature(&a, &changed_b, &signature_hex), Ok(false));
    }

    #[test]
    fn rejects_duplicate_capabilities_and_identity_mismatch() {
        let (mut a, _) = hello(1, 7, vec!["file-transfer", "file-transfer"]);
        let (b, _) = hello(2, 8, vec!["file-transfer"]);
        assert_eq!(
            pairing_approval_challenge(&a, &b, &a.device_id),
            Err(TranscriptError::InvalidCapability)
        );
        a.capabilities = vec!["file-transfer".into()];
        a.device_id = "00000000000000000000000000000000".into();
        assert_eq!(
            pairing_approval_challenge(&a, &b, &a.device_id),
            Err(TranscriptError::DeviceIdPublicKeyMismatch)
        );
    }
}
