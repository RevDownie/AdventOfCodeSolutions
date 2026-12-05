package main

import "core:fmt"
import "core:time"

input_file :: #load("input_day1.txt", string)

/// Advent of code - Day 1
///
/// Part 1 - Multiply together the 3 numbers that appear most frequently (max number is 999)
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1 := part1(input_file)
    result_2 := part2(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

part1 :: proc(data: string) -> int {
    // Pass 1: count occurrences of every number by walking the raw bytes
    counts: [1000]u32
    number := 0
    in_number := false
    for b in transmute([]u8)data {
        if b >= '0' {
            number = number * 10 + int(b - '0')
            in_number = true
        } else if in_number {
            counts[number] += 1
            number = 0
            in_number = false
        }
    }
    if in_number {
        counts[number] += 1
    }

    // Pass 2: track the 3 most frequent numbers, best first
    top_counts: [3]u32
    top_values: [3]int
    for count, value in counts {
        if count <= top_counts[2] {
            continue
        }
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

    return top_values[0] * top_values[1] * top_values[2]
}

part2 :: proc(data: string) -> int {
    return 0
}
