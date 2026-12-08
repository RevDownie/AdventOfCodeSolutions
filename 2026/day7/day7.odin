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
/// Part 2 - Location of the X, solved as a linear system as it hangs off names that are never given a position
///
main :: proc() {
    start_time := time.now()
    result_1, result_2 := run(input_file)
    duration := time.diff(start_time, time.now())

    fmt.printf("Part 1: %d,%d, Part 2: %d,%d, ms: %f\n", result_1.x, result_1.y, result_2.x, result_2.y, time.duration_milliseconds(duration))
}

Kind :: enum u8 { At, From, Between }

// One instruction. A name can have several (only the resolvable one counts), chained through next
Definition :: struct {
    name: int,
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
        def := Definition{name = id, next = locations.first[id]}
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

run :: proc(data: string) -> ([2]int, [2]int) {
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
    return locations.position[shovel], solve_position(locations.defs[:], len(locations.first), ids["X"])
}

// Every instruction is a linear equation on positions, so the names that part 1 skipped still carry information.
// "From" links two names at a fixed offset and "at" pins one down, which a union find with offsets absorbs.
// What remains are the "between" equations on the still unpinned groups, solved by Gaussian elimination
Groups :: struct {
    parent: []int, // union find: position[n] = position[parent[n]] + offset[n]
    offset: [][2]int,
    pinned: []bool, // per root: absolute position known
    origin: [][2]int, // per root: absolute position
}

find_root :: proc(groups: ^Groups, n: int) -> (root: int, offset: [2]int) {
    if groups.parent[n] == n { return n, {} }
    parent_root, parent_offset := find_root(groups, groups.parent[n])
    groups.parent[n] = parent_root
    groups.offset[n] += parent_offset
    return parent_root, groups.offset[n]
}

gcd :: proc(a, b: i128) -> i128 {
    x, y := abs(a), abs(b)
    for y != 0 { x, y = y, x % y }
    return x
}

solve_position :: proc(defs: []Definition, name_count: int, wanted: int) -> [2]int {
    groups := Groups {
        parent = make([]int, name_count, context.temp_allocator),
        offset = make([][2]int, name_count, context.temp_allocator),
        pinned = make([]bool, name_count, context.temp_allocator),
        origin = make([][2]int, name_count, context.temp_allocator),
    }
    for i in 0 ..< name_count { groups.parent[i] = i }

    // position[name] = position[from] + pos, linking the two groups
    for def in defs {
        if def.kind != .From { continue }
        root_p, offset_p := find_root(&groups, def.name)
        root_q, offset_q := find_root(&groups, def.a)
        if root_p != root_q {
            groups.parent[root_p] = root_q
            groups.offset[root_p] = offset_q + def.pos - offset_p
        }
    }
    for def in defs {
        if def.kind != .At { continue }
        root, offset := find_root(&groups, def.name)
        groups.pinned[root] = true
        groups.origin[root] = def.pos - offset
    }

    // One unknown per unpinned group
    column := make([]int, name_count, context.temp_allocator)
    unknowns := 0
    for i in 0 ..< name_count {
        root, _ := find_root(&groups, i)
        if root == i && !groups.pinned[i] {
            column[i] = unknowns
            unknowns += 1
        }
    }

    // Row is [coefficients..., rhs x, rhs y] for: 2 * name - a - b = 0
    width := unknowns + 2
    rows := make([dynamic][]i128, context.temp_allocator)
    for def in defs {
        if def.kind != .Between { continue }
        row := make([]i128, width, context.temp_allocator)
        terms := [3]struct{ name: int, weight: i128 }{{def.name, 2}, {def.a, -1}, {def.b, -1}}
        for term in terms {
            root, offset := find_root(&groups, term.name)
            if groups.pinned[root] {
                known := groups.origin[root] + offset
                row[unknowns] -= term.weight * i128(known.x)
                row[unknowns + 1] -= term.weight * i128(known.y)
            } else {
                row[column[root]] += term.weight
                row[unknowns] -= term.weight * i128(offset.x)
                row[unknowns + 1] -= term.weight * i128(offset.y)
            }
        }
        append(&rows, row)
    }

    // Reduce to row echelon form with whole numbers, keeping rows small by dividing out their gcd
    pivot_row := make([]int, unknowns, context.temp_allocator)
    next_row := 0
    for col in 0 ..< unknowns {
        pivot_row[col] = -1
        found := -1
        for r in next_row ..< len(rows) {
            if rows[r][col] != 0 { found = r; break }
        }
        if found == -1 { continue }
        rows[next_row], rows[found] = rows[found], rows[next_row]
        pivot := rows[next_row][col]
        for r in 0 ..< len(rows) {
            factor := rows[r][col]
            if r == next_row || factor == 0 { continue }
            divisor: i128 = 0
            for c in 0 ..< width {
                rows[r][c] = rows[r][c] * pivot - rows[next_row][c] * factor
                divisor = gcd(divisor, rows[r][c])
            }
            if divisor > 1 {
                for c in 0 ..< width { rows[r][c] /= divisor }
            }
        }
        pivot_row[col] = next_row
        next_row += 1
    }

    // The wanted group's row only mentions itself if the other equations pin it down
    root, offset := find_root(&groups, wanted)
    if groups.pinned[root] { return groups.origin[root] + offset }
    row := rows[pivot_row[column[root]]]
    coefficient := row[column[root]]
    return {int(row[unknowns] / coefficient), int(row[unknowns + 1] / coefficient)} + offset
}
