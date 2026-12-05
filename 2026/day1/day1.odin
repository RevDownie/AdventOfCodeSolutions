package main

import "core:fmt"
import "core:log"
import "core:strconv"
import "core:strings"
import "core:time"

input_file :: #load("input_day1.txt", string)

/// Advent of code - Day 1
///
/// Part 1 - Multiply together the 3 numbers that appear most frequently (max number is 999)
/// Part 2 - TODO
///
main :: proc() {
    context.logger = log.create_console_logger()
    defer log.destroy_console_logger(context.logger)

    start_time := time.now()
    result_1 := part1(input_file)
    result_2 := part2(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

part1 :: proc(data: string) -> int {
    log.debug("Part 1")

    // Pass 1: count occurrences of every number
    counts: [1000]int
    remaining := data
    for line in strings.split_lines_iterator(&remaining) {
        value, ok := strconv.parse_int(strings.trim_space(line))
        if ok && value >= 0 && value < len(counts) {
            counts[value] += 1
        }
    }

    // Pass 2: track the 3 most frequent numbers, best first
    top_counts: [3]int
    top_values: [3]int
    for count, value in counts {
        if count == 0 {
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
    log.debug("Part 2")
    return 0
}
