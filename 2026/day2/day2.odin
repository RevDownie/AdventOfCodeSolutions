package main

import "core:fmt"
import "core:time"

// Build with -define:TEST=true to run the example from the puzzle instead of the real input
TEST :: #config(TEST, false)

when TEST {
    input_file :: #load("test_day2.txt", string)
} else {
    input_file :: #load("input_day2.txt", string)
}

/// Advent of code - Day 2
///
/// Part 1 - Count the steps to read the input along the infinitely repeating pattern "roygbv", always moving
///          forward to the next occurrence of each character (a repeated character is a full lap of 6)
/// Part 2 - Rearrange the input to maximise the steps. Grouping each colour into one block and ordering the blocks
///          r, v, b, g, y, o (always stepping back one index) is the longest route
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
    counts: [PATTERN_LEN]int
    for c in colours {
        idx := pattern_index[c]
        steps += step_to(prev, idx)
        prev = idx
        counts[idx] += 1
    }

    // Longest route: one block per colour, visited in the order r, v, b, g, y, o. Each repeat in a block is a full
    // lap and each move to the next block is 5 steps (more if a colour is missing)
    longest_steps := 0
    prev = 0
    for idx in ([PATTERN_LEN]int{0, 5, 4, 3, 2, 1}) {
        if counts[idx] > 0 {
            longest_steps += step_to(prev, idx) + (counts[idx] - 1) * PATTERN_LEN
            prev = idx
        }
    }

    return steps, longest_steps
}

// Forward steps (1..6) from one index of the pattern to the next occurrence of another
step_to :: #force_inline proc(from, to: int) -> int {
    return (to - from + PATTERN_LEN - 1) % PATTERN_LEN + 1
}
