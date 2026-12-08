package main

import "core:fmt"
import "core:strings"
import "core:time"

// Build with -define:TEST=true to run the example from the puzzle instead of the real input
TEST :: #config(TEST, false)

when TEST {
    input_file :: #load("test_day7.txt", string)
} else {
    input_file :: #load("input_day7.txt", string)
}

/// Advent of code - Day 7
///
/// Part 1 - Location of the SHOVEL
/// Part 2 - TODO
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d,%d, Part 2: %d, ms: %f\n", result_1.x, result_1.y, result_2, time.duration_milliseconds(duration))
}

Kind :: enum u8 { At, From, Between }

// One instruction. A name can have several (only the resolvable one counts), chained through next
Definition :: struct {
    kind: Kind,
    a, b: int, // names this depends on (From uses a, Between uses a and b)
    pos:  [2]int, // At: absolute position, From: offset
    next: int, // next definition of the same name or -1
}

State :: enum u8 { Unvisited, Resolving, Resolved, Unresolvable }

Locations :: struct {
    defs:     [dynamic]Definition,
    first:    [dynamic]int, // per name: first definition or -1
    position: [dynamic][2]int,
    state:    [dynamic]State,
}

intern :: proc(ids: ^map[string]int, locations: ^Locations, name: string) -> int {
    id, found := ids[name]
    if !found {
        id = len(locations.first)
        ids[name] = id
        append(&locations.first, -1)
        append(&locations.position, [2]int{})
        append(&locations.state, State.Unvisited)
    }
    return id
}

parse_pair :: proc(text: string) -> [2]int {
    parts := strings.split(text, ",", context.temp_allocator)
    return {parse_signed(parts[0]), parse_signed(parts[1])}
}

parse_signed :: proc(text: string) -> int {
    sign := 1
    value := 0
    for c in transmute([]u8)text {
        switch c {
        case '-': sign = -1
        case '+':
        case: value = value * 10 + int(c - '0')
        }
    }
    return sign * value
}

// Names are interned to ids, newest definition goes to the front of that name's chain
parse :: proc(data: string, ids: ^map[string]int, locations: ^Locations) {
    rest := data
    for line in strings.split_lines_iterator(&rest) {
        words := strings.split(line, " ", context.temp_allocator)
        id := intern(ids, locations, words[0])
        def := Definition{next = locations.first[id]}
        switch words[2] {
        case "at":
            def.kind = .At
            def.pos = parse_pair(words[3])
        case "between":
            def.kind = .Between
            def.a = intern(ids, locations, words[3])
            def.b = intern(ids, locations, words[5])
        case:
            def.kind = .From
            def.pos = parse_pair(words[2])
            def.a = intern(ids, locations, words[4])
        }
        locations.first[id] = len(locations.defs)
        append(&locations.defs, def)
    }
}

// Works backwards from the wanted name so only what it depends on is ever visited.
// Definitions that lead to unknown names or cycles are skipped for the next candidate
resolve :: proc(locations: ^Locations, id: int) -> bool {
    switch locations.state[id] {
    case .Resolved: return true
    case .Resolving, .Unresolvable: return false
    case .Unvisited:
    }

    locations.state[id] = .Resolving
    for d := locations.first[id]; d != -1; d = locations.defs[d].next {
        def := locations.defs[d]
        switch def.kind {
        case .At:
            locations.position[id] = def.pos
        case .From:
            if !resolve(locations, def.a) { continue }
            locations.position[id] = locations.position[def.a] + def.pos
        case .Between:
            if !resolve(locations, def.a) || !resolve(locations, def.b) { continue }
            locations.position[id] = (locations.position[def.a] + locations.position[def.b]) / 2
        }
        locations.state[id] = .Resolved
        return true
    }
    locations.state[id] = .Unresolvable
    return false
}

run :: proc(data: string) -> ([2]int, int) {
    defer free_all(context.temp_allocator)

    ids := make(map[string]int, context.temp_allocator)
    locations := Locations {
        defs     = make([dynamic]Definition, context.temp_allocator),
        first    = make([dynamic]int, context.temp_allocator),
        position = make([dynamic][2]int, context.temp_allocator),
        state    = make([dynamic]State, context.temp_allocator),
    }
    parse(data, &ids, &locations)

    shovel := ids["SHOVEL"]
    resolve(&locations, shovel)
    return locations.position[shovel], 0
}
