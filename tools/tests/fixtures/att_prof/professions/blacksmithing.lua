-- hand-made test fixture, not real data: a specialisation quest whose level and rank the group shares
profession(BLACKSMITHING, {
	n(QUESTS, sharedData({
		lvl = 40,
		learnedAt = 225,
	}, {
		q(5284, {	-- The Way of the Weaponsmith [A]
			qg = 80803,	-- Brikk
			coord = { 49.8, 45.0, MAP.TEST_VALE },
			cost = {
				{ "i", 3853, 4 },	-- Moonsteel Broadsword
				{ "i", 7941, 2 },	-- Heavy Mithril Axe
			},
			races = ALLIANCE_ONLY,
		}),
	})),
});
