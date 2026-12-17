//! Helpers shared by the differential tests' Rust halves.

/// Bytes in hex, two digits each, as the Lean halves' `hex` prints them.
pub fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}
