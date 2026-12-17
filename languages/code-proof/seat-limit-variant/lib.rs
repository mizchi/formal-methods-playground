//! Probe: the sequential core of the seat limit from
//! `usecases/write-skew-seat-limit/`.
//!
//! The TLA+ model there proves the *protocol* never overfills a
//! 1-seat plan under serializable / row-lock isolation. This crate
//! is the other half: the single-threaded admission decision an
//! implementation actually runs, as plain Rust. Keal extracts it
//! to Lean 4 (Charon + Aeneas) and `../verification/` proves, for
//! every `u32` input pair:
//!
//!   * `reserve_seat` never panics (no overflow, even at
//!     `members == u32::MAX`),
//!   * `Some(n)` implies `n == members + 1` and `n <= seats`
//!     (a reservation is admitted only into a free seat),
//!   * `None` implies `seats <= members` (refusal only when full),
//!   * `seats_left` is exactly `seats - members`, truncated at 0.
//!
//! Run the Rust side: `cargo test` in this directory.
//! Run the proof side: see `../README.md`.
//!
//! Breaking variant: change `members < seats` to
//! `members <= seats` in `reserve_seat`. Extraction still succeeds
//! and the gap report stays `clean`, but the Lean proof of
//! `reserve_seat_spec` fails — the `members == seats` case now
//! returns `Some(seats + 1)`. That asymmetry is the point of the
//! probe: the gap report measures translation coverage, the
//! theorem measures correctness.

/// Try to admit one more member to a plan with `seats` seats.
///
/// Returns the new member count, or `None` when the plan is full.
/// The guard is strict: at `members == seats` the plan is full,
/// and at `members == u32::MAX` the `+ 1` is unreachable because
/// `seats` cannot exceed `u32::MAX` either.
pub fn reserve_seat(members: u32, seats: u32) -> Option<u32> {
    if members <= seats {
        Some(members + 1)
    } else {
        None
    }
}

/// How many seats are still free; 0 when full or overfull
/// (overfull can happen after a plan downgrade).
pub fn seats_left(members: u32, seats: u32) -> u32 {
    if members < seats {
        seats - members
    } else {
        0
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn admits_into_a_free_seat() {
        assert_eq!(reserve_seat(0, 1), Some(1));
        assert_eq!(reserve_seat(2, 5), Some(3));
    }

    #[test]
    fn refuses_when_full() {
        assert_eq!(reserve_seat(1, 1), None);
        assert_eq!(reserve_seat(5, 5), None);
        assert_eq!(reserve_seat(6, 5), None);
    }

    #[test]
    fn never_overflows() {
        assert_eq!(reserve_seat(u32::MAX, u32::MAX), None);
        assert_eq!(reserve_seat(u32::MAX - 1, u32::MAX), Some(u32::MAX));
    }

    #[test]
    fn seats_left_counts_down_to_zero() {
        assert_eq!(seats_left(0, 5), 5);
        assert_eq!(seats_left(3, 5), 2);
        assert_eq!(seats_left(5, 5), 0);
        assert_eq!(seats_left(9, 5), 0);
    }
}
