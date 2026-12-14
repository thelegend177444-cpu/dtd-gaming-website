use p256::ecdsa::{signature::{Signer, Verifier}, Signature, SigningKey, VerifyingKey};
use rand_core::OsRng;
use serde::Serialize;
use sha2::{Digest, Sha256};

const KEYRING_SERVICE: &str = "com.dtdgaming.futurelink";
const IDENTITY_ACCOUNT: &str = "device-identity-p256-v1";

#[derive(Serialize)]
pub struct DeviceIdentity {
    pub device_id: String,
    pub public_key_hex: String,
    pub algorithm: &'static str,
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

fn hex_decode(value: &str) -> Result<Vec<u8>, String> {
    if value.len() % 2 != 0 { return Err("Hex input must have an even number of characters.".into()); }
    value.as_bytes().chunks_exact(2).map(|pair| {
        let digit = |c: u8| -> Result<u8, String> {
            match c {
                b'0'..=b'9' => Ok(c - b'0'),
                b'a'..=b'f' => Ok(c - b'a' + 10),
                b'A'..=b'F' => Ok(c - b'A' + 10),
                _ => Err("Invalid hexadecimal input.".into()),
            }
        };
        Ok((digit(pair[0])? << 4) | digit(pair[1])?)
    }).collect()
}

fn signing_key() -> Result<SigningKey, String> {
    let entry = keyring::Entry::new(KEYRING_SERVICE, IDENTITY_ACCOUNT)
        .map_err(|e| format!("Secure credential store unavailable: {e}"))?;
    let secret = match entry.get_password() {
        Ok(value) => hex_decode(&value)?,
        Err(keyring::Error::NoEntry) => {
            let key = SigningKey::random(&mut OsRng);
            let encoded = hex_encode(&key.to_bytes());
            entry.set_password(&encoded)
                .map_err(|e| format!("Could not save device identity securely: {e}"))?;
            key.to_bytes().to_vec()
        }
        Err(e) => return Err(format!("Could not read device identity: {e}")),
    };
    SigningKey::from_slice(&secret).map_err(|_| "Stored device identity is invalid; it was not replaced.".into())
}

pub fn get_or_create_device_identity() -> Result<DeviceIdentity, String> {
    let key = signing_key()?;
    let public_key = key.verifying_key().to_encoded_point(false);
    let digest = Sha256::digest(public_key.as_bytes());
    Ok(DeviceIdentity {
        device_id: hex_encode(&digest[..16]),
        public_key_hex: hex_encode(public_key.as_bytes()),
        algorithm: "ECDSA-P256-SHA256",
    })
}

pub fn sign_pairing_challenge(challenge_hex: String) -> Result<String, String> {
    let challenge = hex_decode(&challenge_hex)?;
    if !(32..=256).contains(&challenge.len()) {
        return Err("Pairing challenge must contain 32 to 256 bytes.".into());
    }
    let key = signing_key()?;
    let signature: Signature = key.sign(&challenge);
    Ok(hex_encode(&signature.to_bytes()))
}

pub fn verify_peer_signature(public_key_hex: String, challenge_hex: String, signature_hex: String) -> Result<bool, String> {
    let public_key = hex_decode(&public_key_hex)?;
    let challenge = hex_decode(&challenge_hex)?;
    let signature = hex_decode(&signature_hex)?;
    if !(32..=256).contains(&challenge.len()) { return Err("Pairing challenge must contain 32 to 256 bytes.".into()); }
    let verifying_key = VerifyingKey::from_sec1_bytes(&public_key).map_err(|_| "Peer public key is invalid.".to_string())?;
    let signature = Signature::from_slice(&signature).map_err(|_| "Peer signature is invalid.".to_string())?;
    Ok(verifying_key.verify(&challenge, &signature).is_ok())
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn p256_identity_signature_round_trip() {
        let key = SigningKey::random(&mut OsRng);
        let challenge = [42u8; 32];
        let signature: Signature = key.sign(&challenge);
        assert!(key.verifying_key().verify(&challenge, &signature).is_ok());
        assert!(key.verifying_key().verify(&[41u8; 32], &signature).is_err());
    }

    #[test]
    fn hex_round_trip_and_rejects_bad_input() {
        let input = [0x00, 0x1f, 0xa5, 0xff];
        assert_eq!(hex_decode(&hex_encode(&input)).unwrap(), input);
        assert!(hex_decode("xyz").is_err());
    }
}
