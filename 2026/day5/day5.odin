package main

import "core:fmt"
import "core:slice"
import "core:time"

input_file :: #load("input_day5.txt", string)

/// Advent of code - Day 5
///
/// Part 1 - Press at most 3 buttons on a microwave starting from 0 and sum every distinct number that can be reached
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d, Part 2: %d, ms: %f\n", result_1, result_2, time.duration_milliseconds(duration))
}

MAX_PRESSES :: 3

ButtonKind :: enum {
    Append,
    Multiply,
    Divide,
    Replace,
    Octal,
    Backspace,
}

// Append: a is the number and b is the power of ten that shifts the display along by its digits
// Multiply and Divide: a is the number
// Replace: every digit a becomes digit b
Button :: struct {
    kind: ButtonKind,
    a, b: int,
}

run :: proc(data: string) -> (int, int) {
    buttons := parse(data)
    defer delete(buttons)

    // Every sequence of presses and the number it leaves on the screen
    reached: [dynamic]int
    defer delete(reached)
    press_all(buttons[:], 0, MAX_PRESSES, &reached)

    // Sum each distinct number once
    slice.sort(reached[:])
    sum := 0
    previous := -1
    for value in reached {
        if value != previous {
            sum += value
        }
        previous = value
    }

    return sum, 0
}

// Assumes a single line of space separated buttons in square brackets with single digit replace values, followed by '\n'
parse :: proc(data: string) -> (buttons: [dynamic]Button) {
    i := 0
    for i < len(data) {
        if data[i] != '[' {
            i += 1
            continue
        }
        start := i + 1
        end := start
        for data[end] != ']' {
            end += 1
        }
        token := data[start:end]
        i = end + 1

        switch token[0] {
        case 'o':
            append(&buttons, Button{kind = .Octal})
        case 'b':
            append(&buttons, Button{kind = .Backspace})
        case '*':
            append(&buttons, Button{kind = .Multiply, a = parse_number(token[1:])})
        case '/':
            append(&buttons, Button{kind = .Divide, a = parse_number(token[1:])})
        case:
            if len(token) > 1 && token[1] == '-' {
                append(&buttons, Button{kind = .Replace, a = int(token[0] - '0'), b = int(token[3] - '0')})
            } else {
                power := 1
                for _ in token {
                    power *= 10
                }
                append(&buttons, Button{kind = .Append, a = parse_number(token), b = power})
            }
        }
    }
    return
}

parse_number :: proc(text: string) -> int {
    number := 0
    for c in transmute([]u8)text {
        number = number * 10 + int(c - '0')
    }
    return number
}

press_all :: proc(buttons: []Button, value, presses_left: int, reached: ^[dynamic]int) {
    append(reached, value)
    if presses_left == 0 {
        return
    }
    for button in buttons {
        press_all(buttons, press(button, value), presses_left - 1, reached)
    }
}

press :: proc(button: Button, value: int) -> int {
    switch button.kind {
    case .Append:
        // Appending to 0 replaces it
        return value == 0 ? button.a : value * button.b + button.a
    case .Multiply:
        return value * button.a
    case .Divide:
        return value / button.a
    case .Replace:
        if value == 0 {
            return button.a == 0 ? button.b : 0
        }
        result := 0
        place := 1
        for v := value; v > 0; v /= 10 {
            digit := v % 10
            result += (digit == button.a ? button.b : digit) * place
            place *= 10
        }
        return result
    case .Octal:
        // The digits of the octal representation read as a decimal number
        result := 0
        place := 1
        for v := value; v > 0; v /= 8 {
            result += (v % 8) * place
            place *= 10
        }
        return result
    case .Backspace:
        return value / 10
    }
    return value
}
