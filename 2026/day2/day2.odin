package main

import "core:fmt"
import "core:time"

input_file :: #load("input_day2.txt", string)

/// Advent of code - Day 2
///
/// Part 1 - Count the steps to read the input along the infinitely repeating pattern "roygbv", always moving
///          forward to the next occurrence of each character (a repeated character is a full lap of 6)
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

PATTERN_LEN :: 6

// Index of each colour within the repeating pattern "roygbv"
pattern_index := [256]int {
    'r' = 0,
    'o' = 1,
    'y' = 2,
    'g' = 3,
    'b' = 4,
    'v' = 5,
}

run :: proc(data: string) -> (int, int) {
    // Assumes the input is a single line followed by a single '\n'
    colours := transmute([]u8)data[:len(data) - 1]

    // Always start on the first 'r'. The step count is the forward distance to the next occurrence,
    // in the range 1..6, so a repeat is a full lap
    steps := 0
    prev := 0
    for c in colours {
        idx := pattern_index[c]
        steps += (idx - prev + PATTERN_LEN - 1) % PATTERN_LEN + 1
        prev = idx
    }

    return steps, 0
}
