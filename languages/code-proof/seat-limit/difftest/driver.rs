// Native driver for the native-run check: lib.rs (copied unchanged into
// the run directory) on every case of cases.txt. Prints
// "[members seats] => r left" with r = -1 for None, n for Some(n), or
// "=> FAULT" if either call panics. Build profile is chosen by run.sh.
#[path = "../lib.rs"]
#[allow(dead_code)]
mod seat_limit;

use std::panic;

fn main() {
    let path = std::env::args().nth(1).expect("usage: driver cases.txt");
    let text = std::fs::read_to_string(path).unwrap();
    panic::set_hook(Box::new(|_| {}));
    for line in text.lines().filter(|l| !l.starts_with('#')) {
        let mut it = line.split_whitespace();
        let members: u32 = it.next().unwrap().parse().unwrap();
        let seats: u32 = it.next().unwrap().parse().unwrap();
        let res = panic::catch_unwind(|| {
            let r = match seat_limit::reserve_seat(members, seats) {
                Some(n) => n as i64,
                None => -1,
            };
            let left = seat_limit::seats_left(members, seats);
            (r, left)
        });
        match res {
            Ok((r, left)) => println!("[{} {}] => {} {}", members, seats, r, left),
            Err(_) => println!("[{} {}] => FAULT", members, seats),
        }
    }
}
