-- hand-made test fixture, not real data: the writs
root(ROOTS.ExpansionFeatures, {
	n(TRADE_LOGISTICS, {
		groups = {
			n(CRAFTSMANS_WRITS_HEADER, {
				groups = {
					n(QUESTS, {
						prof(BLACKSMITHING, {
							q(94220, {	-- Craftsman's Writ: Copper Chain Vest [Journeyman]
								qs = 264020,	-- Craftsman's Writ: Copper Chain Vest (QS!)
								cr = 257281,	-- Sos'mol <Crushridge Runt>
								coord = { 38.4, 61.2, MAP.TEST_VALE },
								cost = { { "i", 3471, 1 } },	-- Copper Chain Vest
								groups = {
									i(284584),	-- Coin Pouch
								},
							}),
							q(94223, {	-- Craftsman's Writ: Silver Skeleton Key [Journeyman]
								qs = 264023,	-- Craftsman's Writ: Silver Skeleton Key (QS!)
								coord = { 26.2, 36.2, MAP.TEST_VALE },
								cost = { { "i", 15869, 1 } },	-- Silver Skeleton Key
								lvl = 20,
							}),
						}),
					}),
				},
			}),
		},
	}),
});
