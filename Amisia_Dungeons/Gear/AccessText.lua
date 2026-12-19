-- The texts of the keys' steps (F-266, D-199): what a key opens (opens), the title of a step without a quest
-- (title) and the one line of what to do (desc), by the text keys of tools/forever_dungeon_keys.json, which
-- the generated DungeonData.lua carries. The part Zugang (UI/Pages/JournalParts.lua) shows them; a key
-- missing here shows as itself.
local ADDON, ns = ...
ns.Load(function()
local L = ns.L

ns.ACCESS_TEXT = {
    -- what a key opens
    ["gnomer.door"] = L["Öffnet den Hintereingang von Gnomeregan (die Werkstatt)."],
    ["sm.armory"] = L["Öffnet die Tür der Waffenkammer (und die der Kathedrale)."],
    ["sm.cath"] = L["Öffnet die Tür der Kathedrale (und die der Waffenkammer)."],
    ["zf.gong"] = L["Ruft Gahz'rilla am Gong."],
    ["mara.portal"] = L["Öffnet das Portal in den inneren Teil von Maraudon."],
    ["brd.forge"] = L["Öffnet die Türen der Schattenschmiede."],
    ["brd.cells"] = L["Öffnet die Gefängniszellen."],
    ["ubrs.seal"] = L["Öffnet das Tor der Oberen Schwarzfelsspitze."],
    ["dire.west"] = L["Öffnet die Tür zum Westflügel (und zum Nordflügel)."],
    ["dire.north"] = L["Öffnet die Tür zum Nordflügel (und zum Westflügel)."],
    ["dire.court"] = L["Öffnet die Tür zum Hof im Nordflügel."],
    ["dire.inner"] = L["Öffnet die innere Tür im Nordflügel."],
    ["scholo.door"] = L["Öffnet das Tor der Scholomance."],
    ["scholo.viewing"] = L["Öffnet den Zuschauerraum."],
    ["strat.service"] = L["Öffnet den Dienstboteneingang."],
    ["ony.lair"] = L["Lässt dich Onyxias Hort betreten."],

    -- steps without a quest: title, then what to do
    ["gnomer.bossT"] = L["Electrocutioner 6000 besiegen"],
    ["gnomer.boss"] = L["Besiege Electrocutioner 6000 in Gnomeregan; der Werkstattschlüssel fällt von ihm."],
    ["sm.chestT"] = L["Doans Truhe öffnen"],
    ["sm.chest"] = L["Besiege Arkanist Doan in der Bibliothek des Klosters; der Schlüssel liegt in der Truhe hinter ihm."],
    ["zf.qiagaT"] = L["Qiaga the Keeper besiegen"],
    ["zf.qiaga"] = L["Besiege Qiaga the Keeper in Jintha'Alor im Hinterland; sie trägt den Heiligen Hammer."],
    ["zf.altarT"] = L["Hammer am Altar von Zul weihen"],
    ["zf.altar"] = L["Benutze den Heiligen Hammer am Altar von Zul oben in Jintha'Alor; so wird er zum Hammer von Zul'Farrak."],
    ["brd.gerstahnT"] = L["High Interrogator Gerstahn besiegen"],
    ["brd.gerstahn"] = L["Besiege High Interrogator Gerstahn in der Schwarzfelstiefe; der Gefängniszellenschlüssel fällt von ihr."],
    ["ubrs.unadornedT"] = L["Schlichtes Siegel des Aufstiegs finden"],
    ["ubrs.unadorned"] = L["Das schlichte Siegel fällt von den Schwarzfels-Gegnern der Unteren Schwarzfelsspitze."],
    ["dire.pusillinT"] = L["Pusillin jagen"],
    ["dire.pusillin"] = L["Jage Pusillin durch Düsterbruch Ost, bis er sich stellt; besiegt lässt er den Mondsichelschlüssel fallen."],
    ["dire.fengusT"] = L["Fengus' Truhe öffnen"],
    ["dire.fengus"] = L["Besiege Guard Fengus in Düsterbruch Nord; der Schlüssel liegt in seiner Truhe."],
    ["dire.moldarT"] = L["Guard Mol'dar besiegen"],
    ["dire.moldar"] = L["Besiege Guard Mol'dar in Düsterbruch Nord; der Schlüssel fällt von ihm."],
    ["scholo.rattlegoreT"] = L["Rattlegore besiegen"],
    ["scholo.rattlegore"] = L["Besiege Rattlegore in der Scholomance; der Schlüssel fällt von ihm."],
    ["strat.barthilasT"] = L["Magistrate Barthilas besiegen"],
    ["strat.barthilas"] = L["Besiege Magistrate Barthilas in Stratholme; der Schlüssel zur Stadt fällt von ihm."],
    ["scholo.forgeT"] = L["Unfertigen Skelettschlüssel schmieden"],
    ["scholo.forge"] = L["Benutze die Skelettschlüssel-Gussform mit 2 Thoriumbarren am Lavasee oben auf dem Feuersprung-Grat."],

    -- quest steps: what to do
    ["scholo.callA"] = L["Nimm sie bei einem der Ausrufer in Sturmwind, Eisenschmiede oder Darnassus an und melde dich in den Westlichen Pestländern."],
    ["scholo.callH"] = L["Nimm sie bei einem der Ausrufer in Orgrimmar, Unterstadt oder Donnerfels an und melde dich in den Westlichen Pestländern."],
    ["scholo.clear"] = L["Töte die Skelette und Ghule vor dem Lager in den Westlichen Pestländern."],
    ["scholo.diversions"] = L["Sorge im Lager des Scharlachroten Kreuzzugs in den Westlichen Pestländern für Ablenkung, wie das Questbuch es sagt."],
    ["scholo.watch"] = L["Markiere mit der Fackel die vier Wachtürme um Andorhal."],
    ["scholo.scholo"] = L["Geh zum Alchemisten nebenan; er braucht Skelettfragmente."],
    ["scholo.fragments"] = L["Sammle Skelettfragmente von den Untoten der Scholomance."],
    ["scholo.mold"] = L["Bring die Fragmente, einen Arkanitbarren und 15 Gold zu Krinkle Goodsteel in Gadgetzan."],
    ["scholo.plume"] = L["Nimm bei Krinkle Goodsteel die Gussform an; geschmiedet wird am Lavasee im Krater von Un'Goro."],
    ["scholo.scarab"] = L["Töte Araj den Beschwörer in Andorhal und bring seinen Skarabäus zurück."],
    ["scholo.key"] = L["Gib die Quest ab; du bekommst den Skelettschlüssel."],
    ["mara.legends"] = L["Hol in Maraudon den Stab von Noxxion und den Diamanten von Lord Vyletongue und bring beides zu Cavindra."],
    ["mara.scepter"] = L["Besiege Celebras den Verfluchten; der Erlöste fertigt mit dir das Zepter, warte, bis er fertig ist."],
    ["brd.legacy1"] = L["Franclorn Forgewright steht als Geist im Schwarzfelsberg: sprich als Geist mit ihm."],
    ["brd.legacy2"] = L["Töte Fineous Darkvire in der Schwarzfelstiefe und leg den Hammer Ironfel am Monument von Franclorn ab."],
    ["ubrs.seal1"] = L["Sammle in der Unteren Schwarzfelsspitze die drei Edelsteine der Anführer und bring sie mit dem schlichten Siegel zu Vaelan."],
    ["ubrs.seal2"] = L["Lass das Siegel bei Emberstrife in den Düstermarschen schmieden, wie das Questbuch es sagt, und bring es zu Vaelan."],

    -- Onyxia's Lair, Alliance
    ["ony.a1"] = L["Töte die schwarzen Drachkin in der Brennenden Steppe."],
    ["ony.a2"] = L["Bring den Brief zu Magistrat Solomon in Seenhain im Rotkammgebirge."],
    ["ony.a3"] = L["Bring Solomons Brief zu Hochlord Bolvar Fordragon in Sturmwind."],
    ["ony.a4"] = L["Sprich in der Burg von Sturmwind mit Lady Katrana Prestor, dann wieder mit Bolvar."],
    ["ony.a5"] = L["Bring Bolvars Antwort zurück zu Magistrat Solomon."],
    ["ony.a6"] = L["Bring Solomons Nachricht zu Marschall Maxwell in der Brennenden Steppe."],
    ["ony.a7"] = L["Finde Ragged John in der Brennenden Steppe, hör ihn an und kehr zu Marschall Maxwell zurück."],
    ["ony.a8"] = L["Finde Marschall Windsor in der Schwarzfelstiefe."],
    ["ony.a9"] = L["Bring Windsors Bericht zurück zu Marschall Maxwell."],
    ["ony.a10"] = L["Ein zerknitterter Zettel fällt von den Dunkeleisenzwergen der Schwarzfelstiefe; bring ihn zu Marschall Windsor."],
    ["ony.a11"] = L["Hol Windsors verlorene Aufzeichnungen von General Angerforge und Golem Lord Argelmach in der Schwarzfelstiefe."],
    ["ony.a12"] = L["Befrei Marschall Windsor aus seiner Zelle in der Schwarzfelstiefe und bring ihn hinaus."],
    ["ony.a13"] = L["Triff Reginald Windsor vor den Toren von Sturmwind."],
    ["ony.a14"] = L["Begleite Reginald Windsor in die Burg von Sturmwind; abgeben bei Bolvar."],
    ["ony.a15"] = L["Bring das Auge zu Haleh, oben in Mazthoril in Winterquell."],
    ["ony.a16"] = L["Töte General Drakkisath in der Oberen Schwarzfelsspitze und bring sein Blut zu Haleh."],

    -- Onyxia's Lair, Horde
    ["ony.h1"] = L["Töte in der Unteren Schwarzfelsspitze Highlord Omokk, War Master Voone und Overlord Wyrmthalak und bring die Dokumente zurück."],
    ["ony.h2"] = L["Sprich in Orgrimmar mit Eitrigg, dann mit Thrall."],
    ["ony.h3"] = L["Töte Kriegshäuptling Rend Blackhand in der Oberen Schwarzfelsspitze und bring seinen Kopf zu Thrall."],
    ["ony.h4"] = L["Hör Thrall in Orgrimmar zu."],
    ["ony.h5"] = L["Finde Rexxar; er zieht durch Desolace."],
    ["ony.h6"] = L["Bring Rexxars Botschaft zu Myranda der Hexe in den Westlichen Pestländern."],
    ["ony.h7"] = L["Sammle Augen schwarzer Drachenbrut in der Schwarzfelsspitze und bring sie zu Myranda."],
    ["ony.h8"] = L["Such mit der Verkleidung Emberstrife in seiner Höhle in den Düstermarschen auf."],
    ["ony.h9"] = L["Töte Scryer in Winterquell und bring seinen Schädel zu Emberstrife."],
    ["ony.h10"] = L["Töte Somnus in den Sümpfen des Elends und bring seinen Schädel zu Emberstrife."],
    ["ony.h11"] = L["Töte Chronalis in Tanaris und bring seinen Schädel zu Emberstrife."],
    ["ony.h12"] = L["Töte Axtroz im Sumpfland und bring seinen Schädel zu Emberstrife."],
    ["ony.h13"] = L["Bring Emberstrifes Zeichen zurück zu Rexxar."],
    ["ony.h14"] = L["Töte General Drakkisath in der Oberen Schwarzfelsspitze und bring sein Blut zu Rexxar."],
}

-- The text of a text key, or the key itself.
function ns.AccessText(key)
    return type(key) == "string" and ns.ACCESS_TEXT[key] or key
end
end)
