// Native replay of the negative-control witness on the VARIANT source
// (lib.rs in this run directory, guard `members <= seats`):
// reserve_seat(1, 1) must refuse a full plan (None) but the variant
// admits, returning Some(2) = Some(seats + 1). This test therefore
// fails, which breeze_replay.py classifies as reproduced. It says
// nothing about the original code, where reserve_seat(1, 1) is None.
#[path = "lib.rs"]
#[allow(dead_code)]
mod seat_limit;

#[test]
fn full_plan_refuses() {
    assert_eq!(seat_limit::reserve_seat(1, 1), None);
}
