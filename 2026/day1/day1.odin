package main

import "core:fmt"
import "core:time"

// Build with -define:TEST=true to run the example from the puzzle instead of the real input
TEST :: #config(TEST, false)

when TEST {
    input_file :: #load("test_day1.txt", string)
} else {
    input_file :: #load("input_day1.txt", string)
}

/// Advent of code - Day 1
///
/// Part 1 - Multiply together the 3 numbers that appear most frequently (max number is 999)
/// Part 2 - Multiply together the 3 numbers that appear least frequently
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

run :: proc(data: string) -> (int, int) {
    // Pass 1: count occurrences of every number by walking the raw bytes
    // Assumes one number per line and that every number (including the last) is followed by a single '\n'
    counts: [1000]u32
    number := 0
    for b in transmute([]u8)data {
        if b >= '0' {
            number = number * 10 + int(b - '0')
        } else {
            counts[number] += 1
            number = 0
        }
    }

    // Pass 2: track the 3 most frequent (best first) and the 3 least frequent (rarest first) numbers
    top_counts: [3]u32
    top_values: [3]int
    low_counts: [3]u32 = max(u32)
    low_values: [3]int
    for count, value in counts {
        if count == 0 {
            continue
        }

        if count > top_counts[2] {
            for slot in 0 ..< 3 {
                if count > top_counts[slot] {
                    // Shift lower slots down to make room
                    for i := 2; i > slot; i -= 1 {
                        top_counts[i] = top_counts[i - 1]
                        top_values[i] = top_values[i - 1]
                    }
                    top_counts[slot] = count
                    top_values[slot] = value
                    break
                }
            }
        }

        if count < low_counts[2] {
            for slot in 0 ..< 3 {
                if count < low_counts[slot] {
                    for i := 2; i > slot; i -= 1 {
                        low_counts[i] = low_counts[i - 1]
                        low_values[i] = low_values[i - 1]
                    }
                    low_counts[slot] = count
                    low_values[slot] = value
                    break
                }
            }
        }
    }

    part1 := top_values[0] * top_values[1] * top_values[2]
    part2 := low_values[0] * low_values[1] * low_values[2]
    return part1, part2
}
