-- hand-made test fixture, not real data: the trade camp's crates
root(ROOTS.ExpansionFeatures, {
	n(TRADE_LOGISTICS, {
		groups = {
			n(WAYLAID_CRATES_HEADER, {
				n(QUESTS, {
					q(91899, {	-- A Sealed Crate
						qs = 248765,	-- Sealed Apprentice Crate (QS!)
						aqd = {
							qg = 256390,	-- Marcy Baker <Inventory Intake>
							coord = { 9.75, 71.02, MAP.TEST_VALE },
						},
						hqd = {
							qg = 256386,	-- Dokimi <Inventory Intake>
							coord = { 50.15, 29.35, MAP.TEST_VALE },
						},
						repeatable = true,
						groups = {
							currency(3402),	-- Merchant's Favor x5
						},
					}),
					q(91903, {	-- A Sealed Crate
						qs = 248770,	-- Sealed Apprentice Crate (QS!)
						aqd = {
							qg = 256390,	-- Marcy Baker <Inventory Intake>
							coord = { 9.75, 71.02, MAP.TEST_VALE },
						},
						hqd = {
							qg = 256386,	-- Dokimi <Inventory Intake>
							coord = { 50.15, 29.35, MAP.TEST_VALE },
						},
						repeatable = true,
						groups = {
							currency(3402),	-- Merchant's Favor x10
						},
					}),
					q(93862, {	-- Crate Return (no favor: left out)
						qg = 256390,	-- Marcy Baker <Inventory Intake>
					}),
					q(98247, {	-- Shipping Label (A)
						qs = 280179,	-- Shipping Label (QS!)
						qg = 256390,	-- Marcy Baker <Inventory Intake>
						coord = { 9.6, 71.0, MAP.TEST_VALE },
						races = ALLIANCE_ONLY,
						lvl = 10,
						groups = {
							currency(3402),	-- Merchant's Favor x50
						},
					}),
					q(100360, {	-- You're Hired! (A)
						sourceQuest = 98247,	-- Shipping Label (A)
						qg = 256390,	-- Marcy Baker <Inventory Intake>
						coord = { 9.6, 71.0, MAP.TEST_VALE },
						races = ALLIANCE_ONLY,
						groups = {
							currency(3402),	-- Merchant's Favor x25
						},
					}),
				}),
				n(GATHERING_HEADER, {
					i(248682, {	-- Waylaid Crate: Apprentice Herbs
						i(248765),	-- Sealed Apprentice Crate
					}),
				}),
				n(createHeader({	-- Crafted
					readable = "Crafted",
				}), {
					i(248702, {	-- Waylaid Crate: Apprentice Fabrics
						i(248770),	-- Sealed Apprentice Crate
					}),
				}),
			}),
		},
	}),
});
