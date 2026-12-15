-- Hand-made test fixture in the builder language of the Forever data (profession files of 2026-12; not real data).
local _MAP = {
	TEST_VALE = 1460;
	TEST_HILLS = 1461;
};
for mapConst, mapID in pairs(_MAP) do
	_G[mapConst] = mapID;
	MAP[mapConst] = mapID;
end
