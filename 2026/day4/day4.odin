package main

import "core:fmt"
import "core:math/bits"
import "core:time"

input_file :: #load("input_day4.txt", string)

/// Advent of code - Day 4
///
/// Part 1 - Find the shortest repeating instruction list that can reprint each damaged barcode (? matches any
///          colour) and sum their lengths
///
///          A period p fails when two known colours that are a multiple of p apart differ, so every such pair
///          rules out all the divisors of the gap between them. The answer is the first period not ruled out
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

// Longest barcode that fits the bitmask of ruled out periods
MAX_LENGTH :: 64

run :: proc(data: string) -> (int, int) {
    // Bit (p - 1) of divisor_masks[d] is set when p divides d
    divisor_masks: [MAX_LENGTH]u64
    for d in 1 ..< MAX_LENGTH {
        for p in 1 ..= d {
            if d % p == 0 {
                divisor_masks[d] |= 1 << uint(p - 1)
            }
        }
    }

    // Assumes every barcode, including the last, is followed by a single '\n'
    total := 0
    start := 0
    for start < len(data) {
        end := start
        for data[end] != '\n' {
            end += 1
        }
        total += shortest_period(data[start:end], &divisor_masks)
        start = end + 1
    }

    return total, 0
}

shortest_period :: proc(barcode: string, divisor_masks: ^[MAX_LENGTH]u64) -> int {
    // Every pair of known but different colours rules out each period that divides the gap between them
    ruled_out: u64
    for a, i in transmute([]u8)barcode {
        if a == '?' {
            continue
        }
        for b, j in transmute([]u8)barcode[i + 1:] {
            if b != '?' && b != a {
                ruled_out |= divisor_masks[j + 1]
            }
        }
    }

    // The first clear bit is the shortest period that is still allowed. The full length is never ruled out
    return int(bits.count_trailing_zeros(~ruled_out)) + 1
}
