// Seat-limit core, TypeScript port for the code-proof flight-lane probe.
// Same decision as languages/keal/seat-limit (Rust) and cert-seat-limit (C),
// in the TypeScript first slice: top-level functions, number only,
// + - and comparisons. Option is encoded as the -1 sentinel.
//
// Domain (Pre): members and seats are safe integers with
// 0 <= members, 0 <= seats, and members + 1 still a safe integer
// (members <= 9007199254740990). Unlike the u32 originals there is no
// wrap or panic: leaving the safe-integer range is the RANGE outcome
// in the model, and real JavaScript would round instead.

function reserveSeat(members: number, seats: number): number {
  if (members < seats) {
    return members + 1;
  }
  return -1;
}

function seatsLeft(members: number, seats: number): number {
  if (members < seats) {
    return seats - members;
  }
  return 0;
}

// lhl-case: reserveSeat [0, 1]
// lhl-case: reserveSeat [1, 1]
// lhl-case: reserveSeat [2, 5]
// lhl-case: reserveSeat [5, 5]
// lhl-case: reserveSeat [6, 5]
// lhl-case: reserveSeat [0, 0]
// lhl-case: reserveSeat [9007199254740990, 9007199254740991]
// lhl-case: reserveSeat [9007199254740991, 9007199254740991]
// lhl-case: seatsLeft [0, 5]
// lhl-case: seatsLeft [3, 5]
// lhl-case: seatsLeft [5, 5]
// lhl-case: seatsLeft [9, 5]
// lhl-case: seatsLeft [0, 9007199254740991]
// lhl-case: seatsLeft [9007199254740990, 9007199254740991]
