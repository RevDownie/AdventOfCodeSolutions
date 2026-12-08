package main

import "core:fmt"
import "core:math/bits"
import "core:time"

// Build with -define:TEST=true to run the example from the puzzle instead of the real input
TEST :: #config(TEST, false)

when TEST {
    input_file :: #load("test_day4.txt", string)
} else {
    input_file :: #load("input_day4.txt", string)
}

/// Advent of code - Day 4
///
/// Part 1 - Find the shortest repeating instruction list that can reprint each damaged barcode (? matches any
///          colour) and sum their lengths
///
///          A period p fails when two known colours that are a multiple of p apart differ, so every such pair
///          rules out all the divisors of the gap between them. The answer is the first period not ruled out
/// Part 2 - The input is really one long barcode (newlines removed). Find the shortest repeating instruction list for it
///
///          The ruled out periods can be 20,000 long so rather than a mask per pair we first collect the set of gaps
///          between known but different colours and then rule out any period that has a multiple in that set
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
    return part1(data), part2(data)
}

part1 :: proc(data: string) -> int {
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

    return total
}

colour_index := [256]int {
    'r' = 0,
    'o' = 1,
    'y' = 2,
    'g' = 3,
    'b' = 4,
    'v' = 5,
}

COLOURS :: 6

part2 :: proc(data: string) -> int {
    bytes := transmute([]u8)data

    // The barcode is every byte that is not a newline
    length := 0
    for b in bytes {
        if b != '\n' {
            length += 1
        }
    }

    // A bitset of the positions where each colour is known, and of the known positions that are NOT each colour
    words := (length + 63) / 64
    memory := make([]u64, words * COLOURS * 2 + words)
    defer delete(memory)
    known: [COLOURS][]u64
    other: [COLOURS][]u64
    for c in 0 ..< COLOURS {
        known[c] = memory[(c) * words:][:words]
        other[c] = memory[(COLOURS + c) * words:][:words]
    }
    gaps := memory[COLOURS * 2 * words:][:words]

    pos := 0
    for b in bytes {
        if b == '\n' {
            continue
        }
        if b != '?' {
            known[colour_index[b]][pos >> 6] |= 1 << uint(pos & 63)
        }
        pos += 1
    }
    for w in 0 ..< words {
        all_known: u64
        for c in 0 ..< COLOURS {
            all_known |= known[c][w]
        }
        for c in 0 ..< COLOURS {
            other[c][w] = all_known &~ known[c][w]
        }
    }

    // Bit d of gaps is set when a known colour has a different known colour exactly d positions after it.
    // Shifting the "other colours" bitset down by i lines every later position up at its distance from i
    for c in 0 ..< COLOURS {
        for w in 0 ..< words {
            bits_left := known[c][w]
            for bits_left != 0 {
                i := w * 64 + int(bits.count_trailing_zeros(bits_left))
                bits_left &= bits_left - 1
                or_shifted_down(gaps, other[c], i)
            }
        }
    }

    // A period is ruled out if any multiple of it is a gap. The full length never is
    for period in 1 ..= length {
        ruled_out := false
        for multiple := period; multiple < length; multiple += period {
            if gaps[multiple >> 6] >> uint(multiple & 63) & 1 != 0 {
                ruled_out = true
                break
            }
        }
        if !ruled_out {
            return period
        }
    }
    return length
}

// dst |= src >> shift, treating the slices as one long bitset
or_shifted_down :: proc(dst, src: []u64, shift: int) {
    word_shift := shift >> 6
    bit_shift := uint(shift & 63)
    for w in 0 ..< len(dst) - word_shift {
        value := src[w + word_shift] >> bit_shift
        if bit_shift != 0 && w + word_shift + 1 < len(src) {
            value |= src[w + word_shift + 1] << (64 - bit_shift)
        }
        dst[w] |= value
    }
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
