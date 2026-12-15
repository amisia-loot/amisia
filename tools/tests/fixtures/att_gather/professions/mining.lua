-- Hand-made test fixture in the builder language of the Forever data (profession files of 2026-12; not real data).
profession(MINING, {
	header(HEADERS.SpellWithRank, 2575, {	-- Mining (Apprentice)
		groups = {
			r(2575, {	-- Mining (Apprentice)
				lvl = 5,
				rank = 1,
			}),
		},
	}),
	n(GATHERING_HEADER, sharedData({ requireSkill = MINING }, {
		o(91001, {	-- Test Vein
			maps = {
				MAP.TEST_VALE,
				MAP.TEST_HILLS,
			},
			sym = gather(
				64001,	-- Test Ore
				64002	-- Test Stone
			),
		}),
		o(91002, {	-- Test Vein (one cave)
			coord = { 20.7, 27.0, MAP.TEST_HILLS },
			maps = { MAP.TEST_HILLS },
			sym = gather(
				64001	-- Test Ore
			),
		}),
	})),
})
