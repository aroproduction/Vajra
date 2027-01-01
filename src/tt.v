module src

// Transposition Table Entry Types
pub const tt_exact = 0   // Exact score (PV node)
pub const tt_alpha = 1   // Upper bound (fail-low)
pub const tt_beta  = 2   // Lower bound (fail-high, cut node)
pub const default_hash_mb = 64
pub const max_hash_mb = 256

pub struct TTEntry {
pub mut:
	hash       u64 // Zobrist hash key
	best       u32 // Packed best move; move score is not needed in the TT
	depth      i8  // Search depth
	flag       i8  // tt_exact, tt_alpha, or tt_beta
	score      i16 // Stored score
	age        i8  // Age for replacement scheme
}

pub struct TranspositionTable {
pub mut:
	table []TTEntry
	size  int
	age   i8
}

pub fn new_tt(size_mb int) TranspositionTable {
	entries := if size_mb > 0 {
		(size_mb * 1024 * 1024) / int(sizeof(TTEntry))
	} else {
		0
	}
	return TranspositionTable{
		table: []TTEntry{len: entries}
		size: entries
		age: 0
	}
}

pub fn (mut tt TranspositionTable) resize(size_mb int) {
	unsafe {
		tt.table.free()
	}
	tt = new_tt(size_mb)
}

pub fn (entry TTEntry) best_move() Move {
	return Move{
		from: int(entry.best & 0x3f)
		to: int((entry.best >> 6) & 0x3f)
		promote: int((entry.best >> 12) & 0x7)
		bits: int((entry.best >> 15) & 0x3f)
	}
}

// Clear the transposition table
pub fn (mut tt TranspositionTable) clear() {
	for i in 0 .. tt.size {
		tt.table[i] = TTEntry{}
	}
	tt.age = 0
}

// Increment age (called at the start of each search)
pub fn (mut tt TranspositionTable) new_search() {
	tt.age++
	if tt.age > 100 {
		tt.age = 0
	}
}

// Probe the transposition table
pub fn (tt TranspositionTable) probe(hash u64) ?TTEntry {
	if tt.size == 0 {
		return none
	}
	
	index := int(hash % u64(tt.size))
	entry := tt.table[index]
	
	if entry.hash == hash {
		return entry
	}
	
	return none
}

// Store an entry in the transposition table
pub fn (mut tt TranspositionTable) store(hash u64, depth int, flag int, score int, best Move) {
	if tt.size == 0 {
		return
	}
	
	index := int(hash % u64(tt.size))
	
	// Replacement scheme: always replace if:
	// 1. Slot is empty (hash == 0)
	// 2. Same position (hash match)
	// 3. Deeper search
	// 4. Old entry (different age)
	
	existing := tt.table[index]
	
	should_replace := existing.hash == 0 
		|| existing.hash == hash 
		|| depth >= existing.depth
		|| tt.age != existing.age
	
	if should_replace {
		tt.table[index] = TTEntry{
			hash: hash
			depth: i8(depth)
			flag: i8(flag)
			score: i16(score)
			best: pack_move(best)
			age: tt.age
		}
	}
}

fn pack_move(m Move) u32 {
	return u32(m.from & 0x3f) | (u32(m.to & 0x3f) << 6) | (u32(m.promote & 0x7) << 12) | (u32(m.bits & 0x3f) << 15)
}

// Adjust mate scores when storing/retrieving from TT
// Mate scores are relative to the current ply, so we need to adjust them
pub fn (tt TranspositionTable) adjust_mate_score_from_tt(score int, ply int) int {
	if score > mate_score - 100 {
		return score - ply
	} else if score < -mate_score + 100 {
		return score + ply
	}
	return score
}

pub fn (tt TranspositionTable) adjust_mate_score_to_tt(score int, ply int) int {
	if score > mate_score - 100 {
		return score + ply
	} else if score < -mate_score + 100 {
		return score - ply
	}
	return score
}
