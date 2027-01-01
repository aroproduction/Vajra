module main

import src

fn test_tt_entries_fit_budget_and_round_trip_moves() {
	assert sizeof(src.TTEntry) <= 24

	mut tt := src.new_tt(1)
	assert tt.size == (1024 * 1024) / int(sizeof(src.TTEntry))

	best := src.Move{
		from: src.a8
		to: src.b8
		promote: src.queen
		bits: src.m_capture | src.m_promote
		score: 12345
	}
	tt.store(0x123456789abcdef0, 5, src.tt_exact, 42, best)
	entry := tt.probe(0x123456789abcdef0) or { panic('stored TT entry was not found') }
	move := entry.best_move()

	assert move.from == best.from
	assert move.to == best.to
	assert move.promote == best.promote
	assert move.bits == best.bits
	assert move.score == 0
	assert entry.score == 42
}

fn test_tt_resize_releases_and_replaces_table() {
	mut search := src.new_search()
	assert search.tt.size == 0

	search.tt.resize(1)
	assert search.tt.size == (1024 * 1024) / int(sizeof(src.TTEntry))

	search.tt.resize(2)
	assert search.tt.size == (2 * 1024 * 1024) / int(sizeof(src.TTEntry))

	search.tt.resize(0)
	assert search.tt.size == 0
	assert search.tt.table.len == 0
}
