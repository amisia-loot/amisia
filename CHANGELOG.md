# Changelog

What changed in each release of Amisia, in English (D-60). New notes go under the
heading "Unreleased" with the change itself; `build.py release` turns them into the version's section.

## Unreleased

## [v2.185.0](https://github.com/amisia-loot/amisia/releases/tag/v2.185.0) (2027-01-01)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.184.0...v2.185.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): take over an SR round whose loot lead is gone (F-428)

    If the player who runs the SR round goes offline or leaves the group, an officer, the raid leader or the master looter now finds "Take over round" in the SR window and leads it on with every reservation. Nobody has to reserve again. When the old loot lead comes back, their Amisia follows the new one. As long as the loot lead is there, nothing changes: the round still changes hands only by "Hand over...". A hidden round cannot be taken over, but its loot lead no longer blocks a new round while offline. After a login the SR window also has every reservation within a few seconds instead of up to fifteen.

- feat(professions): the chat line of a ready cooldown shows its symbol (F-241)

    When you log in or a cooldown gets ready, the chat line now has the cooldown's symbol in front of its name, and the name is green. Several ready cooldowns stand on a line each, so a symbol always stays beside its name.

- fix(awards): items to hand over stay listed for four hours on Forever (F-076)

    Amisia reckoned with two hours of trade time, so an awarded item left the list "Still to hand over" and its warnings too early. The time left still comes from the item's tooltip.

- data(data): add the save file of 2026-12-31 21:16 and the newest open sources

    The latest save data is built in: 20 more boss kills for the drop chances, 7 more quest names, and small corrections to item sources, quest givers and a dungeon entrance.

## [v2.184.0](https://github.com/amisia-loot/amisia/releases/tag/v2.184.0) (2026-12-31)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.183.0...v2.184.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): try items on from the SR window (F-427)

    A click on an item's icon in the SR window, or a Ctrl-click on its row, opens the game's dressing room with that item on your character. The dressing room stands beside the SR window, not under it; when you close it, the SR window goes back to its place. The tooltip says when an item can be tried on. Trying on reserves nothing. For a set token, open the plus and try on the piece.

- fix(guild): the update note counts a player as told only once it went out (F-424)

    A note that waited in the queue and fell there, for example in a boss fight, still counted as sent, and the player got none for 12 hours. Now such a player can be told again at once. The chat line and the question say how many were already told in the last 12 hours, and the tooltip of a row on the page "Amisia versions" says when that player got the note. Only the author sees this.

- data(data): add the save file of 2026-12-30 23:04 and the newest open sources

    The latest save data is built in: 11 more boss kills for the drop chances, 19 more item sources, and small corrections to a few boss positions on the dungeon and raid maps and to a few quest givers.

## [v2.183.0](https://github.com/amisia-loot/amisia/releases/tag/v2.183.0) (2026-12-30)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.182.0...v2.183.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(rolls): the roll window has "Minor upgrade" and "Disenchant" (F-426)

    Two more buttons stand under Main spec and Off spec. "Minor upgrade" rolls 1-98 and counts after main spec and before off spec; "Disenchant" rolls 1-97 and only wins when nobody else wants the item. The award of a minor upgrade is a main spec win with the note "Minor upgrade"; an item to disenchant raises no plus-one. The buttons show when the loot lead has this version. Without Amisia, /roll 98 and /roll 97 do the same.

- feat(rolls): the roll window folds to a small bar (F-425)

    The red minus beside the x folds the window "Roll" to a bar with the item, the seconds left and who leads; when the round ends, the bar names the winner. A click opens the window again, a drag moves the bar. The next item opens the big window by itself, so no roll is missed.

- fix(rolls): several items one after another no longer get in each other's way (F-425)

    A line now parts the running item from the results below it. When another item takes the place of the last one, the buttons rest for half a second, so a click meant for the first item does not roll for the second. The window grows downwards only, wherever you put it, so the buttons stay under the mouse. For the loot lead it opens beside the big window "Amisia Rolls" and no longer under it.

- feat(guild): the author can tell players with an old version to update (F-424)

    On the page "Amisia versions" the author's character has the link "Update note". Amisia first asks the guild for its versions, then shows everyone who is online with an older one a line in the chat window that there is a new version on CurseForge, at most once in 12 hours per player. It is no whisper. Versions before 2.183.0 show their own fixed text "Your version is too old ... Please update" instead. Nobody else sees the link.

## [v2.182.0](https://github.com/amisia-loot/amisia/releases/tag/v2.182.0) (2026-12-30)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.181.0...v2.182.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): a dungeon run stays one run, with a true best time (F-254)

    Since 2.121 Amisia took a number in the game's creature ids for the copy of the dungeon, but on Forever that number changes at nearly every boss. So the ticks of killed bosses vanished, one run became up to eleven, and a piece with only the last boss became the "best time" (Deadmines in 19 seconds). Now a new run only begins when a boss dies a second time after you entered again. A run in which only the last boss was killed is no best time any more, and the wrong best times are cleaned once from the runs still in the history. Upper and Lower Blackrock Spire and Stratholme end with Drakkisath, Wyrmthalak and Baron Rivendare; summoned bosses count as bonus bosses. Gold, loot, reputation and XP of the last boss now count too.

- fix(dungeons): the dungeon bar keeps its actions, the pages open faster (F-168)

    Long lists of the bar always show "Next stop" and "Stop following", and "... more" opens the page. The run window you closed with "Time" stays closed for that run. The pages Dungeons and Raids no longer fill cards and rows nobody sees, which also hitched while typing a note.

- fix(gear): with two weapons a one-hander also counts for the off hand (F-115)

    Tooltip, bag arrow, drop notice and roll window only compared a one-hander with the main hand and said "no upgrade" where the planner said the opposite. Now both hands are compared, except with a shield, a held item or a two-hander. Hit up to the cap is counted right for rings, trinkets and two-handers, your own weapon pick no longer shows up in both hands, and the green dot of the gear table respects rings worn the other way round.

- fix(gear): drop notices react to loot announcements and raid warnings again

    The game writes item links with a named colour now, which Amisia did not read there. The same broke the priority in /amisia wish and the quality colour of worn items on the gear page. Marking wishes, reopening the gear table, reputation gains and the first tooltip after a change no longer make the game stutter.

- fix(professions): the shopping tour never buys too much and leaves bait offers alone (F-411)

    A Shift-click at the open auction house no longer offers to buy again what is already in the mail, in the bank or with an alt, and the vendor no longer sells you the pieces your alts are to send. When less than half of what you need is on offer, a far too dear offer is now left alone as well. A material back on offer at the same price on the same day no longer counts as sold out, and letters from a mailbox closed and quickly opened again are counted.

- fix(raid): group loot is recorded once, and nobody loses an award (F-342)

    One drop could be written down twice with two awards, and handing out a second copy could remove another raider's own win, at some clients only after the next login. Two copies given out quickly now leave from two loot slots, so the book names the right winners. The list of items still to roll drops an item as soon as it is awarded.

- fix(raid): players outside no longer join the raid when it ends

    When the recorder left the instance, group members standing where he came out were added as late raiders, which changed attendance and points. A boss entered by hand and deleted again now also goes at the other officers, and a change held during a change of the leading officer is no longer applied hours later. The loot table opens and searches faster.

- fix(raid): the award dialog, the roll window and the guild queue survive Alt+Z

    Hiding the interface or a cinematic emptied the award dialog, ended a running roll round in the window and closed the guild queue window for good.

- fix(softres): the SR round keeps old lists, starts views at the top and stays quick (F-309)

    With two raids in one evening the first raid's list goes to "Old raids" instead of being lost. Another boss, view or search shows its top, so the best upgrades are always in sight. A corrected name reaches the raid at once, taking over a round says when it replaces your own loaded list, and new reservations keep coming when a raider goes offline while he is being sent the list. In a 40-player raid the window redraws more than ten times as fast.

- fix(calendar): two guild events on one evening are kept apart

    The sign-up window and the raid calendar always took the first event of the evening, so signing up could go to the wrong one.

- fix(lineup): names being typed, bench notes and similar names

    A name typed for an unknown sign-up is no longer wiped by a refresh or remembered half typed. Entering the bench automatically happens once per recording and keeps a raider's own note. Matching again never makes two rows of one character, a guest whose name is one letter off a member stays a guest, names ending in "ô" are read whole, and clearing a list acts on the night you were asked about. Roster changes cost about half after invites.

- fix(sync): exchanges no longer stall

    Data exchange could stay paused after a boss fight, and an officer who sent a lot in one minute was ignored by everybody for the next. A new raid ID with last week's progress is reported again after a reset while you stay online. A bank pledge you ticked off stays away after the next login. Guild members with nothing new answer the drop exchange at once instead of letting the others wait for minutes.

- fix(map): the light over the map pin respects your choice (F-206)

    After every fight it took the tracking back, even when you had stopped it or followed a quest. It no longer stands on another target's marker, and setting the same target again in a fight keeps its pin.

- fix(routes): saving a route keeps its name, a ship ride ends at a dungeon's door (F-167)

    Saving while naming a stop stored the route under the stop's name, and saving an emptied route on another map could remove a route there. Entering a dungeon or battleground ends the ride, so no wrong arrival window shows afterwards.

- fix(auras): reused icons start clean (F-393)

    A new icon could show the running time or bar of one you had removed. "Up" and "Down" now always move an entry visibly, "missing" goes away when the target dies in one hit, and "out of range" works right after the login. A cancelled auction is no longer counted twice in the character search.

- fix(talents): an exported build no longer comes back over your new points

    Leaving the box with the build code wrote the old build back. The same kept a setting from being reset while its field had the focus. Pages clicked through quickly right after the login no longer stay empty, greyed-out links say why again, and the page Versions names all modules.

- fix(professions): guild crafters stay complete

    Recipes a newer client sent were lost for good at an older one, and a crafter dropped once was never asked again. Holders of bound reagents show as away, scroll names change to your language when the game knows them.

- fix(quests): no quest item counts as surely unneeded with the page Quests switched off (F-173)

    Without the quest data nobody can tell a repeatable quest, whose item you may need again.

- fix(collect): player names never end up as an item's source

    Opening a chest or ore while a player was your target noted that player as the source. The old notes are gone from the data. A /reload during the NPC scan no longer skips NPCs, and very large vendors are kept.

- refactor(addon): unused and doubled code removed

    The whole addon was read once more, file by file. About a hundred unused functions and values are gone, helpers that existed two to six times exist once, and every repaired fault has a test that keeps it repaired.

- fix(raid): attendance counts lockouts, and random runs stay out of the guild's raids (F-421)

    When one group finished its raid on a second evening, everybody else lost attendance for a raid they could not join. Now every group and evening of an instance in one lockout week is one raid for attendance, streak and items per raid. Bosses of the other groups' older raids count too, read from their awards. A raid is only handed to the officers, shown and counted when at least 5 of its players are in the guild, so a raider's random run no longer turns up. "Unknown" is no longer listed as a player, and a boss two clients name in different languages counts once.

- feat(raid): the SR window shows your best upgrades (F-422)

    A new button beside the class filter lists the raid's items that bring your spec the most, with as many on top as you have SRs. Amisia compares them with what you wear and have in your bags and bank, using the values and BiS lists of the WoWSims simulation. Every row says how much it brings, and its tooltip which of your items it replaces. Reserving stays up to you.

- feat(characters): your auctions on every character (F-401)

    Amisia remembers what each character has up at the auction house, for how much and until when: as a number in the overview, in the character's part Mail & auctions, and as a place in the item search and tooltip. The number turns orange when an auction has ended and the mailbox has not been opened since. Amisia never posts, buys or cancels.

- feat(characters): reputation and currencies of all characters on one page (F-402)

    The new page Reputation & currencies shows one column per character: the standing with every faction in its colour, with the exact numbers when you hover it, or how much of each currency everyone has and what it adds up to. A character's own list is in its details.

- feat(characters): the module Characters is off by default (F-292)

    Switch it on under Settings > Modules on every character you want in the list; it only keeps track of characters it is on for. If the tab is gone after the update, this brings it back, and what Amisia already knew of your characters is still there.

- feat(professions): choose how many to buy at the auction house, and the levelling window comes there without a tour (F-420)

    Above the button "Buy 64x ..." stands a field with the amount: type a number, use the arrows (steps of ten with Shift) or the mouse wheel. The button names the new amount and its price at once and buys exactly that; the rest stays on the list and comes up again after the other materials. New setting "Levelling window at the auction house too" (Settings > Professions, off by default): open the auction house and the window shows what your profession still lacks from there, with prices and the button to buy, without the profession window and without a shopping tour. With several professions to level a link goes to the next one.

- feat(raid): the raids of every group count in the statistics, several raids of one night are Raid 1, 2, 3 (F-419)

    An officer's page Statistik now counts the raids of the guild's other groups too: items with their MS, OS and SR split, attendance and bosses. All groups of an instance in one lockout week are one raid for attendance, so nobody "missed" the other group's raid; the page shows both numbers ("9 raids · 12 with every group"). On the page Vergaben several raids of a night are now called Raid 1, Raid 2, Raid 3 instead of Gruppe. And when a group's officer leaves before the end, the awards a raider with Amisia recorded after that are added, with the raider's name in the tooltip. Plus-one and points still count only your own raids.

- feat(professions): Shift-click a material in the levelling window to search and buy it at the auction house (F-418)

    With the auction house open, Shift-click a missing material in the levelling window: it appears in the game's own list and Amisia reads what the missing amount costs, shown under the material. The next Shift-click buys exactly that amount at that price; if it got dearer meanwhile, nothing is bought. The row's tooltip says so, a plain click still opens "Woher?". It works with a shopping tour and without one.

- data(data): add the save file of 2026-12-30 11:50

    Five more kills for the drop chances and small corrections to 52 quests, and the newest AllTheThings data.

- data(data): add the save file of 2026-12-29 22:45

    The latest save data is built in: 16 more boss and mob kills for the drop chances, twelve of them from Barrow Deeps and four from Zul'Farrak, 21 more items seen at the auction house, who takes back 22 more quests, and small corrections to a few positions on the dungeon maps.

## [v2.181.0](https://github.com/amisia-loot/amisia/releases/tag/v2.181.0) (2026-12-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.180.0...v2.181.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): loot table: who got what for which slot (F-417)

    A new page under Raid shows a row per character and a column per slot: the best item awarded there with its item level, the number when there were several, the count of all items and their average item level. The tooltip lists every item with boss and date, a click on a row lists them all below it, a click on a slot's symbol sorts by it. Set tokens stand on the slot of their piece. Pick a raid, a class or the last 4 weeks, search for a name or an item, or take it as CSV. Only officers have the page, with every character of all raid groups. The page's new symbol needs a restart of the game.

- feat(raid): every raider with Amisia hands the raid to the officers (F-416)

    Until now a raid group showed up on the page Vergaben only when an officer with Amisia had been in it. Now everyone in the guild with Amisia offers the officers what was recorded; a raider's recording fills in where no officer has one, and an officer's always goes first. Names and items still go only by whisper to officers, and raids of others still count for nothing.

- fix(raid): a missing raid group arrives later too (F-357)

    The page asked the officers for missing raids only once after the login, and not at all when a /reload came within half an hour. It now asks again every half hour until an officer answers, and whoever logs in later offers by itself what the others lack.

- fix(loot): the last row of the page Beute no longer runs into the line below it (F-261)

    The list ended one row too low, over the grey help line.

- fix(bgqueue): Escape no longer closes the guild queue window (F-227)

    The window "Guild queue" stays open when you press Escape; the X in its corner closes it.

- feat(characters): bags, bank and mail as icons grouped by kind of item (F-414)

    Under Charaktere > Gegenstände the places "Alle Orte", "Taschen", "Bank" and "Post" show icons instead of a long list: a heading per kind of item as the game names it (weapons, armour, consumables, trade goods ...), in each the best quality first, with the count on the icon. The tooltip names who has how many and where; character, quality and slot still filter. A search text brings back the list with names and owners.

- feat(raidnote): your own note in its own window, both note windows as text only (F-413)

    The own note no longer sits under the raid note: it has a window of its own with its own place, size and lock (link "Fenster zeigen" beside "Eigene Notiz", the minimap menu or `/amisia note own`). In a dungeon it shows your note on that dungeon. Both windows now show only their text, without frame and background; the frame and the buttons appear while the mouse is over them. The setting "Note windows: text only" brings the frames back.

- feat(characters): the worn gear of all your characters as a grid (F-410)

    Under Charaktere > Gegenstände the picture "Getragen" now shows a grid: a row per slot from head to tabard, a column per character under its class icon, and in every cell the item's icon in its quality's frame with its item level. The tooltip names the character, a click on the class icon opens it, arrows turn on when more characters wear something than fit, and a wider window shows more. A search text brings the list back.

- fix(gear): enchant squares of weapon, wrist, chest and other slots are back (F-364)

    In the gear planner the squares beside a slot went missing where an enchantment exists that nobody can have yet: asking the guild's crafters for it took longer than one frame's share of work, and the slot then stood without its enchantments. The planner and the slot card now show them again, and an error in that calculation is reported instead of hiding the square.

- feat(gear): your pick only with Alt-click or the menu (F-408)

    A plain click on an item in the gear planner no longer makes it your pick. Hold Alt and click, or right-click and take "Als deine Wahl nehmen"; the same again lifts it. Ctrl-click stays the dressing room, Shift-click the link, the star the wish list.

- feat(gear): item level in every row, suggestions ordered by required level (F-409)

    Every row of the gear planner names the item level after the level an item needs. The new chip "Nach Stufe" left of "Alle Plätze" orders the suggestions by the level they need: highest first, lowest first with the second click, by gain again with the third.

- fix(core): the module column of the page Amisia-Versionen fits all symbols (F-237)

    With seven modules the last symbol ran into the language column. The column is wider now and the ones after it moved.

- feat(professions): on a shopping tour the levelling window gets the prices and buys at the auction house, one click per material (F-411)

    At the tour's stop "Auktionshaus" the button in the levelling window now reads "Preise holen" once the auction house is open: one click asks what your profession's way could use and what the amounts of this stop cost. After that every material shows its price for the whole amount, and the button buys one material per click at exactly that price. If it got dearer in the meantime, Amisia does not buy and says so. Your own auctions and offers far above the usual price are left alone, too few on offer is said. Nothing is bought without your click. Quit WoW fully once after the update, for the module has a new file.

- fix(professions): the step "Zum Lehrer" names a trainer who really teaches that tier (F-412)

    Amisia sent you to the nearest trainer in a capital for the next tier, and for the tier up to 300 that was wrong in every crafting profession: an Undead alchemist at 225 was sent to Doctor Marsh in Undercity, who teaches up to 150. The data now knows the highest tier of each of nearly 300 trainers, and the levelling window, the way page and the shopping tour name only one who teaches what you need, such as Rogvar in the Swamp of Sorrows or Kylanna Windwhisper in Feralas. Artisan Enchanting points to Uldaman's side entrance, where Annora stands. Cooking, first aid and fishing show the book to buy for 225 and the quest to do for 300 instead of a trainer.

- fix(professions): the window "Fehlt dir noch" beside a merchant no longer has frame edges sticking out above it

    With a single row the window was lower than the game's frame corners need, so the side edges turned over and stood out at the top. A window is now never lower than its frame allows, and a single row stands in the middle.

## [v2.180.0](https://github.com/amisia-loot/amisia/releases/tag/v2.180.0) (2026-12-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.179.0...v2.180.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(auras): health, combo points, swing timer and many more displays (F-405)

    New in the module Auras: health and mana, rage or energy of you, your pet, target or focus, also only below so many percent; combo points, swing timer, global cooldown, totems, the state of a spell (usable, lit up, out of range, too little mana) and of you (stealth, mount, aggro, no pet, durability, full bags). A row of auras shows many at once, for example all your debuffs on the target, and closes up in a fight. "Ready made displays" sets up twelve of them with one click.

- feat(auras): far more settings for every display (F-406)

    Own icon or picture, round, turned, mirrored; border gap and opacity, borders in the spell type's colour, three glows with a size and from so many stacks on, lasting movement; bars with a gradient, spark, marks and fill direction; the time as 1:31, with tenths or only at the end; one more free text; a colour for each text. Cooldowns know charges, range and mana colours. New are reading out, the sound channel and a sound for each new stack.

- feat(auras): conditions, anchors, undo (F-407)

    Load by zone, level or a known spell; show only mounted, stealthed, with a target, in a stance or at one boss. Displays can hang on the mouse, the target's nameplate or any frame you click, snap to each other, and groups wrap into lines, grow from the middle and scale as one. "Undo" takes back up to 20 changes, and the look of one aura can be copied to another. Quit WoW fully once after the update, for the module has new files.

## [v2.179.0](https://github.com/amisia-loot/amisia/releases/tag/v2.179.0) (2026-12-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.178.0...v2.179.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): the enchantment tooltip lists who in the guild can do it (F-403)

    Hover an enchantment in the gear planner, also the one you chose, and the tooltip names the guild members who can do it, one line each near the top, with who is online. Before, the names stood in one grey line under the reagents.

- feat(map): the target window is a round compass (F-404)

    The way to your map pin or target now shows on a round compass with a scale, the four directions, a red north and your heading in degrees; it turns smoothly with you. Name, distance, time, coordinates and zone stand on a small card under it; the compact view, in its right-click menu, keeps only the compass and the distance. The X shows only while the mouse is on the window, your own coordinates are in its tooltip. Quit WoW fully once after the update, or the new pictures are missing.

## [v2.178.0](https://github.com/amisia-loot/amisia/releases/tag/v2.178.0) (2026-12-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.177.0...v2.178.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(characters): clearer pages with pictures to choose what you see (F-398)

    The page Characters now shows a few columns at a time: small icons over the list switch between overview, bags and mail, professions and place. A character opens with tiles for its facts and its gear; more icons show its bags and bank as item pictures, professions and cooldowns, mail and raid IDs. New are the hearthstone's place, free bank slots and when a character will be fully rested, and the page Items filters by quality and gear slot.

- feat(characters): mail to your own characters counts at once (F-399)

    Send an item or gold to one of your characters and the item tooltip and the Characters pages show it there right away, not only once that character opens the mailbox. A letter you return to one of them counts too.

- feat(professions): recipes name your characters (F-400)

    The tooltip of a recipe says which of your characters already knows it, who can learn it and who still needs skill for it. Switch it off under Settings > Professions.

- fix(characters): gold and level stay right after the logout (F-292)

    The game answers with no gold and an old level while a character logs out, and Amisia saved that. Now the last real values stay. Gold shows as "-" until you have played each character once more.

## [v2.177.0](https://github.com/amisia-loot/amisia/releases/tag/v2.177.0) (2026-12-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.176.0...v2.177.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(auras): boss timers follow the boss, and a display of what he is casting (F-397)

    If BigWigs or DBM is running, a boss timer takes over its timer for the chosen ability, with your own place, look and sound. Without them the timer can recognise the ability by itself: by whether the cast has a target, is channelled, and how long it takes. After a fight the settings list what the boss cast and when, so you can see what to choose. The new display "Boss is casting" shows name, icon and time of the running cast of the boss, your target or your focus, if you like only those aimed at you. The game hides which spell it is from addons, so Amisia only shows it and never reads it; instant casts stay invisible.

- feat(auras): groups, load conditions, more triggers, free texts and sharing (F-396)

    The list now has groups that fold, a search, what is loaded and what is not, and an eye per aura that keeps its pattern on the screen. A group moves as one or lines its auras up in a row or column. The settings are in five parts: Trigger, Display, Text, Actions, Load. New triggers are trinkets and items from your bags, weapon enchantments, your focus and several spells in one aura. Time, stacks and name have their own size and place and can be dragged with the mouse, the last seconds can take another colour, icons can be wide, tinted or grey, bars can stand upright. Sounds play when a spell becomes active, ends or is ready again. Auras load by role, place and group. Share one aura, a group or all of them as a text to copy.

- feat(auras): boss timers with warning, text and sound (F-395)

    A new kind of aura counts down to a boss's ability from the start of the fight: choose the boss and the ability, enter the seconds to the first use and between two, and how early you want to be warned. It shows as an icon, a bar or your own text wherever you put it, for everyone or only tanks, healers or damage dealers, and plays one of the game's sounds if you like. "Test" plays it once without a boss. The timer goes by the clock from the start of the fight.

## [v2.176.0](https://github.com/amisia-loot/amisia/releases/tag/v2.176.0) (2026-12-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.175.3...v2.176.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(auras): a module for your own auras (F-393)

    The new module Auras, off from the start (Settings > Modules), has its own tab. Make an icon or a bar for a buff, a debuff on your target or a cooldown, shown when it is active, missing or always, and drag it where you want it. Set size, font, outline, shadow, colours, border, glow and bar style for each, or give one look to all. It listens only to what your auras need and costs nothing without any. All ranks of a spell count, and it works in boss fights. The game lets no addon pick single debuffs on yourself, so these are not offered.

- feat(dungeons): the loot of a boss shows each item's level (F-394)

    In the boss lists of dungeons and raids the grey line under an item's name starts with its item level, such as "iLvl 66", also for the set pieces under a token.

- feat(dungeons): abilities for the last four bosses of the Barrow Deeps (F-392)

    Torment of the Sayaad, Del'lynar Songwood, Sonya Darkhallow and Umbrinoth now show their abilities in the dungeon journal, so every boss of the raid has some. Only what the game's own texts tie to the boss is listed, so a boss may have more.

## [v2.175.3](https://github.com/amisia-loot/amisia/releases/tag/v2.175.3) (2026-12-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.175.2...v2.175.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(quests): quest givers in Stormwind and Mulgore stand where they stand in Forever (F-391)

    Forever drew the maps of these zones anew. 41 characters still had their place from the Classic map, in Stormwind up to a fifth of the map away. Pins, routes and the quest pages show the right place now.

- fix(quests): Amisia knows the Skyborne (F-391)

    Quests for the Skyborne alone no longer show up for other races, and a Skyborne character no longer gets quests only another race can take. Quests with a list of races that names the Skyborne show that list, such as the shaman quests of the Horde.

## [v2.175.2](https://github.com/amisia-loot/amisia/releases/tag/v2.175.2) (2026-12-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.175.1...v2.175.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(data): the new raid items have their stats (F-390)

    The four items added in 2.175.1 (Umbrinoth, Sonya Darkhallow) and the weapons of the quests Taldramir and Quel'Shalla now count in the gear planner and in the loot lists' upgrades.

## [v2.175.1](https://github.com/amisia-loot/amisia/releases/tag/v2.175.1) (2026-12-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.175.0...v2.175.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(data): raid loot stands at the right boss, and four missing items are there (F-390)

    Compared with the newest raid loot tables: a cloak and a ring of Hyjal Summit belong to the Time-Lost Battalion, a pair of shoulders to Nythus the Dreambound. Umbrinoth has three more items and Sonya Darkhallow one. The weapons of the quests that start with a boss's drop name their quest.

## [v2.175.0](https://github.com/amisia-loot/amisia/releases/tag/v2.175.0) (2026-12-27)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.174.0...v2.175.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): guild orders name who can craft them, and the chat line opens them (F-381)

    Point at an order and the tooltip, now at the mouse, says whether you can craft it and who in the guild can, those online first. The line names the note as a note and says who brings the materials. A click on "Guild order from ..." in the chat opens the orders with that one marked; the line at the login opens the page too.

- feat(professions): guild orders reach you while the one who ordered is offline (F-382)

    After the login other members with Amisia pass on the orders they know of; the line says from whom. Accepting still waits until the requester is online. Orders one of your characters can craft have a light green background.

- feat(professions): officers can delete guild orders (F-384)

    "Delete" on an order of somebody else, after a question. It is gone for the whole guild, and the one who ordered reads who did it, after the next login if offline.

- perf(softres): reserving in an SR round is quick with a full raid too (F-385)

    A click shows at once, and the next one no longer waits for the loot lead's answer. With 40 raiders reserving at the same time an answer took half a minute, now about three seconds: only the change is sent, and a list many lost goes out once instead of to each.

- feat(softres): a class filter in the SR window and a search on the page Soft-Reserves (F-386)

    The filter picks out what a class can wear and use, and its set tokens: no tank gear for rogues, no healing gear for mages. The search finds items, raiders and classes.

- feat(softres): the items of the SR window are sorted and say what they are (F-388)

    Set tokens, weapons, armour from head to feet, cloaks and jewellery, with a class chosen its own kind of armour before lighter pieces. Under the name stand slot and kind.

- feat(softres): one click for your own class in the SR window (F-389)

    The class icon over the list switches the filter to your class and off again, and Amisia remembers it. What is not for the class stays in the list, below and dimmed; lighter armour it could wear stands between, slightly dimmed.

- feat(softres): set tokens in the SR window fold out to their pieces (F-387)

    The list shows only the token. Its plus lists which piece each class and specialization gets, with the class filter only yours. Before, all 18 pieces stood beside the three tokens.

- fix(professions): 25 recipes from the trash of Barrow Deeps and Hyjal Summit name their raid (F-383)

    They had no source or were called world drops, and Enchant Weapon - Spell Power was marked "unconfirmed".

## [v2.174.0](https://github.com/amisia-loot/amisia/releases/tag/v2.174.0) (2026-12-27)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.173.0...v2.174.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): the levelling window crafts the step on a click (F-379)

    One click makes the whole series, up to the rank the step ends at. After that a left click anywhere into the world goes on with the next step, until you move (Settings, Professions). The game takes no new series without a click. While it crafts, the button counts down; a missing anvil or fire is named.

- fix(drops): trash looted after a boss no longer gets the boss's name

    When somebody else looted the boss, the next corpse you opened was named after it. Names given wrongly before are taken back at the login.

- chore(data): item sources seen in the game are no longer lost between two data builds

    What only an automatic build held came back: 46 sightings.

- fix(professions): the way uses your own materials first where they last to the next trainer (F-380)

    80 linen cloth in the bags were hardly counted, and First Aid suggested potions instead of bandages. Materials only vendors of the other continent sell count as dearer.

## [v2.173.0](https://github.com/amisia-loot/amisia/releases/tag/v2.173.0) (2026-12-26)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.172.1...v2.173.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(gear): suggestions for levels 10 to 59 fit the level (F-378)

    About 190 rewards and vendor items of the level 60 sets stood in the data without a level and were suggested from level 10 on. A quest reward now counts from the level its quest is done at.

- fix(gear): stats are converted with the client's own values for every class and level (F-378)

    Crit per agility and intellect, health per stamina and mana per spirit come from the game. Hit and crit rating no longer count several times too much at low levels. Druids get weapon damage counted in cat and bear form.

- feat(gear): every specialization has its own values, and talents count (F-378)

    Arms and Fury, Marksmanship, Beast Mastery and Survival, Combat, Assassination and Subtlety, Demonology, Discipline for healing and for damage. Amisia reads your talents to tell which one you play, and counts what they do to hit, crit, the off hand and attributes.

- feat(gear): a bag window can show an upgrade arrow with the same answer as the tooltip (F-378)

    VuloForeverUI's bags use it.

## [v2.172.1](https://github.com/amisia-loot/amisia/releases/tag/v2.172.1) (2026-12-25)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.172.0...v2.172.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- change(professions): the window beside the auction house only opens when you switch it on (F-369)

    Settings > Professions > "Window at the auction house", off by default. Prices you see while searching are still remembered silently.

## [v2.172.0](https://github.com/amisia-loot/amisia/releases/tag/v2.172.0) (2026-12-25)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.171.0...v2.172.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- style(professions): Merchant's Favor shows the game's own currency picture (F-345)

    In the side bar, on the overview card and in the page's head, instead of the small gold coin.

- feat(professions): the way to the next rank uses real auction house prices, and a shopping tour leads you to everything it needs (F-377)

    "Get prices for ..." at the auction house asks for all a profession could use, a few targeted searches instead of a full scan. The way then
    reckons with what the needed amounts really cost and also buys recipes there when that makes it cheaper. "Go shopping" leads you with the
    arrow from stop to stop (bank, auction house, mailbox, vendors, trainer) and says what and how much; on the tour Amisia buys the right amount
    at vendors by itself and asks first from 1 gold on. At the auction house you buy yourself. The list holds 10 percent more where a craft may
    give no skill point (Settings > Professions).

## [v2.171.0](https://github.com/amisia-loot/amisia/releases/tag/v2.171.0) (2026-12-25)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.170.0...v2.171.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): the professions tab is simpler, with a button "Level up" at your own professions (F-374)

    Your professions stand first, on the page and in the bar on the left, with how many recipes you can learn right now. A profession
    has four tabs (Recipes, Level up, Crafting list, Favourites); orders, cooldowns, Merchant's Favor and camp have their own row. A recipe
    says in words how long it gives skill points, and a step of the way to the next rank says how often you craft it.

- feat(professions): a small window beside the profession window shows your next step (F-376)

    Open a profession below its highest rank and it says the one thing to do now: what to craft and how often, what you lack, what to learn
    and where, or that it is time for the trainer. It follows every skill point, shows the recipe in the game's window on a click and never crafts
    by itself. Move or minimise it as you like, or switch it off under Settings > Professions.

- feat(professions): guild orders help you level, and the crafting list can be ordered at once (F-373)

    An order you can craft shows whether it still gives you a skill point, and those stand on top. "Order from the guild" on the
    crafting list places an order for everything none of your characters can craft, including missing materials someone has to craft.

- fix(professions): what a review of the whole module found (F-375)

    Orders the requester no longer has leave your list instead of staying open for two weeks, and no longer block new ones. A profession you
    dropped is no longer yours, and the guild no longer sees its recipes. The way to the next rank keeps its recipe when you learn another one,
    ticks a bought recipe, leaves out recipes that also cost tokens and recipes of a specialisation you don't have, and follows what a trainer
    says at once. It no longer asks for one more bolt than you need when you
    already have enough. No false "is ready" alarm the first time a cooldown is read; "Ask the guild" is answered again right after its 30 minutes; your
    own characters show as crafters right after the login; an alt entered later gets its recipes; only the open tab of Merchant's Favor is marked.

## [v2.170.0](https://github.com/amisia-loot/amisia/releases/tag/v2.170.0) (2026-12-25)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.169.0...v2.170.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): the professions are a module of their own (F-370)

    Everything on the tab Professions now stands in the folder Amisia_Professions and can be switched off per character under
    Settings > Modules, like the other modules. It is on by default, so nothing changes for you; names, symbols and ranks of
    professions still show in the member list, player tooltips and your characters without it.

- feat(professions): the cooldowns show the symbols of what they are about (F-232)

    Mooncloth, the transmutes, Dedicated Study and a missing reagent stand with their game icons, on the professions tab and with your
    characters' cooldowns.

- fix(professions): the cooldowns page names a missing reagent instead of showing "Item 14256" (F-258)

    A name the game had not loaded yet stayed a number until you reopened the page.

- feat(points): several officers can keep the DKP and EPGP together (F-372)

    Corrections, raids, prices, alts and the points settings are now the same at every officer of the guild, without copying anything:
    whoever books, all officers see it, also those who log in later. A raid recorded by several officers counts once. "Remove points" is
    a new start for the whole guild (a raid another officer is recording just then still counts), and /amisia points undo brings the old standings back for 30 days. All officers need this version.

- feat(raid): everything that only served the old website is gone, points and alts now stand on their own (F-371)

    The page Export, its reminder after a raid, the texts for the website and the fields to paste its lists in are removed, and with
    them the guild wish list that could only come from there; "Who needs this?" still shows what raiders wish for. Your raids, awards,
    loot priority, points and alts stay. DKP and EPGP are counted by Amisia alone: a raid too old for the archive keeps its points (deleting
    a raid by hand takes them away), and officers choose whether raiders see all standings. Officers set alts with /amisia alts <alt> = <main>.

- data(data): add the save file of 2026-12-25 12:34

    The latest save data is built in: new items, trainers, quest items and boss kills. Two pieces from Hyjal Summit stand at their raid
    bosses, Sylvestris and Stormwraith and the Priestess of the Eclipse.

## [v2.169.0](https://github.com/amisia-loot/amisia/releases/tag/v2.169.0) (2026-12-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.168.0...v2.169.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): the levelling route plans one cheapest way and only what you can craft (F-366)

    Recipes that need a station no city has, such as a loom, tanning rack or iron oven, are only used where nothing else gives a point, and then named.
    The route looks at the whole way to the top instead of rank by rank: fewer steps, no recipe that comes back for a few points. What you have in bags
    and bank counts, costs only name what is missing, and the shopping list covers whole crafts. A click on a trainer step sets the waypoint to the
    nearest trainer; the red X takes a recipe out of the route. The plan stays while you craft; "Work out anew" looks again with what you have now.

- fix(professions): eight recipes had too low a learning rank, and 16 drops counted as sold by vendors (F-366)

    Goblin Rocket Boots are taught at 225, not 130; six slippers at 150; Guardian Cloak needs 160.

- feat(professions): missing materials and prices at the auction house, and a route that reckons with them (F-369)

    A window beside the auction house lists what you still need. "Get prices" asks for all of it with one search; "Search" on a row shows the item in the
    game's own list, where you buy it. Amisia never buys, bids or sells. The levelling route and the shopping list use these prices where no vendor sells
    a thing, and say how old they are. Prices come only from your own searches, stay on your computer and can be switched off.

- feat(professions): missing materials at the vendor, and what you need an item for in its tooltip (F-368)

    When a vendor sells something you still need for the crafting list, the route's next step or a guild order you took, a window beside him lists it
    with how much is missing. One click buys a row, "Buy all" the rest; it never buys by itself, only for gold,
    and asks from 1 gold on. Every craft now counts the crafting list down. Item tooltips say how much of a
    material you need and have, and what for, including crates and craftsman's writs in your bags. Both can be switched off in the settings.

- feat(professions): the recipe card says whether you can learn it now or what is missing (F-367)

    The first line names the way (trainer, vendor, quest, the recipe in your bags) or what you lack: skill, reputation with your own standing, or the
    specialisation. The filter "Learnable" checks all of it, not only the skill. 92 recipes of raids and reputations that are not open yet are marked
    "later", 244 nobody has ever seen "unconfirmed"; neither counts for your progress. Prices in Merchant's Favor or items are named. The tile of your profession shows how much of it you know, its tooltip how many recipes you can learn now.

- fix(professions): recipes showed the reputation they need one step too low; 36 more have a vendor or drop (F-367)

    "Friendly" stood there as "Neutral", "Honored" as "Friendly". The faction is named now as well.

- feat(ui): items stand with their icon, name and quality colour in every list (F-015)

    Awards, raid log, raid archive, loot, soft-reserves, guild bank, rolls and the gear lists show the item's icon in front of its name. "Item 14867" is
    gone: Amisia takes the saved or its own name, and the page fills itself once the game knows it.

- fix(raid): the awards list uses the whole window and names bosses in your language (F-015)

    The list stopped after twelve rows. It now fills the window and makes room for the edit panel when you click an award. The search finds the boss by
    both names.

## [v2.168.0](https://github.com/amisia-loot/amisia/releases/tag/v2.168.0) (2026-12-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.167.1...v2.168.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): every enchantment for an item in the gear planner, with stats, gain and source (F-363)

    A click on the small square at a slot now fills the list on the right instead of a small menu: your item with what is on it, the
    enchantments that help your spec with the best first, then everything else you can get for it. Each line shows the stats, where it comes from
    and how many in the guild can do it; the mouse shows the effect, the recipe and the reagents you have. The one you wear is listed too:
    Spell Power +30 looked as if it was missing.

- feat(gear): choose an enchantment as your goal for a slot, with a list of the materials (F-364)

    A click on a line of the enchantment list makes it your choice for that slot, a second click lifts it. The small square turns yellow while it is
    missing and green once it is on the item. "Materials" adds up the reagents of everything you chose, with what you have, and names
    who in the guild can do it. The symbol on the right of a line shows its source on the map.

- feat(gear): BiS sets for every class from the WoWSims simulation, in a list of their own (F-365)

    "BiS sets" on the left of the gear planner shows the sets of your class, your spec first: 62 in all, with new ones for shadow priests,
    elemental and enhancement shamans, balance druids and warlocks. Open one to see each piece with its source and gain; "Apply" makes it your
    choice. Slots that stood empty in 16 sets are filled. The simulation has little for healers so far, and none for restoration.

- data(data): add the save file of 2026-12-24 10:12 and WoWSims of 2026-12-23

    The two tusks of Umbrinoth and a few other raid pieces now have a source.

- fix(ui): small menus are as wide as their longest line

    Long entries were cut off with "...", and what stood after them was lost.

## [v2.167.1](https://github.com/amisia-loot/amisia/releases/tag/v2.167.1) (2026-12-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.167.0...v2.167.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): the raid check shows the icons of flasks, elixirs and food (F-362)

    "Buffs & consumables" now shows what each raider has in, not only "yes" and a number: the flask, up to six elixirs side by side and
    the food. The mouse on a row names them all with the time left. Raiders out of sight show icons too once they have this version.

- feat(raid): choose how long a break lasts, and every raider sees the time left (F-361)

    "Announce a break ..." in the status line's menu offers 1 to 30 minutes and any other length up to 60. Everyone in the raid with this
    version gets a small bar with the time left, until when and who announced it; everyone else still reads it in the chat. A leader or
    assistant can cancel it for all, and a pull timer ends it. Drag the bar to move it, right-click to hide it for this break.

- feat(softres): swaps show after the SR round is opened again (F-360)

    When you open a closed round again, choose "Late joiners only" or "Everyone". With everyone, a window shows the loot lead who had
    reserved already and swapped, before and after, with "Set back" and "Allow"; the raid leader sees it too, without the buttons.
    A free SR used later is only marked "added one" in the raider list. The option is in the Soft-Reserves settings.

- fix(gear): the enchantment suggestions only name what one can have and what helps the spec (F-128)

    Enchantments of raids that are not open yet stood on top, such as Grand Sorcerer above Spell Power +30. Every recipe is now judged
    on its own: what players saw in Forever counts most, then the known phase. They come back by themselves once a crafter of the
    guild knows the recipe. Casters and healers no longer see effects that need the weapon to strike, nor anything worth +0.0 %.

- data(gear): loot and vendors from the raid evening of December 23

    Another evening in Hyjal Summit: more bosses with what they really dropped, a raid mount now stands at its boss, and
    more vendors for reagents, trade goods and engineering parts.

## [v2.167.0](https://github.com/amisia-loot/amisia/releases/tag/v2.167.0) (2026-12-23)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.166.3...v2.167.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(gear): vendors and mobs stand only once at an item, with their faction and title (F-333)

    Nine vendors and eight mobs were listed twice, ten vendors a second time by name alone, once your own collector had met them. One
    record now holds what every source knows, and zones the collector wrote down by name are the game's own zones.

- data(data): add the save file of 2026-12-23 17:51

    The latest save data is built in: the boss kills and drops of a full Scholomance run, one more trainer, six quests and the quests
    of 17 more quest items.

- fix(gear): the planner no longer suggests class sets of other classes (F-346)

    179 items, among them every raid set, stood without their class, so a mage was offered the priests' set. The class now comes from
    the WoWSims item database where the game's own table lacks the item.

- feat(tools): item values are checked once a day by themselves (F-359)

    Items change by hotfix without a new game build. In expert mode the German client now asks the game for the gear's values in
    the background, never in combat or an instance, and keeps only what changed for the next data build. Switch: Settings >
    Tools; at once with /amisia scan check.

- feat(gear): procs, use effects, set bonuses and enchantments count in the planner (F-358)

    At level 60 an effect now counts with what it adds for your damage spec, as attack power or spell damage of its own: 141 items,
    54 set bonuses and 11 weapon enchantments, measured with the WoWSims simulation. The tooltip says what an effect is worth and
    that the number comes from a simulation; everything else still says "Effect not scored". Healers, tanks, Discipline and lower
    levels are scored as before. Switch: Settings > Gear and wishes > Count effects.

- fix(gear): a set bonus of stats and an effect at the same number of pieces no longer loses its stats (F-358)

    It was shown as not scored and left out of the set's value.

- fix(gear): the planner names the effect of 565 more items it does not score (F-358)

    "Effect not scored" was missing for items the client only describes when the server sends them, among them most weapons with
    a chance on hit. 979 instead of 414 items now say what they do.

- feat(quests): the quest path knows who takes 1,200 more quests back (F-349)

    Players' recordings in Forever fill the finisher of quests no other source knew: 340 of 4,658 quests are still without one,
    1,551 were before.

- data(drops): one more source of counted drops, and the Classic chances of the rares are back (F-268)

    The WoW Forever Community Data Pack, recorded by players and new every night, joins the open sources. It counts where it saw
    more kills of a boss than the others: three bosses so far. The Classic chances of rare mobs were missing since ForeverDB
    changed its file.

- fix(raids): the raid set gloves stand at Torment of the Sayaad, not under Trash (F-122)

    The gloves of the raid sets come from Ravus, one half of that fight in Barrow Deeps. The loot of every creature of a fight now
    counts for its boss, in the item data and in the kills your guild records.

- data(data): AllTheThings, EG Link, Drop Tables and Shortest Path Forever of 2026-12-23

    The set pieces of the raids name the quest that takes the token beside the boss that drops it. More sources, quests, quest
    items and drop counts. AllTheThings and QuestieDB are now checked every day with the other open sources.

- data(data): add the save file of 2026-12-23 11:05

    The latest save data is built in: 20 items with their first observed source and 30 with more of them, mostly the first
    quests and mobs of Teldrassil, 1 new item, 11 quest and 11 NPC names and 10 quest items.

## [v2.166.3](https://github.com/amisia-loot/amisia/releases/tag/v2.166.3) (2026-12-23)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.166.2...v2.166.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): client build 1.60.1.71619

    The data is built from the tables of the new client build. The talent tooltips show its values: Arcane Blast, Arcane Wrath
    and Pyroblast hit harder, and Bastion now raises Physical damage only. The build brings no new items, quests or dungeons.

- fix(data): Lady Illucia Barov has her NPC number in the loot data

    The loot data now takes its bosses from the NPC scan too, as the dungeon data does. That also keeps Sonya Darkhallow of
    Barrow Deeps, whose number the new client build no longer names in the raid's achievement.

## [v2.166.2](https://github.com/amisia-loot/amisia/releases/tag/v2.166.2) (2026-12-23)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.166.1...v2.166.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-12-22 20:03, with the raised item levels of the raid loot

    84 epic items, nearly all from Hyjal Summit, Barrow Deeps and Onyxia, now have item level 70 or 72 instead of 65 or 68, with
    their new stats, so the gear planner ranks them by what they really give. Also built in: 9 new items, among them three
    pieces of Umbrinoth, 65 new item sources and 31 extended ones, and 49 more boss kills for the drop chances.

## [v2.166.1](https://github.com/amisia-loot/amisia/releases/tag/v2.166.1) (2026-12-22)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.166.0...v2.166.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(raids): no more "Boss 267969" in the boss list of a raid (F-122)

    Trash mobs with rare or epic loot stood in the boss list of Barrow Deeps with a number for a name. All trash of a raid now
    shares one entry "Trash" at the end of the list, with its items and your upgrades; the bosses are only the ones the game
    names. "Boss n of m" no longer counts the trash.

## [v2.166.0](https://github.com/amisia-loot/amisia/releases/tag/v2.166.0) (2026-12-22)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.165.1...v2.166.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(awards): every officer sees the awards of all raid groups (F-357)

    Two groups in the same instance on one night stand on the page Awards as "Group 1" and "Group 2". Officers get the raids of
    the other groups by themselves a few minutes after the raid or after their next login, with item, winner and boss, and
    find them with the search too. They are for looking only and do not count for plus-one, points or statistics. Members
    without an officer rank see no change. Switch: Settings > Sync and version.

- fix(awards): no more "waiting" behind every winner of a raid that is over

    When no other Amisia officer was in the raid, the page Awards kept showing "waiting" behind each award even after the
    raid. The word now stands only while the raid runs and a change can still be confirmed.

- feat(collect): help keep Amisia up to date, only if you say yes (F-356)

    Amisia asks once whether it may send what you see in the game to its author: quests with their givers, turn-ins and
    places, vendors, world drops and the loot of bosses whose window you opened. It goes in the background, only outside
    instances and fights, and only on the author's realm and faction. Your name is not stored, and nothing about your
    guild, professions, soft-reserves or raids is sent. Off by default; change it any time under Settings > Source collector.

## [v2.165.1](https://github.com/amisia-loot/amisia/releases/tag/v2.165.1) (2026-12-22)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.165.0...v2.165.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(guild): your guild's data stay in your guild (F-355)

    Bank count and log, bank needs, loot rules, loot priorities, points and your guild call are now kept per guild. Before, an
    alt who is an officer in another guild could pass them on there, and that guild's needs could replace yours. Raid IDs go
    to a guild only for the characters in it. A player without a surname is no longer taken for a guild member with the same
    first name, a soft-reserve list can no longer carry pictures or colours, and oversized data are refused for a while.

## [v2.165.0](https://github.com/amisia-loot/amisia/releases/tag/v2.165.0) (2026-12-22)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.164.0...v2.165.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): choose at every award whether it counts as +1 (F-354)

    The award dialog, the roll window and the page Awards have a tick "Counts as +1". Take it off for a blue item, a quest
    item or an off spec win and the winner's plus-one stays as it is. In the roll window it holds for the item of the round,
    on the page Awards you can change it later, for past raids too. Without a click everything counts as before; a
    reserve counts only when you tick it, bank and disenchant never. The other officers get the choice through the raid sync.

## [v2.164.0](https://github.com/amisia-loot/amisia/releases/tag/v2.164.0) (2026-12-21)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.163.0...v2.164.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): a dungeon's quests as one clear list with XP, groups and every step (F-350)

    The Quests part of a dungeon now starts with the XP of all its open quests and the level you reach after them, with
    a bar. "Pick up quests" leads you from giver to giver, the nearest first. The quests stand in "In log", "Available",
    "Locked" and "Done", each with its rewards, XP, how many of your group have it, an arrow and a diamond; a click
    unfolds where it starts, what to do, its steps with the pre-quests, what to collect and the rewards.

- feat(quests): the Quests page for new players: "What now?", the log first, filters in a menu (F-353)

    The Quests page opens with a "What now?" box: quests ready to turn in, quests in your log, and up to five quests to
    take near you (a click opens the quest path). The list shows your log first, then the quests of your zone, then the
    other zones; each row has level, XP, reward icons (upgrades framed green), an arrow for the waypoint and a diamond for
    the world map. The status filters moved into the "Filter" menu, and the first visit explains the page in one line.

- feat(dungeons): bosses show their most important abilities (F-352)

    Open a boss in a dungeon's or raid's journal and up to five of its abilities stand above its loot, each with the
    game's icon, name and description in your language. The spells come from the open CMaNGOS Classic database, its
    boss scripts and Warcraft Logs data for the Forever raids; the new Forever dungeons have none yet.

- feat(dungeons): numbers, levels and kill checks on the dungeon maps (F-351)

    Every boss on a dungeon or raid map carries its number in the order, its level in the colour of your level above it,
    and a green check once it is dead in your run.

## [v2.163.0](https://github.com/amisia-loot/amisia/releases/tag/v2.163.0) (2026-12-21)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.162.0...v2.163.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(quests): every quest step by step (F-349)

    A click on a quest of the Quests page opens its quest path: who gives it and where, what to kill, get, use or explore
    with the nearest place (items with the mobs that drop them), and where to hand it in, for the quest and its open
    pre-quests. The next step stands at the top with "Lead me there" for the arrow and the waypoint; while the quest is in
    your log its objectives show with their counts. Rewards and requirements below. Dungeon quests show the same goals.

- feat(gear): a quest item in the gear planner opens its quest (F-348)

    Click the quest symbol of an item a quest gives, and the Quests page opens that quest's path with the item marked.
    Without the module Quests a chat line says how to turn it on.

- fix(raids): the Barrow Deeps keep nine bosses: Darlissa is the Torment of the Sayaad (F-347)

    The newest AllTheThings data lists the Sayaad's loot under Darlissa, which showed as a tenth boss in the journal and
    in the gear planner's sources. She is the Torment of the Sayaad now, her loot with it.

- fix(dungeons): Umbrinoth gets his portrait (F-347)

    The Barrow Deeps' bonus boss now has his NPC (259913, from AllTheThings), so once your game has seen him his round
    portrait replaces the skull, and his kills and loot carry their source. Comes with the newest AllTheThings data.

## [v2.162.0](https://github.com/amisia-loot/amisia/releases/tag/v2.162.0) (2026-12-21)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.161.2...v2.162.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): crates, crafting writs and specialisations on the professions page (F-345)

    Under Professions > Merchant's Favor two new views: the Waylaid Crates with the bundles that fill them, how many you
    have, the favor and where to turn them in, and the Crafting Writs with the item asked, the customer, the reputation and
    who of your guild can make it. A profession with specialisations (Blacksmithing, Engineering, Leatherworking) has a link
    "Specialisation" with the quests of your faction, what to bring and the recipes each path unlocks. Crates and writs
    explain themselves in their item tooltip.

- feat(gear): the gear planner knows where 180 more items come from, and has more simulation sets (F-346)

    From the WoWSims item database: the dungeon set pieces Deliana in Ironforge and Mokvar in Orgrimmar sell, and the
    set pieces of the Forever raids at the boss whose token buys them. The newer simulation also brings BiS and raid
    sets and weight templates for most classes, and the bear's weights again.

## [v2.161.2](https://github.com/amisia-loot/amisia/releases/tag/v2.161.2) (2026-12-21)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.161.1...v2.161.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(gear): the Barrow Deeps' last loot, items and drops seen in the game up to 2026-12-20

    Two of Umbrinoth's shoulders (items 278946 and 278613) now have their stats and source, so the gear planner and the
    raid journal list all twelve of his items. Also new: the items, drops and boss kills the game showed since the last
    release, and the latest open community sources.

- feat(dungeons): Umbrinoth is marked as the Barrow Deeps' bonus boss, and a clear no longer needs him (F-343)

    The game files mark Umbrinoth as optional, and the raid's achievement leaves him out. The raid journal, the dungeon
    bar, the item source lines and the soft-reserve list now say "Bonus boss". The run ends with Sonya Darkhallow, so a
    clear without him counts as 8/8 and gets its run time. Before, such a run never finished.

- fix(raid): an item someone won by group loot only to hand out counts once, for whoever got it (F-342)

    Without a master looter the raid leader often wins everything by need and hands it out. A later award of the same
    item now replaces that group loot win, whoever records it, so the old raids and the award history no longer name
    the leader as well. Undo brings it back, and the raids of the last 30 days are mended once at your next login.

## [v2.161.1](https://github.com/amisia-loot/amisia/releases/tag/v2.161.1) (2026-12-20)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.161.0...v2.161.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): a click on a soft-reserve row shows the whole row (F-341)

    Long lists of names and "got" entries were cut off. A click on an item or raider row now shows every name in the
    tooltip; a second click shows the item tooltip again.

- fix(raid): a deleted SR list also leaves raiders who missed the message, and an "Always me" loot lead's rounds reach late joiners (F-340)

    Deleting or cancelling an SR list is repeated a few times, so a raider who was briefly away or in a fight loses
    the old list too. A loot lead set to "Always me" tells the raid before each roll round, so raiders who joined
    later get the roll window.

- fix(raid): the SR round's handover, "Laden" of an old raid and the soft-reserve page's "Entfernen" (F-339)

    A handover accepted too late no longer leaves two loot leads on one round, and an ended round no longer comes
    back through a late yes. Loading an old raid while your SR round runs now ends the round for the raid first.
    Hovering "Entfernen" next to an old raid no longer raises a Lua error.

- fix(raid): a roll round reaches the raiders right after a boss kill, and the loot lead hears when it does not (F-338)

    The round's start now goes before every other addon message, so a busy moment no longer drops it. If it still
    cannot go out, or you may not send rounds in this raid, a chat line says so and why.

- fix(raid): the SR window lists only your own faction's Head of Onyxia and Head of Nefarian (F-337)

    Both factions' heads share one name, and the game gives a character only its own. A reservation of either still
    counts for the head that drops.

- fix(gear): the gear planner leaves out crafted items that bind to their maker unless you have the profession (F-336)

    Nobody can sell you such an item. Crafted items you can buy are still suggested. "Profs: all" on the gear page
    brings the others back, and a search by name still finds every item.

## [v2.161.0](https://github.com/amisia-loot/amisia/releases/tag/v2.161.0) (2026-12-20)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.160.0...v2.161.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(gear): the gear planner suggests quest rewards of your own faction only (F-331)

    The planner already left out the other faction's quests, but for some quests Amisia did not know the faction.
    Another 30 or so have theirs now. A search by name still finds every item.

- fix(gear): items show their icon instead of a question mark (F-332)

    The game gives a question mark for an item it has not loaded yet; Amisia now shows the icon it knows itself.

- feat(gear): the gear planner says better where an item comes from (F-333)

    An item several mobs drop shows how many and in which zones instead of the first mob's name, and the tooltip lists
    every source: the mobs by zone, quests with level and place, vendors with their price. Where the line does not fit,
    the zone stays out instead of being cut off.

- fix(gear): items the game has not loaded yet show a tooltip too (F-334)

    It has the stats and sources Amisia knows; the game's own tooltip takes its place once the item is loaded.

- perf(core): fewer short hitches while you play and while a page is open (F-335)

    After every change of your bags and at the bank, Amisia counted all profession reagents at once; now a few per
    frame. The dungeon pages and the overview do much less when an item comes in, the open world map costs less, a
    raid filling up no longer makes Amisia look through everybody at each change, and the guild exchange prepares its
    data bit by bit. The first tooltip of a quest item no longer reads all quests, and with thousands of recorded
    boss kills an answer from the guild costs about half as much.

- perf(ui): opening a page no longer freezes the game for a moment (F-335)

    Overview, gear, planner, dungeons, raids, map, quests and professions work out their values in small steps over a
    few frames. Until they are ready the page shows what it had; the first time it says "Amisia is working ...".

- data(scan): the save file of 2026-12-19, evening (F-249)

    New boss kills and drops.

## [v2.160.0](https://github.com/amisia-loot/amisia/releases/tag/v2.160.0) (2026-12-19)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.159.0...v2.160.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(map): Amisia's pins on the world map are off until you switch them on (F-179)

    This covers the dungeon quest givers, the next quest steps (the yellow "!") and the places of your upgrades and
    wishes. Switch them on in the settings under "Map and waypoint". If you set these switches yourself, your choice stays.

## [v2.159.0](https://github.com/amisia-loot/amisia/releases/tag/v2.159.0) (2026-12-19)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.158.3...v2.159.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): Dire Maul is three dungeons: East, West and North (F-328)

    Each wing has its own card, level range, bosses, loot, quests, keys, maps and entrance. A run now ends with the wing's last
    boss (Alzzin, Prince Tortheldrin, King Gordok), so it gets a best time; before, the clock waited for a rare boss.
    Your saved run times, notes and marked bosses move to the wing they belong to.

- feat(dungeons): Amisia knows the wing of Dire Maul as you walk in (F-329)

    The portal you came through tells the wing, so the clock, the dungeon bar and the map are right before the first
    kill. After a summon or a teleport the first kill tells it, as before.

- feat(dungeons): the wings of the Scarlet Monastery are known at their doors too (F-330)

    The Library at once; the Graveyard, the Armory and the Cathedral after you walked in and killed a boss there once:
    Amisia remembers which door belongs to which wing.

- data(scan): the save file of 2026-12-19 (F-249)

    New drops from Zul'Farrak.

- feat(characters): the item tooltip leaves your characters to another addon that names them already (F-327)

    When another addon writes in the item tooltip which of your characters has the item, Amisia's "Your characters" no
    longer stands beside it; only the very first such tooltip may show both. Without that addon Amisia's lines come
    back by themselves after five items.

- style(characters): "Your characters" in the item tooltip is light blue instead of grey (F-327)

    The heading and the counts stand out now; the names keep their class colours.

## [v2.158.3](https://github.com/amisia-loot/amisia/releases/tag/v2.158.3) (2026-12-19)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.158.2...v2.158.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(scan): the save file of 2026-12-18 and the open community sources of the same day (F-249)

    27 more items and 7 updated ones, 38 new item sources and 38 changed ones, new quest and NPC names, 23 more boss
    kills for the drop records, and the gear weights computed again from them.

## [v2.158.2](https://github.com/amisia-loot/amisia/releases/tag/v2.158.2) (2026-12-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.158.1...v2.158.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(rolls): in a group of five the roll window opens for whoever hands out the loot (F-326)

    A round started in a group opened no window, for nobody, unless its starter led the group and was a guild officer;
    the group's master looter was not recognised. Now the group's leader, its master looter or a guild officer is
    enough, and the members need not be in the guild. Everyone in the group needs this version.

## [v2.158.1](https://github.com/amisia-loot/amisia/releases/tag/v2.158.1) (2026-12-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.158.0...v2.158.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(softres): deleting the list after an SR round, or cancelling the round, removes it for everyone (F-325)

    The raiders kept the round's reservations when the host ended the round and deleted the list: in a party always, in
    a raid when the host was no officer or deleted it right after the round. Their copies now go at once. Host and
    raiders both need this version. "Cancel" left the cancelled round's reservations with the raiders too; it now
    removes them and shares the list from before the round again. Ending a round alone still keeps the list, as the
    loot is rolled with it.

- fix(softres): the Soft-Reserves page marks nobody as "(not in the raid)" without a raid (F-325)

    Without a raid to compare with, every name stood grey with that mark. The names are now plain outside a raid and a
    group. In a group that is no raid, the page compares with the group and marks only who is not in it.

## [v2.158.0](https://github.com/amisia-loot/amisia/releases/tag/v2.158.0) (2026-12-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.157.0...v2.158.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): the SR window folds to a small bar (F-323)

    The minimize button beside its close button folds it as it does the main window. The bar shows the raid and how many
    raiders have reserved, or how many reservations you have left; a click opens the window again.

- feat(dungeons): the run times window folds to a small bar (F-324)

    The minimize button beside its close button leaves a bar with the dungeon, the running clock and the bosses killed.
    It stays folded for the next run until you click the bar.

- fix(dungeons): the run times window no longer closes in a fight after a reset (F-324)

    When another member had reset the dungeon and Amisia noticed it only in the first fight, the window closed and the
    clock stood still until the next fight. The window now stays and the clock counts from that first fight. A window
    you closed with its x also stays closed for the run; a loading screen opened it again.

- fix(softres): "Hand over..." in the SR window works (F-317)

    The button raised a Lua error instead of opening its menu, whether somebody could take the round over or not. It now
    lists who of the group or raid can take it and why (raid leader, master looter, officer), and in grey who could but
    has no Amisia or an old one.

## [v2.157.0](https://github.com/amisia-loot/amisia/releases/tag/v2.157.0) (2026-12-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.156.0...v2.157.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): every window can be sized at its lower right corner (F-322)

    Drag the grip in the corner: windows with a list or text get more room for it, small dialogs and tools grow or
    shrink as a whole. The size is kept for each window, a right-click on the grip gives its original size back.

- fix(ui): window frames and grounds as in the game's own windows (F-322)

    The shade under the title bar reaches the left edge (a lighter strip was left there), the left frame sits where the
    game's windows have it, with the same gap on both sides, and the dark boxes no longer stand out over their gold
    line. The roll, award, loot prio, loot rules, quest item and guild queue windows keep their content clear of it.

- fix(softres): the import window without a list shows its whole help and a large text box (F-108)

    The line that says what can be pasted was cut off at the window's edge and now wraps. While there is nothing to
    preview, the text box fills the window instead of leaving it empty; with a preview everything stands as before.

- feat(dungeons): drawn maps of the three raids (F-320)

    Barrow Deeps and all four floors of Hyjal Summit now show a parchment map with coloured rooms, water, a compass rose,
    the title and the rooms' names in your language; three of Hyjal's floors had no picture at all before. Onyxia's
    Lair shows the game's own drawn map. Bosses, the way, the doors and your own position lie on them as before. The
    setting "Map style" brings the game's minimap art back. Restart the game once after the update (new pictures).

- feat(dungeons): the game's drawn maps for the old dungeons (F-321)

    Eighteen old dungeons, from Ragefire Chasm to Stratholme, now show the maps the game itself has drawn, 51 in all, with
    the bosses, the entrance, the way and doors between the parts on them. The Wailing Caverns and the new dungeons of
    Forever keep the minimap art; "Map style" brings it back everywhere.

## [v2.156.0](https://github.com/amisia-loot/amisia/releases/tag/v2.156.0) (2026-12-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.155.0...v2.156.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(raids): every boss of the Forever raids with its loot (F-319)

    The boss view and the SR round now list the loot of every boss of Barrow Deeps and Hyjal Summit: the last four
    bosses of Barrow Deeps had none before, several bosses of Hyjal Summit only part of it. The items come from the
    loot tables of LootReserve (MIT), only where none of Amisia's own sources places them; the raids' recipes stand
    under their trash. Items the client does not describe yet are asked for by the next gear scan.

## [v2.155.0](https://github.com/amisia-loot/amisia/releases/tag/v2.155.0) (2026-12-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.154.2...v2.155.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): old raids on the Soft-Reserves page (F-318)

    Once a raid's SR round is over and you have left the group for two minutes, its list leaves "Items" and "Raider" and
    no tooltip, loot window or roll shows its SRs any more. The new tab "Alte Raids" keeps the last ten raids with date,
    raid, count and loot lead, and who reserved which item; officers load one again with "Laden". A list imported before
    the raid stays until it was in a raid, and any list still moves there after 14 hours.
    Each old raid shows who got the reserved items, can be removed after a question, and the page links to the old
    raids when no list is loaded. Logging in outside a group with your own SR round still running asks whether it ends.

## [v2.154.2](https://github.com/amisia-loot/amisia/releases/tag/v2.154.2) (2026-12-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.154.1...v2.154.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(scan): the save file of 2026-12-17 with a fresh tool scan (F-249)

    Eleven more items and 290 updated ones from the scan, new quest and NPC names, five more boss kills for the drop
    records, and the gear weights computed again from them.

- fix(softres): ask about the SR round's handover again, but only when the group's leader changes (F-317)

    When the group's or raid's leader changes and the new one also leads the loot (he is the master looter, or there
    is none) and may take the round, Amisia asks whether it goes to him. Someone joining or any other change of the
    group no longer brings the question.

## [v2.154.1](https://github.com/amisia-loot/amisia/releases/tag/v2.154.1) (2026-12-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.154.0...v2.154.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(softres): hand the SR round over only by the button, and only to an officer, raid leader or master looter (F-317)

    Amisia no longer asks by itself when the loot lead changes; "Übergeben..." in the SR window is the only way. The
    menu lists only officers, the raid leader and the master looter with an Amisia that knows the handover, so a
    five-man group's leader who is a raider is no longer offered the round.
    Raiders who join later also see a round the master looter took over.

## [v2.154.0](https://github.com/amisia-loot/amisia/releases/tag/v2.154.0) (2026-12-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.153.0...v2.154.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): hand a running SR round over to the new loot lead (F-317)

    When another officer, raid leader or assistant with Amisia takes over the loot, Amisia asks whether the SR round
    goes to him (also "Übergeben..." in the SR window). He confirms with one click and leads it on with every
    reservation, hard reserve and own item; the raiders follow him by themselves, and "!sr" to the old lead points to
    the new one.

## [v2.153.0](https://github.com/amisia-loot/amisia/releases/tag/v2.153.0) (2026-12-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.152.1...v2.153.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(softres): findings of the code review of the SR round and the roll window (F-316)

    The live list no longer swaps places with another officer's shared list every few minutes, stays filled over a
    /reload until the whole state is back, and stays as the loot lead's list after the round (a group round sends no
    other). A roster update in a fight no longer drops the round; a raider is taken as the host only by a name the
    group knows once; a client that asks for the same state again waits two minutes. A roll that started in a group
    which became a raid ends in the raid. Framed links keep their least width, and a drag with two locked copies of an
    item no longer guesses its slot.

- feat(softres): a fresh soft-reserve list for every raid, only the raid's people, and the list live for everyone (F-316)

    A list counts 14 hours after its import or its SR round's start; then it is set aside (the page can load it again)
    and no old reservation shows in tooltips, the loot window or rolls. Players who left the raid are greyed out in
    the SR window, and closing the round asks to remove their reservations. While another officer's SR round is open,
    every client already knows its reservations, so a new master looter rolls with them at once.

## [v2.152.1](https://github.com/amisia-loot/amisia/releases/tag/v2.152.1) (2026-12-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.152.0...v2.152.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- perf(softres): many raiders reserving at once see the whole list in seconds (F-315)

    The game lets an addon send about one message a second; the loot lead sent one per change and an answer per
    reservation, so 15 raiders with two SRs each waited 55 seconds. Changes of one second now go out together, and a
    reservation that worked needs no answer of its own: the same raid now has everything after 2 seconds.

## [v2.152.0](https://github.com/amisia-loot/amisia/releases/tag/v2.152.0) (2026-12-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.151.0...v2.152.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): "SR-Fenster" is a yellow button, and a second SR round waits for the running one (F-314)

    On the Soft-Reserves page "SR-Fenster" is yellow now, apart from the green "SR-Runde starten". While another
    officer's SR round runs, "SR-Runde starten" is greyed out and says whose round it is: only who started a round ends
    it, and a new one starts once it is over.

- fix(softres): a raider who joins a running SR round late sees everyone's reservations (F-314)

    The loot lead answers a late raider with the whole list by whisper; when the game wrote the whisper's sender with
    the realm and the raid's without, the answer was dropped and the raider saw only his own reservations. The sender
    is now compared by name.

## [v2.151.0](https://github.com/amisia-loot/amisia/releases/tag/v2.151.0) (2026-12-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.150.0...v2.151.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(rolls): Alt-click on an item in the bags starts its round again (F-299)

    The client handed the click no bag slot, so Alt-click in the bags did nothing; Amisia now reads the slot off the
    bag button under the mouse, as the tooltip's key hint does. Any tradeable item counts, also disenchanted shards
    and crystals; a link in the chat still starts nothing.

- feat(rolls): the roll window opens in a group of five too (F-313)

    When the group's leader starts a round, every member with Amisia gets the roll window with Mainspec, Offspec and
    Passen, the leader too, as in a raid. Before, the window opened only in a raid.

## [v2.150.0](https://github.com/amisia-loot/amisia/releases/tag/v2.150.0) (2026-12-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.149.0...v2.150.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): "SR-Fenster" on the Soft-Reserves page is a green button like "SR-Runde starten" (F-312)

    The link that opens the SR window is now a green button, so it is found at once while a round runs.

## [v2.149.0](https://github.com/amisia-loot/amisia/releases/tag/v2.149.0) (2026-12-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.148.0...v2.149.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): own items in the SR round for what Amisia does not know of a raid (F-311)

    The loot lead adds items to a raid's SR round by hand: in the start window or while the round runs, drag an item
    in, link it or type its ID. Every raider sees them under "Eigene Items" and reserves them like any other item; the
    list is kept per raid. Meant for the new raid recipes no data source places yet.

- feat(softres): the SR window's and roll window's actions look like buttons (F-311)

    "Raider", "Abbrechen", "Ich will nichts reservieren", the hard reserves and own items, "Nochmal", "Ergebnis
    ansagen", "Erneut ansagen" and "Noch zu verrollen" keep their gold words but sit in a dark field with a gold frame
    that lights up under the mouse.

- fix(rolls): items dragged from the bags onto the roll window start their round (F-310)

    Dropping a bag item on the roll window only said "drag items from your bags": the client gave no bag slot for
    the item on the cursor, so Amisia now finds it by its locked slot.

- fix(ui): the main window's dark background reaches the frame on the left (F-309)

    Since the window frame moved out to the edge in 2.147.0, a narrow strip of the rock background showed between
    the frame and the main window's own background; it now runs up to the frame, the head and its logo stay put.

## [v2.148.0](https://github.com/amisia-loot/amisia/releases/tag/v2.148.0) (2026-12-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.147.0...v2.148.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(rolls): the roll window lists what is still to roll for, and takes items dragged onto it (F-310)

    While no round runs, the roll window shows the items in the open loot window and the raid drops in your bags that
    can still be traded and are not awarded yet; a click starts the round. After a round, "Still to roll" brings the list
    back. Dragging an item from your bags onto the window starts its round too.

- feat(rolls): a hint when Gargul uses the same keys as Amisia (F-280)

    If Gargul is loaded and also reacts to Alt-click, Alt+Shift-click or Ctrl+Shift-click, Amisia says so once per session
    in the officer view and where to turn the keys off in Gargul. "End" in the SR window is a red button now.

## [v2.147.0](https://github.com/amisia-loot/amisia/releases/tag/v2.147.0) (2026-12-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.146.0...v2.147.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): SR rounds in a group, trash and recipes per raid, and a cancel button (F-309)

    The loot lead can start an SR round while the group is still filling up; it moves on to the raid when the group becomes
    one. The SR window lists each raid's trash and its recipes by profession, from the guild's own drops too. "Cancel" ends a
    round started for the wrong raid, brings back the list from before and opens the start window again.

- feat(softres): hard reserves per raid, a raider overview and a resizable SR window (F-309)

    In the start window the loot lead picks the raid's hard reserves (by boss, trash and recipes); nobody can reserve them,
    and Amisia keeps the choice per raid for next week. "Raiders" at the top right of the SR window lists everyone in the
    group or raid with how many SRs they made. The grip at the bottom right sizes the window. "Close" is now "Close SRs".

## [v2.146.0](https://github.com/amisia-loot/amisia/releases/tag/v2.146.0) (2026-12-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.145.0...v2.146.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): raiders make their soft-reserves in the game, in an SR window (F-309)

    The loot lead starts an SR round on the page Soft-Reserves: the raid, how many SRs each raider has, whether an item may be
    taken more than once, hidden or not, and an end time. Every raider with Amisia gets a window with the raid's bosses and
    their loot and reserves with one click; raiders without Amisia whisper '!sr [item]' to the loot lead. The list is then the
    normal soft-reserve list, so rolling works as before. WoW needs a full restart once for the new files.

## [v2.145.0](https://github.com/amisia-loot/amisia/releases/tag/v2.145.0) (2026-12-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.144.0...v2.145.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(awards): the winners of group loot stand on the page Awards (F-307)

    In a raid without a master looter every blue or better item that is rolled for now becomes an award by itself: the winner,
    the boss and the roll ("Group loot: Need 87"). It counts as no plus-one and costs no points. The raid log, the Discord
    text, the statistics and the export show it too. Raids of the last two weeks that were recorded without awards get
    theirs after the login.

- feat(dungeons): the maps show the way, every boss and the doors between the levels (F-308)

    A line runs through the dungeon or raid in the usual order, the part to the next boss in gold with arrows; it moves on when
    a boss dies. The Barrow Deeps, Hyjal Summit, the Ruins of Lordaeron and the Shaper's Terrace now have their bosses and
    entrances. A door marks the passage to another level, and a click on it goes there. Levels the game has no picture of are
    shown too. The line can be shortened or turned off in the settings, Dungeon map. WoW needs a full restart once for the new
    symbol.

- fix(dungeons): the bosses of Blackrock Depths and Dire Maul stand in the right places on the map (F-308)

    Most of them stood one boss further, at the place of their neighbour.

- data(raids): client build 1.60.1.71427 and the save file of 2026-12-15 (F-249)

    The game now names the bosses of Hyjal Summit and the Barrow Deeps itself: the raids show them in the game's order and
    under the game's names, for example Sylvestris and Stormwraith or Priestess of the Eclipse. The Barrow Deeps have a ninth
    boss, Umbrinoth (no place on the map yet), and Ravus and Darlissa are now called Torment of the Sayaad. The Barrow Deeps
    show the game's own loading screen again.

- data(raids): the new item levels and stats of the raid loot (F-249)

    The patch raised most items of Onyxia's Lair, Hyjal Summit and the Barrow Deeps from item level 65 to 68 or 70, with
    more stats and damage; 182 of their 222 items changed. The planner, the tooltips and the loot lists show the new values.
    The data sources of 2026-12-15 add three Scarlet Monastery quests and more vendors and trainers with their places.

## [v2.144.0](https://github.com/amisia-loot/amisia/releases/tag/v2.144.0) (2026-12-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.143.1...v2.144.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(characters): the characters of all your accounts in one overview (F-305)

    The new page Accounts in the tab Characters brings in the characters of your other WoW accounts. Pair two accounts while
    both are online in the same guild and they keep each other up to date, or copy a code on one and paste it on the other.
    Their gold, items, raid IDs and cooldowns count everywhere in the tab and in the item tooltip. Only accounts you paired
    yourself get this data, never the guild.

- feat(dungeons): Barrow Deeps shows its own picture (F-306)

    The raid list and the raid's page show the temple of Barrow Deeps instead of the stand-in picture of Kalimdor. Restart WoW
    once so the client finds the new picture.

## [v2.143.1](https://github.com/amisia-loot/amisia/releases/tag/v2.143.1) (2026-12-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.143.0...v2.143.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(awards): every award shows where the item came from (F-304)

    The source is read from the corpse itself and the boss kill, so "?" is gone, for past raids too, and a boss of another
    instance is no longer named. Where no boss is known, the raid's name stands there. The raid log and the Discord text
    sort their loot under the same boss.

## [v2.143.0](https://github.com/amisia-loot/amisia/releases/tag/v2.143.0) (2026-12-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.142.0...v2.143.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(rolls): the roll window shows who leads, with even buttons (F-303)

    Above the buttons stands the best roll so far with the raider's name in class colour ("In front: Anna 18 (Main spec)"); a
    better roll takes its place at once. It ranks as the loot lead does: reserved first, then main spec, then the number. All
    buttons have the same size and gap and stand in the middle; more than three share two lines.

- feat(softres): reserver names in class colours in the item tooltip (F-297)

    The tooltip line "Reserved: ..." now shows each raider in their class colour, like the loot window: you in green,
    reservers who are not in the group in grey.

## [v2.142.0](https://github.com/amisia-loot/amisia/releases/tag/v2.142.0) (2026-12-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.141.1...v2.142.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(loot): a master looter over group loot (F-301)

    Right-click your own portrait in the raid and choose "Amisia: start master looter" (leader or assistant with an officer
    rank). Raiders with Amisia are asked once per raid and then pass automatically on blue and epic items; you get the loot
    and hand it out with Alt-click in the bags. A window lists who passes, your chat names who rolled anyway. Legendary items,
    recipes and quest items stay free for everyone. This replaces the test of automatic passing (F-302).

## [v2.141.1](https://github.com/amisia-loot/amisia/releases/tag/v2.141.1) (2026-12-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.141.0...v2.141.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(loot): rounds from the bags count only copies nobody has won yet (F-299)

    A copy you won yourself is no longer offered as a second prize. Alt-click and Ctrl+Shift-click on an item that is already
    awarded and waits for the trade say so instead of starting a round, and a round for a stack can be handed out.

- fix(loot): Gargul and RCLootCouncil raiders see the right state (F-280, F-281)

    An award taken back with "Undo" disappears in Gargul too. A reroll of RCLootCouncil can be answered, an old session no longer
    marks you as timed out in the next one, a long item list arrives in larger raids, and the answers of RCLootCouncil raiders
    still count after the loot lead's /reload.

- fix(dungeons): opening the world map while standing still no longer stops your position on the dungeon map (F-290)

    A second position test outdoors works after riding on, and the wish star of a set token can be switched off.

- fix(characters): a renamed character is no longer counted twice (F-292)

    A new character under the name of a deleted one starts without its professions, logging out right after entering an inn
    keeps the rest, and the card on the overview follows your gold.

## [v2.141.0](https://github.com/amisia-loot/amisia/releases/tag/v2.141.0) (2026-12-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.140.0...v2.141.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(loot): a test of automatic passing on group loot rolls, the first step to a master looter over group loot (F-302)

    Officers find "Amisia: test automatic passing" in the menu of their own portrait while in a group. After a question Amisia
    passes for you on green, blue and epic items and says whether the game took it, also in boss fights. It runs on your own
    client only and ends with a click on its button, by leaving the group or with a /reload.

## [v2.140.0](https://github.com/amisia-loot/amisia/releases/tag/v2.140.0) (2026-12-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.139.0...v2.140.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): the raider list shows the plus-one, and a button posts the link to your list (F-298)

    The page Soft reserves now shows each raider's plus-one beside the number of reservations. "Post SR link" says the address
    of your list on softres.it in raid chat; it needs a list imported with the Gargul code, because only that code names it.

- feat(loot): start a roll from your bags, and send an item to the disenchanter with one click (F-299)

    As loot lead, Alt-click a tradeable item in your bags to start a round for it. "Award" then opens the award dialog with the
    winner, and the trade helper hands the item over. Ctrl+Shift-click gives an item from the loot window or your bags to the
    disenchanter, after a question. The item tooltip names the keys. Each part has its own switch in the settings.

- feat(loot): finished trades are announced in the group chat (F-300)

    One line says what you gave and one what you received: items, gold and enchantments. By default only as loot lead and for
    items from uncommon on, and never for a trade with someone outside the group. Settings, Trade helper.

## [v2.139.0](https://github.com/amisia-loot/amisia/releases/tag/v2.139.0) (2026-12-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.138.0...v2.139.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(softres): the loot window and the roll frames name who reserved an item (F-297)

    When a reserved item drops, the names stand right under it: in the loot window, under the game's roll frames and in
    Amisia's roll window. Names are in class colour, yours is "you", and who is not in the group is grey. The tooltip now also
    names reservers who are not in the group, so a misspelt name no longer goes unnoticed. A reserved set piece counts for the
    set token that drops, and a reserved head of Onyxia or Nefarian for the other faction's one. Switch it off under
    Settings, Soft reserves.

- fix(softres): every export of softres.it is read in full (F-091)

    The LootReserve export gave nothing before. A CSV now also brings the raiders' notes and the softres +1, a note of several
    lines is no longer torn apart, and a name with a realm behind it finds its raider. A name that cannot be read is now shown instead of being
    dropped in silence, a missing column is named, and a text without any reservation no longer replaces your loaded list.
    A raid whose reserves are hidden on softres.it is not shared with the raid any more.

## [v2.138.0](https://github.com/amisia-loot/amisia/releases/tag/v2.138.0) (2026-12-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.137.3...v2.138.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): your own position on the dungeon map (F-290)

    Since the game update of 2026-12-05 addons get no position inside dungeons and raids. The map can now show a point
    where you stand again: switch on "Position" at the map. Amisia works the place out from the game's own
    navigation marker, and the circle around the point shows how sure it is. For this it borrows your tracked target
    while the map is open, so the game's arrow to your quest is gone meanwhile and comes back when you close the map.
    It pauses in combat. It is off by default and new, so please test it: `/amisia selftest position` outdoors tells you how
    well it works for you. "Follow" keeps your point in view and changes the level, and the line under the map names
    the next boss and how far away it is.

- feat(dungeons): a small dungeon map beside the game, boss portraits and twelve more maps (F-291)

    The dungeon map now also opens in a small window you can move and size: with "Map" on the dungeon bar, in the minimap
    menu, with `/amisia map small` or with a key of your choice (the game's key bindings, "Amisia: Dungeon map"). Bosses
    stand on the map with their portrait, grey once killed, the next one with a gold rim; a click opens the boss. Shadowfang
    Keep, Razorfen Kraul, Zul'Farrak, Dalaran, the Drowned City, Blackmaw Hold, Hyjal Summit, Alcaz Prison, the
    Excavation Site, the Shaper's Terrace, Krol'dok Stronghold and the Barrow Deeps have a map now. Please close WoW
    completely and start it again once after this update; a /reload is not enough.

- feat(dungeons): mark the bosses you want to kill (F-294)

    A right click on a boss of the dungeon map, the large one or the small one, marks it with the game's skull; the same
    works in the boss list of the dungeon bar. While a dungeon has marks, "next boss" means the next marked one, and the
    line under the map counts them: "Marked bosses: 1/3". Another right click takes a mark away, "Clear marks" in the list
    takes all of them. Marks are kept per character and stay for the next run.

- feat(dungeons): set tokens show their set pieces, and a boss's loot sorts by quality or drop chance (F-295)

    A click on a set token in a boss's loot, like "Corrupted Helm of the Sentinel", opens the set pieces it stands for, each
    with its class and spec, your class first. They have their tooltip, the wish star and the gain for you like any other
    item. With a spec chosen at the top only your own token and your own piece stay. Two words at the boss's name choose the
    order of the loot: "Drop chance" or "Quality".

- feat(characters): all your characters on one page, the new module Characters (F-292)

    Amisia has a new tab "Characters" (the addon "Amisia: Characters", folder Amisia_Characters, on from the start). It
    shows every character you have played with Amisia: level and experience, rest, item level, gold and the total, free
    bag slots, durability, professions, when you last played it and where it stands, and marks for a raid ID, a profession
    cooldown that is ready and mail that expires soon. A click opens the details with the worn gear and the mail, a
    right-click pins, hides or forgets a character. The page "IDs & cooldowns" puts the raid IDs of your characters side by
    side and lists their profession cooldowns. A card on the overview and one chat line after the login point to mail
    that expires within three days. `/amisia characters` opens the page. Log in once with each character and open its bank and
    mailbox once, so Amisia knows them; everything stays on your computer. Please close WoW completely and start it again once
    after this update; a /reload is not enough.

- feat(characters): which of your characters has an item (F-293)

    The page "Items" searches the bags, bank, mail and gear of all your characters and the counted guild bank, and the
    tooltip of an item names the characters that have it and where. Amisia's search finds your characters and their items
    too, and `/amisia characters <text>` searches at once. The tooltip lines can be switched off in the settings under
    "Characters".

- fix(raids): Council of Thorns has a portrait, a missing portrait is asked for again (F-296)

    Council of Thorns is Basaltus in the game, a creature the client does not know; its portrait now shows Elder
    Sendariel of the same council. A boss the client named no picture for (Valdrus Blackthorne) is asked for again
    a few seconds later instead of keeping the skull for the whole session.

## [v2.137.3](https://github.com/amisia-loot/amisia/releases/tag/v2.137.3) (2026-12-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.137.2...v2.137.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(raids): Onyxia shows her whole loot, and raid bosses show their set tokens (F-289)

    The data still took Onyxia's Lair for a closed Classic raid and left most of her loot out. Eleven more items
    show, among them the Sash of the Broodmother, Matron's Call and Eskhandar's Collar, in the gear planner too, and
    so do the three rewards of the quest for her head. The Corrupted tokens of Onyxia and Hyjal Summit and the
    shards of Barrow Deeps now stand in their boss's loot. Includes the save data of 2026-12-12.

## [v2.137.2](https://github.com/amisia-loot/amisia/releases/tag/v2.137.2) (2026-12-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.137.1...v2.137.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(raids): a boss's loot no longer lists the other faction's quest items (F-288)

    Onyxia's head stood in her loot twice: it is two items of the same name, one starting the Horde's quest and
    one the Alliance's. Amisia now shows only the one of your faction, and the same goes for other quest starters
    such as the two Crests of Lordaeron.

## [v2.137.1](https://github.com/amisia-loot/amisia/releases/tag/v2.137.1) (2026-12-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.137.0...v2.137.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(raids): Hyjal Summit shows its own loading screen (F-287)

    The raid list and the raid page show Hyjal Summit's own picture, the World Tree, instead of the general
    Kalimdor screen. The game does not list the new raids' screens yet, so the file was checked in game; Barrow
    Deeps keeps the general picture until its file is known.

- fix(raids): raid bosses show their whole loot again (F-286)

    Since 2.136.0 most bosses of Hyjal Summit and Barrow Deeps said "Amisia knows no loot of this boss" or showed
    only the items the guild had seen drop. Every Hyjal boss now shows its loot, Bandalar stands in the list once,
    and Council of Thorns and The Wild King keep the items the data files under another name of the same NPC.

- data(raids): the last scanned Hyjal Summit loot shows (F-285)

    After the gear scan of 2026-12-11 the game told Amisia slot and stats of the five Hyjal items it did not know
    yet: The Wild King now shows Sorlandris and the Darkened Apotheosis Signet, Council of Thorns five items.

## [v2.137.0](https://github.com/amisia-loot/amisia/releases/tag/v2.137.0) (2026-12-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.136.0...v2.137.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(raids): raid bosses show level 63, a portrait and the whole loot of the new raids (F-285)

    A raid boss now shows the level behind the client's skull (three above the raid, 63) instead of "??".
    Time-Lost Battalion shows Vaelorian instead of an empty circle, and Hyjal Summit and Barrow Deeps take the
    newest loot data: Council of Thorns, Time-Lost Battalion and The Wild King have their loot, and old awards of
    items such as the Totem of the Undergrove show their boss.

## [v2.136.0](https://github.com/amisia-loot/amisia/releases/tag/v2.136.0) (2026-12-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.135.0...v2.136.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(awards): the boss as an award's source (F-283)

    An award whose source Amisia did not see (no loot window of the boss) now takes the boss that drops the item
    from the loot data, in German where the NPC scan read the name. Older awards with "?" show the boss on the
    awards page without being changed, so the sync stays the keeper's. Trash and items of several bosses keep "?".

- feat(rolls): your own roll stays after the round ends (F-284)

    The roll window keeps your number beside the winner once a round ends (" · Du: Mainspec 57"); before, the
    result replaced it, so after a short round it was gone almost at once.

## [v2.135.0](https://github.com/amisia-loot/amisia/releases/tag/v2.135.0) (2026-12-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.134.0...v2.135.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(awards): plus-one counts off spec wins too (F-016)

    A player's plus-one now counts his OS awards as well as his MS awards, and the awards page shows the number on
    both rows. Officers who want main spec only switch off "Plus-Eins zählt auch Offspec" under Roll-Runden.
    Reserves, bank and disenchant still never count.

- feat(awards): ask before an award goes to another player (F-015)

    Choosing another winner for an award on the awards page now asks "<name> gets <item> instead of <name>?" first,
    since the item may already have been traded. The same player again, or a receiver for bank or disenchant,
    changes without a question.

## [v2.134.0](https://github.com/amisia-loot/amisia/releases/tag/v2.134.0) (2026-12-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.133.6...v2.134.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(lineup): paste the sign-up bot's raid plan (F-282)

    The lineup's "Einfügen" now reads the raid plan of an event of the sign-up bot (its address with /api/raidplan/,
    copied as raw data or from Firefox's tree view): every player goes into his group, the groups the plan calls
    "Bench" go on the bench, with role and, where the spec tells it, class. Discord names with a dot are kept as
    names to match instead of being dropped.

## [v2.133.6](https://github.com/amisia-loot/amisia/releases/tag/v2.133.6) (2026-12-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.133.5...v2.133.6) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(gear): the weapon picker stands beside Spielstil (F-249)

    With raid loot in the data the gear page shows the source filter "Raids", and the row of source filters had
    no more room for the weapon picker ("Waffen: ..."), which then covered two filters. The picker now stands in
    the row above, beside "Spielstil".

- fix(gear): the Raids filter finds the raid loot (F-249)

    The loot of Hyjal Summit and Barrow Deeps counted as dungeon loot. It is raid loot now: the source filter
    "Raids" of the gear page shows it, and the source line names the raid and its boss.

- data(raids): the raid loot shows (F-249)

    After the gear scan the game told Amisia slot and stats of the new raid items: the loot of the Hyjal Summit and
    Barrow Deeps bosses now shows in the boss loot and in the gear planner (two items still unknown).

## [v2.133.5](https://github.com/amisia-loot/amisia/releases/tag/v2.133.5) (2026-12-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.133.4...v2.133.5) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(raids): boss loot of Hyjal Summit and The Barrow Deeps (F-249)

    The bosses of Hyjal Summit and The Barrow Deeps know their loot now: about 150 items, assigned to the boss that
    drops them. The game does not tell addons these new items yet, so they show in the gear planner and in the
    boss loot once you have run `/amisia scan gear` and the data has been built again with your save file. The data
    also has the newest open community sources and the save file of 9 December.

## [v2.133.4](https://github.com/amisia-loot/amisia/releases/tag/v2.133.4) (2026-12-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.133.3...v2.133.4) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): the dungeon map note shows inside dungeons (F-146)

    The self-test in Ragefire Chasm showed that the game now hides the map, the position and the facing from addons
    inside instances. The note "Das Spiel zeigt deine Position hier nicht." of 2.133.3 waited for the map and so never
    showed; it now shows whenever you open the map of the dungeon you stand in. A map Amisia does not know no longer
    promises to learn its floors on your next visit, which the game no longer allows.

## [v2.133.3](https://github.com/amisia-loot/amisia/releases/tag/v2.133.3) (2026-12-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.133.2...v2.133.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): the dungeon map says when the game hides your position (F-146)

    Since the game update of 5 December addons may no longer see where you stand inside a dungeon. When you open
    the map on your own floor and the game gives no position, the hint at the top right now says "Das Spiel zeigt
    deine Position hier nicht." instead of leaving the arrow out without a word. Empty, zero, secret and failing
    positions no longer show an arrow in the wrong place.

## [v2.133.2](https://github.com/amisia-loot/amisia/releases/tag/v2.133.2) (2026-12-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.133.1...v2.133.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(dungeons): client build 1.60.1.71346 and the save files of 2026-12-08 and 2026-12-09 (F-249)

    The client now has the maps of Hyjal Summit and The Barrow Deeps, so both raids carry the game's instance id.
    Four summoned bosses join their dungeons with creature and portrait: Theldren (Blackrock Depths), Isalien (Dire
    Maul), Jarien and Sothos (Stratholme) and Mor Grayhoof (Lower Blackrock Spire). Twelve items changed price or
    binding, twelve talents their values; the save file of 2026-12-09 adds eleven item sources from kills.

- fix(ui): the window "Gilden-Warteschlange" keeps its frame whole (F-227)

    With one battleground and no guild member waiting, the window was lower than the corners of its frame: the
    side edges stood out above the title bar and the corner behind the "-" and the x was missing. The window is
    now always as high as its frame needs.

## [v2.133.1](https://github.com/amisia-loot/amisia/releases/tag/v2.133.1) (2026-12-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.133.0...v2.133.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(rolls): the roll frame shows the winner's name whole; practice round fixes (F-279)

    The top right corner of the roll frame no longer cuts the winner off ("Gewinner: Ka..."): the text gets
    smaller when the name is long, and only the name shows when even that does not fit. In the practice round the
    name list of "Eintragen" holds the practice raiders, the upgrade line says that a practice asks nobody, the tie
    case is always a tie, and case 1 names who has full bags.

- fix(ui): windows open in front (F-279)

    Every Amisia window comes to the front when it opens instead of staying behind one shown earlier. A new round
    brings the roll window to the front and above an open main window (the game's own questions, like bind on
    pickup, stay above it), and the roll frame to the front; the question "Hand X to Y?" shows above the roll frame.

## [v2.133.0](https://github.com/amisia-loot/amisia/releases/tag/v2.133.0) (2026-12-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.132.0...v2.133.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(rolls): practice round for the loot lead (F-279)

    "Probe" on the Rolls page starts a round only on your client: six made-up raiders roll over the round's time,
    one reserved, one with a plus-one, one with full bags, one passes, one never answers. The roll frame and your roll
    window open as in a real round, the announcement and the result show only in your own chat with "[Probe]", and
    "Vergeben" only tells who would have got the item. Each click shows the next of three cases: a plain round, a
    tie with its tie-break, a reservation. Also /amisia roll probe [item].

- feat(rolls): rounds shared with raiders of other roll and loot council addons (F-280, F-281)

    A raider who only runs the other roll addon now gets that addon's own roll window when you start a round, and
    the award lands in its award list; when its lead starts a round, your roll window opens with its buttons, even
    in a boss fight, and shows the winner. With the loot council addon you answer its lead's session in your roll
    window, and as leader or master looter your rounds open its window for its raiders, whose rolls and answers come
    back into your roll frame. Two switches under Roll-Runden, both on.

## [v2.132.0](https://github.com/amisia-loot/amisia/releases/tag/v2.132.0) (2026-12-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.131.3...v2.132.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(map): departure times measured on the ride even while walking on deck (F-278)

    Riding a zeppelin or ship now times its route wherever you walk on deck: after about 30 seconds of the ride
    Amisia knows when it left and says "Departure times to X measured on the ride." once. It follows the route's
    calculated path; standing at the dock or riding a mount along the shore measures nothing. On board the window
    shows the arrival time.

## [v2.131.3](https://github.com/amisia-loot/amisia/releases/tag/v2.131.3) (2026-12-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.131.2...v2.131.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): departure window fits long place names and explains its times (F-267)

    The window at a zeppelin tower or dock grows with its longest line instead of cutting it off, and German
    place names with an article read right ("Zeppelin zum Basislager von Grom'gol" instead of "nach Das
    Basislager…"). Without a measurement it now says what to do: stand still on board until it leaves, or
    right-click the window as it leaves. Hovering it explains the colours, "~" and "?"; on board the head names
    the destination and the row shows the arrival time.

## [v2.131.2](https://github.com/amisia-loot/amisia/releases/tag/v2.131.2) (2026-12-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.131.1...v2.131.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-12-06 23:15

    The latest save data is built in: 2 new items, 73 new item sources and 120 corrected ones, the guild's
    newest boss kills for the drop chances, 29 more observed quests, 20 quest items and the dungeon coin also
    seen in Lower Blackrock Spire.

## [v2.131.1](https://github.com/amisia-loot/amisia/releases/tag/v2.131.1) (2026-12-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.131.0...v2.131.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(gear): the gear planner returns from a guild member's gear to your own character (F-277)

  After "Ausrüstung ansehen" the planner stayed on the member: the side bar, the tab "Ausrüstung" or another page
  and back did not bring your own character back, only the name menu's "Meine". Picking the planner in the side
  bar or a tab, or leaving the page, now shows your own character again.

- fix(gear): a member's gear no longer shows "Wird geladen ..." without end (F-277)

  Opening the same member again within 30 seconds after a "teilt nicht" or an older Amisia waited for an answer
  that never came; a group member read through the game's inspect that gave no answer waited forever too. The
  view now shows the last answer, the saved gear or the "Noch keine Ausrüstung" note.

- fix(gear): a member asking for your gear gets your new level and spec after a level-up or spec switch (F-277)

  With the same items the answer was "nothing new", so the asker kept the old level and spec and scored the gear
  for the wrong spec.

- fix(gear): filling empty rows from a template checks the shield against the weapon you keep (F-239)

  A stored two-hander now refuses the template's shield, and a stored one-hander takes it.

- fix(dungeons): a dungeon quest whose pre-quests differ by faction or class no longer stays locked (F-178)

  A quest that needs the Alliance's or the Horde's version of a step (e.g. Uldaman's "The Stone Watcher")
  counted both versions as required, so the group's quest state called it "noch nicht annehmbar" and never
  offered to share it.

- fix(runs): the run's Mob-XP no longer jumps by a whole level when the bar wraps before the level (F-180)

  Two XP readings between the bar wrapping and the client telling the new level counted almost a whole level
  of XP extra.

- fix(quests): the quest limits use the new level right after a level-up (F-253)

  A quest page or tooltip read just as the level went up could keep the old level until the next quest event,
  so quests of the new level stayed "ab Stufe N".

- fix(quests): a quest chain shows at most 40 quests (F-253)

  A chain with many branches could list a few more than the cap.

- fix(map): resetting the window positions also resets the "Abfahrten" window (F-267)

  "Fensterpositionen zurücksetzen" put every Amisia window back except the departure times at a dock; a dragged
  "Abfahrten" window now returns to its start above the middle of the screen as well.

- fix(points): a /reload during a DKP bid round no longer counts paid items twice against the bid (F-273)

  The round restored after a /reload forgot which won items were already paid and in the frozen standings, so a
  bidder could bid that much less than they had ("Mehr als frei"). The paid rounds are now kept with the round.

- fix(bank): a pledge heard before the needs list arrived is kept (F-033)

  A member who logged in and heard a pledge before the officers' list came dropped it for good; it is now kept
  until the list says the material is not needed, as the saved pledges already were.

- fix(calls): a "jetzt" call lives its two hours by the realm clock (F-211)

  A call without a time counted its life from the PC clock and ended by the realm clock; with a PC clock behind
  the realm it ended at once, ahead of it it lived too long. Both now use the realm clock.

- fix(lineup): a sign-up for a night that has passed no longer counts toward the four nights per raider (F-087)

  Across midnight in a long session, yesterday's sign-up of a raider still counted, so a fourth coming night was
  refused until a /reload.

- fix(drops): reaching the hourly request cap of the drop exchange waits until the cap frees (F-189)

  A pull that hit the cap asked the same member again about once a minute; each round made the sender answer
  in full and could use up its share for this asker for the session. The member is now asked again only when
  the cap has room, and a whole-bucket request whose send failed no longer blocks that bucket for a week.

- fix(collect): reaching the hourly request cap of the source exchange waits until the cap frees (F-189)

  The same loop as in the drop exchange: a capped pull no longer asks the member again every minute.

- fix(comm): a shared state dropped on arrival is reported as lost, so the raid sync asks again (F-189)

  A raid state that arrived with a wrong part count or over the per-sender bounds was dropped silently; the
  raid sync now hears of it and asks for it again, as it already did when a state ran out of time.

- fix(awards): the conflict bar names a note the keeper cleared instead of "geändert" (F-025)

  When the keeper had cleared an award's note (or its receiver) that your own change also touched, the bar
  only said "zuerst geändert: geändert"; it now says what the keeper did, e.g. "Notiz gelöscht".

- fix(points): the player shown under the standings is highlighted at once on the first open (F-032)

  The detail showed a player but no row was marked until the next refresh; the raid archive had the same
  slip and marks the shown raid at once too.

- fix(lineup): the right-click menu of a player acts on that player even if the list changed meanwhile (F-083)

  The menu remembered the row, not the name: when a sync or an import removed someone above while the menu was
  open, the click hit the player who moved into that row. It now looks the name up on the click and does
  nothing when the player is gone.

## [v2.131.0](https://github.com/amisia-loot/amisia/releases/tag/v2.131.0) (2026-12-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.130.0...v2.131.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(members): view a guild member's gear in the gear planner (F-277)

  The menu of a row under Gilde > Mitglieder now offers "Ausrüstung ansehen": the gear planner opens with that
  member's model, worn items with their enchants, level, spec and rating, read-only. A member with Amisia sends the
  gear only when asked and only to the asker; an offline member shows the last state you saw, with its age, and a
  group member without Amisia is read through the game's inspect. "Meine Ausrüstung mit der Gilde teilen" in the
  settings (on) turns sharing off.

## [v2.130.0](https://github.com/amisia-loot/amisia/releases/tag/v2.130.0) (2026-12-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.129.1...v2.130.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): a boss's loot no longer lists grey items (F-271)

  Grey vendor trash that every boss drops filled the loot list under Dungeons & Raids; it is left out now, while white
  items, materials and recipes stay.

- fix(locale): the English client shows a level as "Level n" again, not "Tier n"

  The German "Stufe %d" served both a character's level and a mage scroll's tier, so English players read "Tier 60"
  in the gear planner, its tooltips and bug reports. The mage scrolls keep "Tier n", everything else says "Level n".

- feat(rolls): a roll round survives the loot lead's /reload, warns about full bags and shows what is left (F-273)

  When the loot lead reloads during a round, the round comes back afterwards with its rolls and its time left and
  ends as usual, so the raiders still see the winner; rolls made during the loading screen are entered by hand. A
  raider whose bags were full at the start shows a red "voll" in the roll frame, and "Vergeben" asks with a warning.
  The roll frame's hint line says how many items still lie in the open loot window.

- feat(rolls): one round for several copies of an item (F-274)

  When the open loot window holds an item two to five times, the round is for all copies: the announcement says
  "(2x)", the result names a winner per copy, and a tie for the last places rolls again only for those places.
  Raiders' roll windows show every winner; points rounds stay at one copy.

- feat(feedback): bug reports carry the sender's context (F-275)

  A bug report from the Feedback page now also sends the client version and build, the group (raid or party with its
  size, or alone), the instance with its difficulty and how many Amisia errors came since the login. The author sees
  them in the report's detail line in his own language; reports from older versions arrive without them.

- feat(loot): "Zufall" target and "Rezepte" rule kind (F-276)

  A loot rule can now give its items to a random candidate of the loot window ("Zufall"); the raid chat line and the
  award name the one picked, and the dry run says "to a random candidate" without drawing. The new rule kind
  "Rezepte" takes every recipe, plan, pattern and formula below epic to the bank, a random candidate or a named
  player. Reserved, prioritised and wished items stay untouched as before. Officers on older Amisia versions drop a
  rule set that uses either.

## [v2.129.1](https://github.com/amisia-loot/amisia/releases/tag/v2.129.1) (2026-12-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.129.0...v2.129.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(gear): sources for 434 more items: PvP rank gear, quest rewards, dungeon, rare and mob drops (F-272)

  The gear planner's list "ohne bekannte Quelle" shrinks from about 1060 to about 630 items. The new sources come from
  ForeverDB's item data, only what players saw in Forever or the Forever client names, never Classic data: the Premier
  PvP gear with its rank quartermaster, the new Forever quests, and drops of dungeon bosses, rares and mobs.

- feat(dungeons): choose "Alle" or a spec in the spec menu to filter a boss's loot, sorted by drop chance (F-271)

  The spec menu over a boss's loot now starts with "Alle": everything the boss can drop, for every class. A spec there
  shows only what that spec can wear and use, plus your wishes. The "Nur für dich" box is gone. The loot is sorted by
  drop chance, the highest first, unknown chances last. The portrait at the top right shows the boss you chose.

## [v2.129.0](https://github.com/amisia-loot/amisia/releases/tag/v2.129.0) (2026-12-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.128.1...v2.129.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): dungeon maps without a visit, with the bosses and the entrance (F-270)

  The part "Karte" now shows a map for 19 dungeons and raids even if you never entered them: the game's own minimap
  tiles, floor by floor, with zoom and drag. Skulls mark where the bosses stand (name on hover, grey once killed in
  your run) and a mark shows the entrance; the spots come from Classic data and may differ in Forever. Where the game
  has its own map art, that still wins.

- feat(dungeons): a boss's whole loot for every class, real names and portraits for every mob (F-269)

  The boss view lists everything a boss or mob can drop, also cloth, grey items and other classes' gear, with its
  chance; "Nur für dich" brings back only your upgrades and wishes. Mobs no longer show as "NPC 11323": the data takes
  the names from QuestieDB, the game shows the names your NPC scan read, and every dungeon source carries its NPC, so
  portraits stay right. Player names the collector once took for a boss are gone.

## [v2.128.1](https://github.com/amisia-loot/amisia/releases/tag/v2.128.1) (2026-12-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.128.0...v2.128.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-12-06 00:21 and refresh the open sources (F-268)

  48 more guild kills sharpen the own drop chances; the community drop tables, vendor prices and timetables
  are fetched again, so some bosses list more loot and a few item sources moved.

## [v2.128.0](https://github.com/amisia-loot/amisia/releases/tag/v2.128.0) (2026-12-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.127.2...v2.128.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(data): vendor prices, currencies and standings from open community data (F-268)

    Gear sources now name what a vendor asks: gold, currencies such as the Tarnished Undermine Real, marks and
    honor, and the standing needed. The game's own merchant window counts first, then open community data from
    Forever. Horde Premier PvP gear has its quartermasters, and key steps use places players saw in Forever.

- feat(data): drop chances from other players' counts in Forever (F-268)

    Bosses the guild has killed fewer than five times now show how often other players saw an item drop, e.g.
    "Community: 9 of 41 kills (22 %)", taken from the one open community source with the most kills and never
    mixed with the guild's counts. Without any Forever count, a Classic chance is shown grey as "Classic: ~12 %".

- feat(map): calculated departure times for routes nobody measured yet (F-268)

    Zeppelins and ships now carry a calculated round (period and dock times) from Shortest Path Forever. Once one
    departure is seen or a guild member shares one, the window and the dock tooltip show the time with "~" and
    "round calculated"; your own measurement or a guild member's replaces it at once.

## [v2.127.2](https://github.com/amisia-loot/amisia/releases/tag/v2.127.2) (2026-12-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.127.1...v2.127.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(guild): guild queue gear visible, footer text not cut (F-227)

    The settings gear of the guild queue window now shows in its title bar (it lay under the frame's border),
    and "Nobody of the guild is waiting" uses the whole row instead of being cut off.

## [v2.127.1](https://github.com/amisia-loot/amisia/releases/tag/v2.127.1) (2026-12-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.127.0...v2.127.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(guild): guild queue with battleground icons, narrower and tidier (F-227)

    The guild queue window shows each battleground with the icon of its Mark of Honor, marks your own queue
    with a gold edge and shows the estimate as a time ("0:12 / 5:30"). It is narrower, and the settings sit
    behind a gear in the title bar instead of a link row at the bottom.

## [v2.127.0](https://github.com/amisia-loot/amisia/releases/tag/v2.127.0) (2026-12-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.126.0...v2.127.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(prof): no false "ready" for a cooldown that still runs (F-258)

    Amisia no longer announces Dedicated Study or another profession cooldown as ready when the game briefly
    reports no cooldown while hours are still left: a cooldown never ends early, so only a "ready" close to the
    known time, or right after you used the spell, counts.

- fix(gear): drop alert for items in your gear plan (F-042)

    An item you picked in the gear planner for your current spec now raises its own alert "In your plan" with
    the wishlist sound when it drops, even if it is no upgrade or upgrade alerts are off; items you already have
    stay silent.

- fix(prof): own cooldowns of deleted or long-gone characters age out (F-232)

    Each own character's cooldown entry now remembers its character and when it was last read. A new character
    under an old name starts fresh, and an entry not read for 30 days whose cooldowns are all ready is removed on
    load, so it no longer shows as ready at login or hides that name in the guild list. The cap of 50 keeps the
    characters seen most recently.

- fix(data): Barkskin Burrow goods ask for their standing, Alliance rank weapons count as PvP (F-132)

    The Barkskin Burrow quartermaster's goods now show the standing they need. Captain O'Neal's honour weapons
    count as PvP rewards, so the PvP filter hides them like the armour.

- fix(data): quest levels and required levels from QuestieDB (F-048)

    The quest list and the dungeon quests now take the quest level and the required level from QuestieDB where
    Amisia had none or where AllTheThings' value differed; a level the game itself showed still wins.

- feat(dungeons): access steps with quest givers, places, waypoint and world map (F-266)

    The Access tab now shows each key with what it opens, whether one of the group is enough or everyone needs it,
    and whether you have it, then every step to get it for your faction: quest givers or places with zone and
    coordinates, one line of what to do, ticks from your quest log and bags, and two buttons that set a waypoint or
    open the world map there. Scholomance, Stratholme, Dire Maul, Gnomeregan, Zul'Farrak, the Scarlet Monastery and
    Upper Blackrock Spire now have steps too, including the forging at the lava lake in Un'Goro Crater.

- feat(map): departure times of the zeppelins and ships (F-267)

    At a zeppelin tower or ship dock a small window "Departures" now shows per destination when the ship arrives
    or, while it lies at the dock, when it leaves (green); the tooltip of a dock's pin on the world map shows the
    same and counts down. Amisia learns the times when you ride along standing still (one full round measures a
    route), when you report "Leaves now" in the window's right-click menu, or from a guild member who measured
    them. /amisia departures lists your faction's routes. Three switches under Settings, Map and waypoint.

## [v2.126.0](https://github.com/amisia-loot/amisia/releases/tag/v2.126.0) (2026-12-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.125.3...v2.126.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): dungeon cards, a dungeon picker and the currencies of each dungeon (F-265)

    The Dungeons page now starts with picture cards: each shows the dungeon's level, its open quests ("! N"),
    its keys (grey while you lack one; hover for what it opens, who needs it and the next step to get it; click
    for the Access tab) and the currencies you got there. "Table" brings the table back. In a dungeon's view a
    picker lists every dungeon in three level columns, yours in orange. Amisia learns which dungeon gives a
    currency (such as the tarnished Real) when one of your characters gets it there (not from quests).

- refactor(layer): remove Amisia's own layer part (D-195)

    Amisia no longer detects or changes layers: the window "Layer" with its chip and bar, "Change layer", "Help",
    the layer settings, the layer self-test and the key binding are gone. Use the widely used layer addon for that
    instead; Amisia's saved layer lists and settings are cleared on the next login.

- feat(raid): export attendance as CSV (F-264)

    The Statistik page has a "CSV" button for officers: it shows the players as the list shows them (range,
    class, role, order) as CSV to copy into Excel or Google Sheets, with attendance, raids, bosses, bench, late,
    items, items per raid, streak, last item and characters. "List" brings the list back.

- feat(loot): new page Loot lists the items looted in raids, dungeons or everywhere (F-261)

    The new page Loot in the Raid tab lists the last 200 rare and better items anyone looted, with time, player,
    item and the boss just killed. You can search it, filter it by quality, copy it as CSV and clear it. The new
    setting "Record loot" (Settings, Recording) says where: in raids (default), in raids and dungeons, or always.
    The list stays on your computer and is never sent.

- feat(gear): search all items from the gear page (F-263)

    The gear page has a search box in its head row: "Search all items ..." finds every item from dungeons, raids,
    quests, vendors and professions by part of its name and lists it with slot, source, map button, your gain and a
    wish button, best upgrades first. An item link (Shift-click) or an id shows just that item; Escape or a view tab
    goes back.

- feat(professions): "Ask guild" button asks the guild for its recipes, every 30 minutes (F-262)

    The professions overview has a new button "Ask guild": it asks every guild member with Amisia for their recipes
    at once, instead of waiting for the question after the login. The answers come within a minute. The button can
    be used every 30 minutes and shows the minutes left; inside an instance the question waits until you are out.
    /amisia crafters ask does the same. Members without Amisia stay invisible: no addon can read other players'
    professions.

- fix(dungeons): Lady Illucia Barov gets her portrait (F-260)

    All boss portraits were checked against the game's own names. Lady Illucia Barov in Scholomance was the only
    boss without a known creature and showed a skull; she now shows her own picture.

## [v2.125.3](https://github.com/amisia-loot/amisia/releases/tag/v2.125.3) (2026-12-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.125.2...v2.125.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): boss portraits no longer show another boss's face (F-260)

    A boss portrait could show the face of a boss from a dungeon opened before, such as an orc in place of Onyxia.
    Each boss now gets its own picture. The self-test (/amisia selbsttest) lists the pictures it found under
    "Bossbilder".

## [v2.125.2](https://github.com/amisia-loot/amisia/releases/tag/v2.125.2) (2026-12-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.125.1...v2.125.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): clean round boss portraits everywhere (F-260)

    Boss portraits on Dungeons & Raids, in the run timer window and on a dungeon's header picture are now the game's
    own round pictures, as on the target frame, inside the gold ring. Before, a square boss model spilled over the
    ring and often showed odd parts of the boss, like Onyxia's claw. A boss the game has no picture for shows the skull.

## [v2.125.1](https://github.com/amisia-loot/amisia/releases/tag/v2.125.1) (2026-12-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.125.0...v2.125.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-12-04 14:03

    The latest save data is built in: 28 new item sources and 32 corrected ones, mostly vendors and the auction
    house, two more drop observations and the newest observed quests.

## [v2.125.0](https://github.com/amisia-loot/amisia/releases/tag/v2.125.0) (2026-12-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.124.0...v2.125.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): each raid gets its own picture in the raid list (F-259)

    Onyxia's Lair, Hyjal Summit and Barrow Deeps no longer share one dragon picture. A raid now shows the game's own
    dungeon journal picture where the client has one, and the two new raids show a fitting loading screen until their
    own arrive with the data after their release.

## [v2.124.0](https://github.com/amisia-loot/amisia/releases/tag/v2.124.0) (2026-12-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.123.2...v2.124.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(prof): Dedicated Study and missing materials on the profession cooldowns (F-258)

    The professions legacy talent Dedicated Study now shows on the cooldown tab with its own line, bell and ready
    alert. A cooldown whose recipe lacks something now names what is missing, with the count, on the tab, in its
    tooltip, in the login line and in the ready alert.

## [v2.123.2](https://github.com/amisia-loot/amisia/releases/tag/v2.123.2) (2026-12-03)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.123.1...v2.123.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-12-03 17:18

    The latest save data is built in: 21 new item sources and 14 corrected ones, the guild's newest boss kills
    for the drop chances, two more observed quests and one more place on the map.

## [v2.123.1](https://github.com/amisia-loot/amisia/releases/tag/v2.123.1) (2026-12-03)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.123.0...v2.123.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): class crests over the gear planner's list instead of the slot symbols (F-257, F-252)

    The row over the suggestions now shows the nine class crests, your own class first: a click plans for that
    class, your own crest brings your character back, the shown one has a gold frame. The row of slot symbols is
    gone; you choose a slot on the model as before. "All slots" stands at the right end of the row, and a second
    click shows the chosen slot again.

- fix(settings): the settings' tabs stand A to Z by name (F-200)

    Under "Settings" the tabs are sorted by their name again (in German: Allgemein, Ausrüstung, Berufe, Dungeons &
    Raids, Gilde, Raid, Talente; in English by the English names). The sections inside a tab keep their order.

- fix(duels): the duel card's colours read from your side (F-116, F-118)

    Green now means good for you and red bad for you: "You vs him" is green while you lead and red while you
    are behind, and another player's streak is called "His streak", green while he keeps losing and red while
    he keeps winning. Where you are his nemesis or favourite foe the line says "you" instead of your name.

## [v2.123.0](https://github.com/amisia-loot/amisia/releases/tag/v2.123.0) (2026-12-02)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.122.0...v2.123.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(guildqueue): the folded guild queue bar keeps its buttons inside and its title on the left (F-227)

    Folded, the minimise and close buttons stuck out above the slim bar and the title sat against them. Now both
    buttons sit inside the bar at its right end and the title starts at its left; opened again, the window looks
    as before.

- feat(gear): plan gear for another class in the gear planner (F-257)

    A click on your name at the top left of the gear planner lists the other classes. With one chosen, the planner
    shows that class's suggestions without your own items, under "Plan for: <class> · <spec>"; a click makes an item
    that class's choice, kept for all your characters, and the model wears its targets. Goals and wish list stay
    your own and are grey meanwhile; "Mine" brings your character back.

## [v2.122.0](https://github.com/amisia-loot/amisia/releases/tag/v2.122.0) (2026-12-02)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.121.0...v2.122.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(guildqueue): the folded guild queue window shows a clean title bar (F-227)

    Folded, the window's frame stuck out far above and below its title bar. The folded window now lies on a
    slim ground of its own; the frame comes back when it opens.

- feat(quests): quests are a module of their own, off by default (F-253)

    The page Quests, the quest items to clear away and the window of an item that starts a quest moved to the new
    addon "Amisia: Quests" (folder Amisia_Quests), which needs Dungeons & Raids and is off after the update: switch
    it on under Settings > Modules. Dungeons & Raids keeps the dungeon quests with their limits; their two settings
    now stand in the section "Dungeon quests". The page Amisia versions shows the module by its own symbol.

- feat(gear): slot filter and a list of every slot in the gear planner (F-252)

    Over the planner's list a row of slot symbols picks the slot (one for both rings, one for both trinkets),
    the chosen one framed in gold. "All" lists every slot with its three best items under a head; a click on the
    head shows that slot alone. The best item of a slot on the level range carries "BiS" in its line.

- feat(dungeons): calmer tables for Dungeons and Raids with access, quests and plaques (F-251)

    The tables have the columns Access (a tick, a red cross with the missing key in the tooltip, or a question
    mark for Forever's own instances whose keys are unknown) and Quests ("done / all"). Forever's own instances
    carry a green "NEW" plaque behind their name, raids not yet open their opening day. Raid sizes and their groups
    are coloured (10 green, 20 blue, 40 purple), the level column shows the level, and upgrades, gain per run and
    value moved from the line under the name into the row's tooltip. "Raids open on 09.12.." lost its second dot.

## [v2.121.0](https://github.com/amisia-loot/amisia/releases/tag/v2.121.0) (2026-12-02)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.120.0...v2.121.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): calmer boss loot with level, place and kind, chance and recipes (F-250)

    The bosses of Dungeons and Raids show "Stufe N" under their name; the item and upgrade count moved into the
    row's tooltip. The chosen boss's head has a bigger portrait with a level plaque, its kind and rank where the
    NPC scan read them ("Stufe 19 | Humanoid | Elite") and a gold line. Each loot row names its place and kind
    from the client ("Waffenhand, Streitkolben"), shows the chance as "32 %" (empty instead of "Chance
    unbekannt", the full text in the tooltip) with an upgrade's gain in green beside it, and the recipes the
    profession data names the boss as the drop of follow as a foldable group "Rezepte (N)".

- feat(runs): a dungeon reset by someone else starts a new run (F-254, D-182)

    Inside a 5-player dungeon the run now remembers which copy of the dungeon it belongs to, read from the
    first creature you target, mouse over, see as a name plate or loot. A creature from another copy ends the
    old run as the reset message does, so a reset by another group member no longer adds the new run onto the
    old one. `/amisia selbsttest` shows the copy.

- feat(selftest): the self-test compares the bag count of one item (F-255)

    A new line checks the client's item count against Amisia's own count of the stacks in your bags, so the
    counts for crafting, mage scrolls and the bank-or-bag hint can be trusted.

- feat(gear): own weights also read bracketed scale lines (F-256)

    "Paste" in the weights window now also takes the bracketed scale lines that simulations, guides and weights
    addons offer for copying, whatever word stands at their head. Amisia keeps the stats it knows, lists the
    others in the preview, and of two names for the same stat the larger number counts.

## [v2.120.0](https://github.com/amisia-loot/amisia/releases/tag/v2.120.0) (2026-12-01)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.119.0...v2.120.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-12-01 20:51

    The latest save data is built in: one new item, the guild's newest boss kills for the drop chances, more
    observed quests and six more places on the map.

- feat(dungeons): Hyjal Summit and the Barrow Deeps list their bosses (F-249)

    The raids page and the search now know the bosses of the two new raids before they open: the 13 of Hyjal
    Summit and the 8 of the Barrow Deeps, each with its NPC for the portrait. They come from the raids'
    achievements in the game client, in the achievements' order (the kill order is not known yet).

## [v2.119.0](https://github.com/amisia-loot/amisia/releases/tag/v2.119.0) (2026-11-30)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.118.0...v2.119.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): show profession cooldowns from one hour on (F-248)

    Berufe > Abklingzeiten, the ready alert and the login line now also count short cooldowns such as Iron to Gold
    and Mithril to Truesilver, not only those of 20 hours and more. They stay with your own characters: the guild
    still hears only the long ones, so older versions keep reading the message.

## [v2.118.0](https://github.com/amisia-loot/amisia/releases/tag/v2.118.0) (2026-11-30)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.117.5...v2.118.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(rolls): tell the loot lead who has full bags when a round starts (F-247)

    A raider with Amisia whose bags have no free slot tells the loot lead when a roll round starts. The lead's
    roll window lists them as "Taschen voll", and the lead's chat warns when such a raider wins, so they can make
    room before the item is given.

## [v2.117.5](https://github.com/amisia-loot/amisia/releases/tag/v2.117.5) (2026-11-30)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.117.4...v2.117.5) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-30 00:02

    The latest save data is built in; it brings one changed trainer entry and otherwise only the new stamp.

- fix(layer): set the swap party's loot method only out of combat (F-221)

    When a player Amisia did not invite joined the swap party during a fight, the old loot method was meant to
    come back, but the game refuses that change in combat and it was lost. It now waits for the fight's end.

## [v2.117.4](https://github.com/amisia-loot/amisia/releases/tag/v2.117.4) (2026-11-30)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.117.3...v2.117.4) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-29 23:53

    The latest save data is built in: new item sources, quests, quest items, recipes and boss kills, which also
    reach the drop list on the website.

- fix(calendar): make raid and dungeon events without an instance where the game lists none (F-217)

    WoW Forever names no instances for calendar events, so "Termin anlegen ..." showed an empty instance list
    and refused every raid. The instance field is now left out there, and the event is made without one.

- feat(lineup): clear the whole list of a night (F-161)

    "Mehr" > "Liste leeren" in the lineup takes every name of the night off the list after a confirmation, for
    example after a list that was pasted wrong. Sign-ups from the calendar and from Amisia come back with the
    next match.

## [v2.117.3](https://github.com/amisia-loot/amisia/releases/tag/v2.117.3) (2026-11-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.117.2...v2.117.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-29 19:55

    The latest save data is built in: new item sources, quests, quest items and boss kills, which also reach
    the drop list on the website.

- fix(calendar): list the raids and dungeons when making an event (F-217)

    The instance list of "Termin anlegen ..." said "Das Spiel nennt keine Instanzen.": the game names them
    only while an event is open. Amisia now opens a short draft of its own, reads the list and closes it.

- fix(lineup): read a Discord event copied from the browser's tree view (F-223)

    Pasting an event that Firefox showed as a tree (select all, copy) filled the lineup with its field names.
    The lineup and "Aus Discord ..." in the calendar now read that copy too, and a line copied before the JSON
    no longer stops it.

## [v2.117.2](https://github.com/amisia-loot/amisia/releases/tag/v2.117.2) (2026-11-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.117.1...v2.117.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-29 17:47

    The latest save data is built in: new item sources, quests, quest items and boss kills, which also reach
    the drop list on the website.

- fix(lineup): sign-ups of the Discord bot's Forever template get their class from the spec (F-223)

    Checked on a real event: the template lists the roles (Tank, Melee, Ranged, Healer) where a class would
    stand, so pasted sign-ups had a role but no class. A spec of one class only (Shadow, Balance, Combat, ...)
    now gives the class; Protection, Holy and Restoration, shared by two classes, give the role only.

## [v2.117.1](https://github.com/amisia-loot/amisia/releases/tag/v2.117.1) (2026-11-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.117.0...v2.117.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- perf(core): less work in the background, in raids and during timed runs (F-184)

    The hover driver of row buttons no longer ticks 20 times a second while no such row is shown; addon
    messages of other addons no longer cost a name lookup, and the own realm is read without new tables;
    the loot toast and the route bar on the world map make no garbage per frame; an XP, gold or loot gain
    in a timed run updates only the run window's values; the planner's enchant squares build their options
    once; the search keeps folded texts; an item the server cannot describe no longer refreshes a page in a
    loop; a suffix without kept stats is not looked at on every bag update.

- fix(sync): a broken whisper no longer raises a Lua error in the message check (F-012)

    A version or call answer missing its number field was refused with a Lua error instead of being dropped.
    A blob set pushed out by a fourth one is now reported as lost, so its asker asks again, and one timer
    watches all open sets.

- fix(sync): /amisia version waits for the whole guild before it lists (F-012)

    Outside a raid the guild answers within 16 seconds; the list came after 10 and missed the later half.

- fix(professions): bound reagents looted after a quiet login reach the guild (F-242)

    When the first message after login had nothing to say, later changes were never sent until the next
    loading screen; a message the queue refuses is tried again later instead of counting as said.

- fix(weights): typing a weight no longer moves the rows under the box (F-230)

    A weight going from 0 to a value moved the rows, so the next keys went to another stat; the rows now
    keep their place while you type and follow when you leave the box.

- fix(gear): the planner search stops waiting for names the server cannot give (F-123)

- fix(map): the light no longer follows the map pin inside instances or in a fight (F-206)

    Following the client's pin is a client call D-62 allows only outside instances, fights and the chat
    lockdown; it follows again after the fight or once you are outside.

- fix(dungeons): a just turned-in dungeon quest no longer shows as open again (F-134)

    The client's completed flag can lag behind the turn-in, and the list, bar and map took it as open.

- fix(raidnote): a note pasted from a spreadsheet is sent, and a cut keeps the last whole letter (F-196)

    Tabs become spaces instead of the note being refused as "too long", and a note cut at its limit no
    longer drops a complete last letter.

- fix(points): a pasted block whose part is not loaded says so instead of an empty line (F-202)

- fix(calendar): a burst of calendar changes refreshes the page once (F-096)

- data(data): add the save file of 2026-11-29 16:42

    The evening's save data is built in: new item sources, quest items, dungeon entrances and boss kills,
    which also reach the drop list on the website.

- data(data): add the save file of 2026-11-29 14:43

    The afternoon's save data is built in: more quest givers and enders, quest items and item sources.

- revert(dungeons): remove the marks for dungeon quests with objectives outside the instance (F-246)

    The marks "outside only" and "also outside", their tooltip lines and the header count of the dungeon quest list
    are gone again, and Amisia no longer keeps where an objective of a dungeon quest moved on; what 2.117.0 kept of
    it is deleted from the saved data.

## [v2.117.0](https://github.com/amisia-loot/amisia/releases/tag/v2.117.0) (2026-11-29)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.116.1...v2.117.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): mark dungeon quests whose objectives lie outside the instance (F-246)

    The quest list of a dungeon now marks quests that still need something outside the instance with "outside
    only" or "also outside", the tooltip names each such objective with its zone (or the other dungeon it lies
    in), and the header counts them. The objectives come from QuestieDB and from what Amisia sees while you play:
    when an objective of a dungeon quest moves on outside the instance, the zone is kept (on this computer only)
    and reaches the quest list with a later data build.

- data(data): add the save file of 2026-11-29 10:36

    The morning's save data is built in: 8 new item sources (38 changed), 3 quest items, 1 trainer and 11 boss
    kills, which also reach the drop list on the website.

## [v2.116.1](https://github.com/amisia-loot/amisia/releases/tag/v2.116.1) (2026-11-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.116.0...v2.116.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-28 20:14

    The evening's save data is built in: 16 new item sources (15 changed), 5 quest items, 1 dungeon entrance and 8
    boss kills, which also reach the drop list on the website.

## [v2.116.0](https://github.com/amisia-loot/amisia/releases/tag/v2.116.0) (2026-11-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.115.1...v2.116.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): see who in the guild holds materials that bind when picked up (F-242)

    Demonic Runes, Blood of Heroes, Ogre Tannin and the other soulbound reagents cannot be bought or mailed. Each
    member with Amisia now tells the guild how many of them their characters hold, and the recipe details, the
    route's shopping list and the item tooltip show who has them. A setting under Professions turns sharing off.

- feat(professions): the levelling route shows what the products fetch at a vendor (F-243)

    Each recipe step of the route now says what its products sell for at a vendor, and the route's head adds the
    sum. Hovering a step whose materials all have a vendor price also shows the profit or loss. Intermediates such
    as bolts are used up, so they never count as sold. Auction house prices are not part of it.

- feat(professions): crafters who are away or busy are marked (F-244)

    In the recipe details, guild crafters who are online but away or busy are listed in orange with "away" after
    the others who are online, and "Ask" whispers someone who is not away first.

- feat(gear): an Undress button in the dressing room (F-245)

    The game's dressing room gets an "Undress" button above "Reset" that takes everything off the model, so single
    pieces can be looked at on their own.

## [v2.115.1](https://github.com/amisia-loot/amisia/releases/tag/v2.115.1) (2026-11-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.115.0...v2.115.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-28

    The newest save data is built in: 40 new item sources (74 changed), 39 NPC names, 11 quests seen, 8 quest
    items, 3 trainers and 19 boss kills, which also reach the drop list on the website.

## [v2.115.0](https://github.com/amisia-loot/amisia/releases/tag/v2.115.0) (2026-11-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.114.0...v2.115.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): an alert when a profession cooldown gets ready while you play (F-241)

    When a transmute, Mooncloth or another long cooldown of your characters ends while you are logged in, the chat
    says so; for the character you play there is also a banner in the middle of the screen and a sound. In combat the
    alert waits until the fight is over. The Cooldowns tab shows which cooldown is next, and a bell on each of your
    lines switches its alert (and its mention in the login line) off. Two new settings under Professions turn the
    alert and the sound off.

## [v2.114.0](https://github.com/amisia-loot/amisia/releases/tag/v2.114.0) (2026-11-28)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.113.0...v2.114.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): the search box finds bosses, dungeon quests and professions, ignores umlauts, and Enter opens the first hit (F-095)

    Typing a boss name ("vancleef") opens the dungeon at that boss, a quest title opens its path on the Dungeons page,
    and a profession name ("schmied") opens it on the Berufe page. Umlauts and case no longer matter ("ausrustung"
    finds "Ausrüstung"), items from the gear data are found by their German name even before the client knows them,
    and the planner, calls, tools and versions pages have search words of their own. Enter in the box opens the
    first hit.

- fix(professions): the route's shopping list counts the bolts you already hold (F-137)

    The levelling route turns intermediates such as Bolts of Linen Cloth into their cloth. Bolts you already had in
    your bags, bank or on a twink were ignored, so the list asked for cloth you did not need. Held intermediates are
    now used first: their cloth leaves the list and they show up as a row of their own.

## [v2.113.0](https://github.com/amisia-loot/amisia/releases/tag/v2.113.0) (2026-11-27)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.112.0...v2.113.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): new Amisia users see the guild's professions within minutes (F-240)

    Until now a new user waited up to an hour for each member's next announcement, and never saw members who play
    at other times. Now a client that heard nobody today asks the guild once shortly after logging in; everyone
    online answers within a minute, and two of them also pass on the recipes of members they heard themselves in the
    last 14 days. Those show "laut <Name>, Stand vor N Tagen" on the Berufe page until that member is online and
    sends their own. "/amisia hersteller" shows the question and the counts.

- feat(gear): templates in the gear planner fill every slot at once (F-239)

    The gear planner has a "Vorlagen" menu next to "Optionen": "Leere Plätze füllen" puts Amisia's suggestion
    into every slot without your own pick; "Plan erstellen" sets the best reachable item per slot for your level,
    level 20, 30, 40, 50 or 55, or pre-raid (level 60 without raid drops), with your sources and weapon plan;
    "Bekannte Sets" offers the pre-raid sets of the WoWSims simulation for your class; "Liste einfügen ..." takes
    a BiS list you copy from Discord, Icy Veins or Wowhead (item links, item IDs, addresses with item=12345 or item
    names) and shows a preview first. Replacing your own picks asks first; you can change any slot afterwards.

- feat(layer): layer helping and the layer bar are off by default (F-185)

    Amisia no longer answers layer requests or shows the layer bar unless you turn them on. Click "Helfen" in the
    Layer window (or turn on "Layer-Anfragen der Gilde beantworten" and "Leiste zeigen" in the settings) and it
    stays on after the next login. Asking for a layer change yourself works as before. If you changed these
    settings yourself, your choice is kept.

- feat(gear): the planner's model can wear your wishlist (F-149)

    Under the model in the gear planner, "Wunsch" joins "Ziele" and "Angelegt": each slot shows your most
    important wish for it (by priority, then the newest; the second ring and trinket too), and what you wear
    where you have no wish. A wish you already wear has a green frame, one in your bags or bank a yellow dot.
    "Wunsch" also opens the wishlist beside it, now grouped by where the wishes come from: the raid, dungeon,
    profession or zone with the most of your open wishes comes first, each with its count, so you see where a
    run pays off most; an item from several places stands under the one with the most. Wishes you already
    have are listed last under "Schon da".

- fix(bank): no more "?" twins in the guild bank log when it is read before the names are known (F-033)

    Opening the guild bank right after logging in could save money and item entries as "? deposits: 5g" next to
    the same entry with the player's name, so the log showed more entries than the game. A tab whose names are
    still missing is now read once more a moment later; only rows still without a name after that are kept as "?"
    (as the game shows "Unknown"), and they take the name when a later visit brings it. Existing "?" entries that
    have a named twin are removed once when you log in, "?" entries are no longer shared with the guild, and ones
    received from older versions are ignored.

## [v2.112.0](https://github.com/amisia-loot/amisia/releases/tag/v2.112.0) (2026-11-27)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.111.0...v2.112.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(bank): the guild bank log and the last count reach everyone in the guild (F-238)

    When an officer opens the guild bank, the log entries that were new and the material count go to every
    Amisia user of the guild; a player who logs in later fetches what is missing from one officer. The log on
    Guild bank > Log shows them like your own, with "Reported by" in each entry's tooltip and a line saying who
    shared last; Stock says who the count came from. Only officers send, checked against your own guild roster.
    Settings > Guild bank > "Share the guild bank log with the guild" (on) switches it off; "Sync now" on the
    log's sharing line asks the officers at once.

## [v2.111.0](https://github.com/amisia-loot/amisia/releases/tag/v2.111.0) (2026-11-25)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.110.0...v2.111.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(guild): a page of its own shows who runs Amisia and which version (F-237)

    Guild > Amisia versions lists you and everyone whose Amisia said hello in the last 30 days over the whole
    page: name with the online mark, version (orange when older than the newest seen), modules, game language,
    view, where and when. Click a column head to sort; the filters show who is online, the outdated versions or
    the members without Amisia, greyed as "nothing heard" until "Ask guild" had its answers ("no Amisia?" for
    online members who stayed silent). "Ask raid" and "Ask guild" moved there; the About page keeps a count and
    the link "All versions".

## [v2.110.0](https://github.com/amisia-loot/amisia/releases/tag/v2.110.0) (2026-11-25)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.109.0...v2.110.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): the run window counts loot value and reputation and learns rares (F-235)

    The run clock no longer starts when you attack a critter: it waits for the first real fight (or a real
    target in the same fight). "Gold" became "Loot": the looted gold plus what a merchant pays for the looted
    items, split in its tooltip (Settings > Run times can show the gold alone). At the level cap "Reputation"
    takes the place of the mob XP, counting the reputation of the run without quest rewards. Rare creatures you
    target, mouse over or see as a name plate in a dungeon are remembered for it, so dungeons without rare data
    get a "Rares" row too; the dungeon page lists every rare after the bosses. A run's tooltip under "Times"
    names its XP, gold, items and reputation.

- feat(ui): a window shows what is new after an update (F-236)

    After Amisia was updated, a small window "New in Amisia X.Y.Z" shows once, a few seconds after logging in,
    what the versions since your last one bring (never in combat or a boss fight: it waits). "News" on the
    About page and /amisia news show it any time; Settings > Interface "Show the news after an update" turns
    it off. A first install shows nothing.

## [v2.109.0](https://github.com/amisia-loot/amisia/releases/tag/v2.109.0) (2026-11-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.108.0...v2.109.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): every feature can be reached by clicks, commands are shortcuts (F-234)

    "Still to hand over" comes back with the link "1 to hand over" on the Awards page and its overview card. The
    guild queue window opens from the Guild tab's side bar and the minimap menu (with how many of the guild wait).
    Raiders get an overview card "My raid check" in a raid group or with a sign-up for tonight. The minimap menu
    brings back a closed dungeon bar and, while you lead or assist, has the pull and break timer; a dungeon's page
    shows "Show the bar". An item in the main window's search opens a menu: map target, add to the wishlist, link in
    chat (Shift-click still links). Wishlist rows have "Note ...", the run timer window has "Cancel the run", the
    settings have "Show a test round" (roll window) and "Forget remembered names" (soft-reserves), and Professions >
    More has a Scrolls card for every class. Chat lines now name where to click instead of a command.

- feat(raid): officer commands get click paths too (F-234)

    The roll window and the Rolls page show "Announce again" while the loot window has something to announce; the
    Rolls page has "Add a roll" while a round runs (name and number in one box). An item in the main window's search
    offers officers "Start a roll round", for any item. The Points page has the switch "Counts for points" for the
    running raid and, under Paste, "Clear alts". The Awards page has "Sync now" after its sync line. The settings have
    "Dry run" (Loot rules), "Delete the priority list" (Loot prio) and "Start the setup" (Interface), which also works
    after "Don't ask again". The commands stay.

- feat(professions): guild orders and cooldowns in the side bar and the overview (F-231)

    The page Professions lists "Orders" (with the open orders you can craft) and "Cooldowns" in its side bar
    under Camp and Merchant's Favor, and the overview has a card for each under "More". Before, both were only
    tabs inside a profession's view or a slash command.

## [v2.108.0](https://github.com/amisia-loot/amisia/releases/tag/v2.108.0) (2026-11-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.107.1...v2.108.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(settings): switches are easier to find (F-200)

    The tabs under Settings follow the main window's tabs (Gear, Dungeons & Raids, Professions, Talents, Raid,
    Guild, General last) instead of A to Z. Sections moved to the tab you look in: guild orders under Professions;
    tools, "Invites and online notices", "Layer: helping" and "Layer: display" under Guild, the guild queue and
    duels at its end; drop data and the source collector under General. The talents, planner, tools and overview
    pages got their gear button, and the talent window size has its own section "Talents". The layer, guild queue,
    roll, raid note and run timer windows got a "Settings" link (the dungeon bar: right-click its name), long
    sections start with their main switch, and a search hit for a setting reads "setting · Section".

- fix(sync): the "Sync" switch stops only the raid sync (F-025)

    "Sync raid state with other Amisia clients" off used to stop every addon message: sign-ups, the guild's
    layer change, bank pledges, raid lockouts, the raid check and the sharing of needs, loot prio, points and
    loot rules. Now it stops only what its tip names: awards, plus-ones, bench and boss kills of the current raid.
    Every other feature follows its own switch.

- fix(quests): quest switches moved by 2.107.0 come back (F-134)

    Up to 2.107.0 the first opening of the Quests page moved the quest switches (item tooltip, delete without
    asking, start window, share with the group, hide completed) into the page's own state, so the settings showed
    the defaults again. A migration moves them back to their settings once; a value already set there stays.

- fix(talents): the talent window size shows only with the Talents module (F-081)

    "Talent window size (%)" stands in the Talents module's own section "Talents" and is gone while the module is
    off, where it did nothing.

- fix(loot): quality names of the loot announcement (F-018)

    "Announce from quality" named blue items "Uncommon" in German ("Selten" is green); it now says "Rare (blue)",
    "Epic (purple)" and "Legendary (orange)", like the loot toast.
    A loot rule "Quality up to" names its limit the same way ("Rare (blue)" was "Uncommon").

- fix(softres): the English announcement tip names the soft-reserve lines (F-019)

    The tip of "Round announcement also in English" now says that the soft-reserve announcement gets its lines
    in English as well.

- fix(map): the world map pins tip names the quest steps (F-045)

    The tip of "Show places on the world map" now says that it also switches the quest step pins.

## [v2.107.1](https://github.com/amisia-loot/amisia/releases/tag/v2.107.1) (2026-11-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.107.0...v2.107.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): hide completed dungeon quests (F-134)

    The quest part of a dungeon on the Dungeons page has a check tab "Hide completed" in its header line: on, the
    completed quests leave the list (quests no longer possible stay, they are not done), and when every quest is
    done the list says "All quests completed (hidden)." The counts and the XP still go over all quests.
    `/amisia dungeon quests` follows the same switch. It is saved as the setting "Hide completed dungeon quests"
    under Quests (off by default).

- fix(quests): quest switches set before the first visit of the Quests page are kept (F-134)

    Opening the Quests page for the first time moved every key of the Quests settings except the page switch into
    the page's own state, so a switch turned off before that visit (group sharing, the quest item tooltip, hiding
    completed dungeon quests) came back on. Only the page's own keys (search, zone, filters, open entries) move now.

## [v2.107.0](https://github.com/amisia-loot/amisia/releases/tag/v2.107.0) (2026-11-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.106.1...v2.107.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): the guild's professions at a glance, recipes from a material, and a bell for a wanted recipe (F-233)

    In a guild every card under "All professions" on the Professions overview shows the guild: members with the
    profession (how many with Amisia), how many stand at the highest rank, and "Recipes in the guild: 88 of 141",
    with where it comes from (members with Amisia, more by guild note); a click there opens the profession with
    "Guild: Nobody can". The guild filter is a dropdown "All | Someone can (N) | Nobody can (N)". A switch
    "Recipes | From material" beside the search lists every recipe of every profession that needs a material
    (type its name or shift-click it in), with the profession, the amount and who of the guild can make it. On a
    recipe nobody of the guild knows, a bell remembers it privately: when a guild member with Amisia learns it, the
    chat says so once, and Favorites lists the wanted recipes under "Wanted". New settings under Professions: a
    tooltip line on materials (off) and the chat line for wanted recipes (on). `/amisia professions guild` opens
    the cards.

- feat(professions): profession cooldowns of your characters and the guild (F-232)

    A new tab "Cooldowns" after "Route" on the Professions page lists recipes with a cooldown of 20 hours or more
    (all transmutes as one line, Mooncloth): first your characters of this realm and faction with "ready" or the
    time left and the recipe that last started it, then per cooldown the guild members with Amisia, the ready ones
    first; a click on a member opens the whisper menu. Amisia reads the time left from the game at login, when the
    profession window opens and after crafting, and shares the state of your characters of this guild with the
    guild. At login one chat line names your ready cooldowns, and the tooltip of an item such as Arcanite Bar or
    Mooncloth says who in the guild is ready to make it. Three new settings under Professions (all on): the login
    line, sharing with the guild and the tooltip line. `/amisia cooldowns` opens the tab.

- feat(professions): guild orders, crafting requests to the guild (F-231)

    "Place order" beside "Ask" in a recipe's details opens a small window: count (1-20), who brings the material and
    a note; the order goes to the guild members with Amisia. A new tab "Orders" after "Crafting list" on the
    Professions page shows your orders (open, accepted by, done; "Withdraw", "Received"), the ones your characters of
    this guild can craft ("Accept", grey while the requester is offline; "Done", "Give back") and all other open ones.
    The first crafter to accept wins; the requester reads who accepted and when it is done, and the handover happens
    in the game. Crafters get one chat line per new order they can craft (at most 6 an hour), a line at login and a
    count in the minimap button's tooltip. Optionally a line "Looking for a crafter" in the guild chat for members
    without Amisia. New settings section "Guild orders" in the Guild tab; `/amisia orders` opens the tab.

## [v2.106.1](https://github.com/amisia-loot/amisia/releases/tag/v2.106.1) (2026-11-22)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.106.0...v2.106.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(professions): the way back from a guild member's recipes is easier to find (F-182)

    In a member's recipes the link back no longer hides at the right edge as "Back to members": it stands first in
    the tabs' row as "< Guild members", set apart from the tabs, with a tooltip saying where it leads.

## [v2.106.0](https://github.com/amisia-loot/amisia/releases/tag/v2.106.0) (2026-11-22)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.105.1...v2.106.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): own stat weights per spec: type them, paste them or start from the simulation's templates (F-230)

    The gear planner's "Options" menu opens the new window "Weights": per specialization any number of named sets
    of weights per point (as the item shows the stat), shared by every character of the class on the account. The
    weighting gets a fourth value "Own" that scores suggestions, targets, the gear page and "Upgrade for you" with
    the chosen set, linearly and without Amisia's upgrade model (the hit cap still counts). A set comes from typing,
    from pasting a "Name=Number" list or the weights line simulations and guides offer for copying (with a preview),
    from the WoWSims Forever simulation's weights ("<Name> (Sim)", MIT) or from Amisia's own numbers; "Copy" gives a
    line to share.

## [v2.105.1](https://github.com/amisia-loot/amisia/releases/tag/v2.105.1) (2026-11-22)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.105.0...v2.105.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): the gear scan also asks for the pieces of Forever's new Tier 0.5 sets (F-188)

    The game lists 18 new Forever sets (one per spec) but does not describe their 108 pieces yet, so the gear planner
    cannot show them. "/amisia scan gear" (and "Scan everything missing") now asks the game for these pieces as well;
    once the game reveals them, the next scan and data build bring the sets into the planner and the catalog.

- chore(release): CurseForge shows a short changelog: version, links and one line per change

    The CurseForge file page now lists only each change's summary, without the long paragraphs and the
    internal numbers; the full notes stay in CHANGELOG.md and on GitHub.

## [v2.105.0](https://github.com/amisia-loot/amisia/releases/tag/v2.105.0) (2026-11-21)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.104.1...v2.105.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(layer): layer swaps work again after game build 71037, with the game's hourly limit and no swap in combat (F-229)

    Since build 71037 every creature carries a number of its own, so Amisia now keeps the first number it reads and
    takes the helper's number at the move; three seconds into a helper's group the game's phase mark tells whether
    the helper stood on your layer (left at once, no swap used) or the game refused. Amisia counts the game's ten
    swaps an hour ("Warten 12:34"), asks nothing in combat, six seconds after it, dead or in flight, leaves the
    helper's group four seconds after the join, ends a search after eight seconds, keeps no lock on Helfen, shows
    what happened in an event field, offers a key binding, and reads and sends the other layer addon's new "r2" mark
    (its newest users' requests were dropped before).

## [v2.104.1](https://github.com/amisia-loot/amisia/releases/tag/v2.104.1) (2026-11-21)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.104.0...v2.104.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(modules): on a fresh install only the core is on; the three modules start switched off (F-228)

    Amisia: Ausrüstung, Amisia: Dungeons & Raids and Amisia: Talente carry DefaultState disabled, so a new player
    turns on what they want in the AddOn list; a module already switched on stays on.

- fix(tools): a scan done under older data says "noch einmal scannen" (F-186)

    After a new client build "Noch offen" named scans whose rows still read "Fertig: alles übernommen"; such a row
    now reads "Fertig unter älteren Daten: noch einmal scannen."

## [v2.104.0](https://github.com/amisia-loot/amisia/releases/tag/v2.104.0) (2026-11-21)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.103.1...v2.104.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add data for client build 1.60.1.71037 and the save file of 2026-11-20 (built on main after the module split)

    The client tables of the new build (exported by the PC) and the newest save data are built into every
    generated file; the automatic branch was built on the old folder layout and is not merged.

- refactor(modules): one module per tab: Gear, Dungeons & Raids, Talents; raid, professions and guild in the core (F-228)

    The AddOn list now shows Amisia and three modules for WoW Forever: "Amisia: Gear", "Amisia: Dungeons & Raids"
    and "Amisia: Talents". Each can be switched off on its own (AddOn list or Settings, Modules); Dungeons & Raids
    then still shows bosses, loot, quests and the map, only without upgrades when Gear is off. The raid tools,
    professions and the guild's layer, duels and tools are always there: "Amisia: Raid" is part of Amisia now. After
    updating by hand, delete the old folder Amisia_Raid.

## [v2.103.1](https://github.com/amisia-loot/amisia/releases/tag/v2.103.1) (2026-11-20)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.103.0...v2.103.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(gear): the Darkspear Islands quartermasters in the Barrens count as PvP vendors (F-132)

    Bryanna Embreeze and Creeg Bothunk sell for reputation with the battleground; their 81 items are marked PvP like
    the other battleground vendors (off in the planner by default).

## [v2.103.0](https://github.com/amisia-loot/amisia/releases/tag/v2.103.0) (2026-11-20)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.102.3...v2.103.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(gear): item sources from foreverchanges.pro and MetaForge where no other source knew one (F-132)

    Items that neither Amisia's own sources nor QuestieDB could place now take their source from the item pages of
    foreverchanges.pro: 229 more new Forever items have a source (935 scanned items are still without one): 81
    sold by the Theramore and Darkspear quartermasters in the Barrens, 74 dungeon and world drops, 64 quest
    rewards, 6 rare mobs and 4 boss drops. Sources Amisia already knew, sources entered by hand and QuestieDB always
    come first. MetaForge is not used: its terms do not allow scripts without permission.

- data(gear): battleground supply officers count as PvP vendors, holiday items stay out (F-132)

    The gear of the Silverwing, Arathor, Frostwolf and other supply officers needs reputation with the battleground
    and is marked PvP (off in the planner by default). The Winter Veil hats, which bosses drop only during the
    feast, are left out of the gear data.

- data(gear): item sources from QuestieDB where none of our sources knew one (F-132)

    Items that none of Amisia's own sources could place now take their sources from QuestieDB's WoW Forever data:
    boss and mob drops, chests, vendors and quest rewards. They look like every other source in the planner. The
    first build gives 465 more items a source (441 of them were "ohne bekannte Quelle" before), mostly the
    battleground supply officers' gear, quest rewards and a few dungeon boss drops; about 1160 scanned items still
    have none. Sources Amisia already knew, and sources entered by hand, always come first.

- chore(license): Amisia is GPL-3.0 (D-157)

    Amisia is now free software under the GNU General Public License, version 3. Each of the three addon folders
    carries the licence text as LICENSE, and `LICENSES/THIRD-PARTY.md` in the core names the data Amisia is built
    from: AllTheThings (MIT) and QuestieDB (GPL-3.0).

- data(data): add the save file of 2026-11-20: quest places, map points, an entrance and a quest item

    Dark Iron Legacy places, two quest points on the map, the Blackrock Depths entrance and one quest item join the
    archives and the dungeon quest, map and gear data.

- data(gear): item sources kept by hand; Obsidianschmuckstück drops from Pusillin in Dire Maul (F-132)

    Where none of Amisia's data sources knows where an item comes from, a source the user saw in game can now be
    entered by hand, always noting who saw it and when. The first one: Obsidianschmuckstück (18316) drops from
    Pusillin in Dire Maul. The gear scan (`/amisia scan gear`) now asks the game for this item; after the next data
    build it appears in the gear planner as a normal boss drop instead of "Quelle unbekannt". Sources learned from
    kills keep coming in as before.

## [v2.102.3](https://github.com/amisia-loot/amisia/releases/tag/v2.102.3) (2026-11-20)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.102.2...v2.102.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): epic world drops show in the planner's suggestions, marked and ranked lower (F-149)

    An epic item that only drops at random in the world (and perhaps sells in the auction house), such as
    "Hand von Edgar dem Seltsamen", now appears among a slot's suggestions with the tag "Weltdrop". It is ranked as if
    it were 10 percent weaker, so it stands above an item you can get on purpose only when it is clearly better; its
    gain stays the real one. Goals and the automatic target of a slot still never pick it, but you can still choose it
    by hand. The new option "Epische Weltdrops vorschlagen" (on) in the planner's "Optionen" menu and in the settings
    turns it off.

- fix(gear): the planner's item search no longer makes the game stall (F-123)

    Every key stroke read and folded the names of all ~25000 items again and asked the server for 150 more, and
    each answer started the next full search. Names are now read and folded once a session, a missing one is asked
    once (60 per search at most), the same search keeps its result, and new names refresh it once a second.
    On a German client an item the client does not hold yet is found at once by the name the scan saw
    (before, a search found only names the client happened to have in memory, e.g. "Hand von Edgar dem Seltsamen").

## [v2.102.2](https://github.com/amisia-loot/amisia/releases/tag/v2.102.2) (2026-11-20)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.102.1...v2.102.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-19: new items, item sources, observed quests and quest items

    2 items (72 changed), 82 item sources (36 changed), 24 observed quests and 13 quest items join the archives and
    the gear, dungeon quest and map data.

- fix(professions): recipes a quest teaches show that quest and its learn rank (F-051)

    Recipes that a quest teaches directly, such as Orcish War Leggings from "The Old Ways", showed "source unknown",
    a recipe item that does not exist and learn rank 1. They now name the quest under "Learned from" with its level,
    faction, quest giver and place (a click sets the waypoint), learnable from the rank the quest asks (210 for the
    leggings), and the source filter "Quest" finds them; the Camping 101 recipes list the quest of your start zones.
    Recipe items the game does not have are no longer listed as a recipe's source.

- fix(guild): the guild queue shares your own queue in combat too (F-227)

    Your battleground queue went to the guild only after a fight ended, so guild members often saw you late or not
    at all while you fought in the world. Now it goes at once in combat as well; it still waits during a boss
    fight's lockdown and never goes from inside a battleground.

- fix(professions): the recipe exchange runs in combat and catches up after an instance (F-035)

    Sharing recipes with the guild stopped in every fight, and inside a dungeon a guild member's request was lost.
    Combat no longer stops it. Inside an instance or a battleground still nothing is sent, but the announcement,
    your requests and the answers you owe wait and go out a few seconds after you are out again.

- feat(professions): a recipe search asks guild crafters with an old list for a fresh one (F-035)

    When you search on the professions page and a hit names a guild member who is online but whose shared list is
    more than three days old, Amisia asks that member for a fresh list a second after the search instead of waiting
    for the hourly exchange; the crafter box says "fragt nach neuer Liste: <name>" meanwhile. At most six requests a
    minute and one per member a minute, never in an instance, in a boss fight's lockdown or with sharing off.

## [v2.102.1](https://github.com/amisia-loot/amisia/releases/tag/v2.102.1) (2026-11-19)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.102.0...v2.102.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(scan): a paused item range above the client's own items counts as through (F-186)

    The range 300000-3111111 of 2026-11-18 stood paused at 23 % and offered "Fortsetzen" for six hours over item
    numbers the client does not have (its highest is about 290000). At the next login or /reload such a range is
    closed, and the gear row offers "Starten" for the gear list again.

## [v2.102.0](https://github.com/amisia-loot/amisia/releases/tag/v2.102.0) (2026-11-19)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.101.1...v2.102.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(guild): the guild queue shows who of the guild waits for the same battleground (F-227)

    While you queue for a battleground the window "Gilden-Warteschlange" opens: one bar per battleground with your
    own wait and the game's estimate, under it the guild members with Amisia who wait too, in their class colour, and
    when their queue pops, when they join and when they decline. Your queue goes to your own guild only, never from
    inside a battleground; switch it off under Settings, Gilde, Gilden-Warteschlange. "/amisia warteschlange" opens
    the window at any time.

## [v2.101.1](https://github.com/amisia-loot/amisia/releases/tag/v2.101.1) (2026-11-19)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.101.0...v2.101.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- chore(tools): the PC's export task runs its script from Syncthing, never from GitHub (D-154)

    The Windows task "Amisia Client-Tabellen" downloaded the newest export script from GitHub every two hours and
    ran it; anyone able to push to the repository could have run code on the PC. The N100 now puts the committed
    script into the Syncthing folder "Amisia PC-Skripte" (receive only on the PC), and the task runs it from there.

- fix(security): only drops you looted yourself reach the archive, the website and the BiS data (F-187)

    One guild member with a changed client could spread invented kills or extra items through the drop exchange,
    and they ended up for good on the public website and in the item data. The data build now takes only kills whose
    loot window you opened, with only the items that window showed. In the game Amisia still shows every drop of
    the guild.

- fix(layer): players outside the guild are helped only with "Auch Spielern außerhalb der Gilde helfen" (F-216, F-220)

    Until now a helper invited any stranger of the zone who asked through Amisia or the other layer addon, without a
    question, even with that setting off. Now strangers get help only with it on, and an invite without a question
    only with "Fremde ohne Frage einladen". Guild members are helped as before.

- fix(security): a crafted paste no longer freezes the client or fills the saved data (F-091, F-059)

    Soft-reserve lists, site blocks and pasted names are trimmed in linear time and cut per line, a pasted list
    over 64 KB is refused, every kind of list keeps to 2000 reservations, and names with control characters are
    refused. A points block's time stamp is limited to an epoch, so an endless number can no longer reach the
    saved file.

- fix(security): text from other players shows as text in the sync debug line; one call line per sender per 5 minutes (F-211)

    With "sync.debug" on, a bar in another player's message could draw a texture or a clickable link in the chat.
    A guild member sending a new call every few seconds now puts at most one line in every member's chat per
    five minutes.

- fix(site): every value of the saved ledger is escaped; "Make editor" uses the confirmed e-mail (F-058)

    Bank log, needs, material counts, the online bar and the class and priority tags escape what they show, so a
    tampered ledger cannot run script on the page. "Make editor" stored the display name ("Member" for e-mail
    accounts), which matched whoever owned that Discord name; it now stores the confirmed e-mail only.

- feat(dungeons): bosses without an encounter get their kill tick once seen dead or looted (F-226)

    Ruuzlu (Zul'Farrak) and Death Knight Darkreaver (Scholomance) have no encounter in the client, so the game
    reports their death nowhere. They now count as killed in the own run when you target or mouse over the corpse,
    or open its loot, and can be marked by hand with a right-click; they count in no "n/m".

- fix(dungeons): bosses without an encounter stand right after the game's bosses, before rares and trash (F-154)

    Ruuzlu (Zul'Farrak) and Death Knight Darkreaver (Scholomance) are listed as bosses after the game's own order,
    then the rare mobs, then loot of an NPC without a name, the trash last. The NPC scan now also asks for the
    names of those unnamed NPCs ("NPC 5650"), so the page shows their names after the next scan.

## [v2.101.0](https://github.com/amisia-loot/amisia/releases/tag/v2.101.0) (2026-11-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.100.6...v2.101.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): 699 more pieces of gear with their source, most of them loot of the level 55 to 60 dungeons (F-175)

    The gear scan of 2.100.6 found 706 of the 919 items it newly asks for. They are in the planner now with their
    boss and drop chance, for example Spellweaver's Turban from General Drakkisath in Upper Blackrock Spire. 213 items
    did not answer yet and are asked for again by the next gear scan.

- fix(scan): the list of item IDs to ask again can no longer grow until the saved file breaks (F-053)

    A scan of a range far above the game's items (for example 300000 to 3000000) kept every ID without an answer,
    hundreds of thousands of them. The list now holds at most 20000 IDs, says so once when it is full, and a longer
    saved list is cut at login. Without this the saved file could grow past what the game can load, and everything
    Amisia had saved would have been lost.

- feat(gear): a third weighting "Raid" for boss fights at level 60 (F-225)

    Besides "Speedrun" and "Hardcore" the gear weighting can be set to "Raid" (settings, or a click on "Gewichtung"
    in the gear window, which now goes round all three). At level 60 it reckons a raid boss instead of levelling and
    dungeons: the target is three levels higher, spell hit counts up to 16 % and weapon hit up to 9 % instead of 6 %,
    a damage caster's mana hardly runs short (intellect and spirit count far less, haste more) and a wand counts
    nothing. Suggestions, targets and "Upgrade für dich" follow it. Below level 60 "Raid" is "Speedrun", and healers
    keep their weights. The numbers are Classic's values, not measured in Forever yet; "Warum diese Gewichte" says so.
    A level 60 character still on "Speedrun" is offered "Raid" once a session by a quiet link in the gear window.

## [v2.100.6](https://github.com/amisia-loot/amisia/releases/tag/v2.100.6) (2026-11-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.100.5...v2.100.6) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(gear): the gear scan asks for loot the server only reveals later (F-053, F-175, F-188)

    919 items the loot data names, most of them drops of the dungeons for level 55 to 60 (Blackrock Spire, Dire
    Maul, Blackrock Depths, Stratholme, Scholomance), were never asked for and so showed "Quelle unbekannt" when
    looked up by ID. The gear scan now asks for them, also for drops of rare mobs and world drops, and "Alles
    Fehlende scannen" offers it again whenever that list changes, without waiting for a new game build. After the
    next data build the items appear in the planner with their boss.

## [v2.100.5](https://github.com/amisia-loot/amisia/releases/tag/v2.100.5) (2026-11-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.100.4...v2.100.5) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(guild): a call switched to "jetzt" no longer ends at once and loses its sign-ups (F-211)

    A call made for later and changed to "jetzt" now counts its two hours from the change, for its maker and for
    everyone who hears it. A click on [Anmelden] in the chat opens the list at that call every time, with every
    kind of call shown.

- fix(dungeons): the note keeps the keyboard, every boss of the journal knows its kills (F-212, F-146)

    Typing a dungeon note no longer loses the keyboard half a second after the first letter. Bosses whose name the
    loot data spells otherwise ("Magmatus", "Gelihast", "Ras Frostwhisper" and 13 more) now show their kill tick,
    take the right-click mark and are chosen by a click in the dungeon bar. A boss asked for leaves the run planner,
    and a search shows its hits from the top.

- fix(runs): a raid's kills end with its raid ID even when it was not read before leaving (F-166)

    The raid ID the first kill makes is taken over as soon as the game names it, and kills without a known raid ID
    end after a week, so last week's bosses no longer show as killed.

- fix(awards): a cost typed and not confirmed is saved on its own award, not on the next one clicked (F-015)

    The hall of fame now counts every player, also when an officer filtered the player list by class or role.

- fix(calendar): the sign-up window shows the role and note of the night it switched to; the page keeps its date (F-087, F-096)

    The calendar page remembers the chosen date itself, not its place in the day, so a "jetzt" call or a new date
    no longer swaps it. A long instance name no longer stops the title from following the instance.

- fix(raid): raid IDs of a kill right after a /reload reach the officers (F-099)

    A change seen before the login's report is sent with it, instead of waiting for the next boss.

- fix(routes): Escape while naming a stop ends the naming (F-167)

    Before, the field kept the stop's label and "Speichern" took it as the route's name.

- fix(professions): a profession without a route shows its recipes with their filters; rings get their colour (F-151)

    The planner's slot click opens the slot's suggestions from the wish list too, the overview card names only an
    upgrade with a real gain, and the model stops turning when the page closes mid-drag (F-149, F-039).

- fix(tools): the gear list stopped in an instance says so on its line (F-186)

- fix(selftest): the calendar write check puts the own status back after an error, waits out a fight (F-089)

    It waits up to two minutes for a fight or the calendar window to end before it puts the status back, also after
    a Lua error, and refuses a status it cannot read. The read check skips its second part when the calendar window
    opened meanwhile, and the layer check sends no /who in a fight (F-085, F-192).

- fix(layer): helped players are no longer taken out when "Helfen" turns itself off, and no "ask again" after a swap that worked (F-221)

    When the four minutes after an own swap run out and Amisia turns "Helfen" off again, guests already in the
    group stay (only a late accept of an older invite is still taken out). After a swap that worked, the window no
    longer offers "Weiter fragen" and says nobody answered. Leaving a group that did not move you now follows the
    setting "Gruppe nach dem Wechsel verlassen".

- fix(calendar): clearer answers when editing or deleting events, Discord symbols removed (F-222, F-223)

    A far month the game loads slowly now says "Gleich noch einmal" instead of "Ereignis nicht mehr im Kalender",
    and so does an event that moved on its day while the delete question was open. After an edit the game refused,
    the next try compares with what the game holds, so an undone change is saved too. Pasted bot events lose the
    3-byte symbols (⚔ ✅ ❤ ⭐) as well.

- fix(rolls): the winner of a tie-break keeps the kind of the round they tied in (F-020)

    A tie among offspec rolls followed by "Nochmal" (a plain /roll) is now awarded as OS and charged the OS cost,
    not as MS.

- fix(lineup): a swap no longer puts a guest into a group without "Gäste einladen" (F-083)

    Moving and swapping now follow the same rule.

- fix(scan): a stopped, paused or reloaded item or quest scan no longer loses ids (F-053, F-172)

    The retry list survives a stop, a pause in an instance and a /reload, and the ids still waiting go back to it.
    A quest scan resumed in a long row of quests without an answer no longer stops at once with "Der Client
    beantwortet Quest-Abfragen nicht" on every start.

- fix(gear): the derived stat weights use the planner's own source rules (F-039)

    The build that derives the weights now leaves out world drops by default and epic world drops always, as the
    planner does (D-59), so low level weights no longer rest on items the planner never suggests.

- fix(runs): the run window stays open when a kill hands the clock to another dungeon of the same map (F-180)

    In a map of several dungeons (Blackrock Spire) the new clock shows at once instead of only after the next zone
    change.

- fix(core): no Lua error after "Alle Duelle löschen" during an inspect, whispers to surnames with a dash, error page (F-106)

    Clearing the duels while a talent inspect waits no longer errors. A whisper block after "offline" now keys on
    the whole name, so "Anna Mond-Licht" and "Anna Mond-Stein" no longer block each other. A page that failed to
    build no longer reports a new error on every refresh. The raid note box in a party resets to the group note.

## [v2.100.4](https://github.com/amisia-loot/amisia/releases/tag/v2.100.4) (2026-11-18)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.100.3...v2.100.4) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(gear): druids may use polearms from level 20 and rogues one-hand axes, as Forever teaches them (F-039)

    The gear planner, the suggestions, items without a known source and the upgrade check now offer druids polearms
    from level 20 and rogues one-hand axes; two-hand axes stay off for rogues. The rule comes from the game's own
    skill tables.

- data(data): add the save file of 2026-11-17: new items, item sources, quests and quest items

    41 items (13 changed), 184 item sources (19 changed), 22 observed quests (14 changed), 9 quest items (2 changed)
    and 2 quest tags join the archives and the gear, dungeon quest and map data.

## [v2.100.3](https://github.com/amisia-loot/amisia/releases/tag/v2.100.3) (2026-11-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.100.2...v2.100.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(calendar): "Bearbeiten" and "Löschen" show for your own events on Forever (F-222)

    Forever answers an addon "no" when asked whether an event may be changed or deleted, even for the event's
    creator, while the game's own menu offers "Delete". Amisia now offers both links for your own events without
    that question (to change one also as its moderator) and lets the game decide when you save or delete; if the
    game refuses, Amisia says so, names what the game answered and points to the game calendar. Before a delete
    Amisia now opens the event in the game first, as it does before an edit.

## [v2.100.2](https://github.com/amisia-loot/amisia/releases/tag/v2.100.2) (2026-11-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.100.1...v2.100.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(calendar): say why an event has no "Bearbeiten" and "Löschen", find events by any form of id (F-222)

    On Forever the two links did not show for the player's own events although the game calendar lets delete
    them. An event is now found again in the game's day list whether the client gives its id as a number or as
    text, or by start and title. Where the links still cannot show for an own event, "Löschen" stands grey and
    its tooltip (and a click) says why: a function the game lacks, the event not found in the game's list, or
    what the game answered.

## [v2.100.1](https://github.com/amisia-loot/amisia/releases/tag/v2.100.1) (2026-11-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.100.0...v2.100.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(map): places for new Forever quests and mobs from the guild's own observations

    The map now also knows where a source stands when the open data has no place for it: for a quest the spot
    where a player took it, for a mob the spot where it was looted, both from the source collector's own
    records. 45 quests and 81 mobs and vendors get a place this way. The save file of 2026-11-17 joins the data:
    1 item, 19 item sources, 25 observed quests and 14 quest items are new.

## [v2.100.0](https://github.com/amisia-loot/amisia/releases/tag/v2.100.0) (2026-11-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.99.1...v2.100.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): the lineup planner shows which buffs the placed classes bring and which are missing (F-224)

    The planner of Raid > Aufstellung gets the link "Buffs" beside "Spieler": under the groups it shows three
    blocks, "Buffs", "Auf dem Boss" and "Nützliches", one row per buff with the spell's icon and name from the
    game and its state: white with a count, yellow "Talent" when only a talent of a placed class (with a fitting
    role) could bring it, red "fehlt"; group buffs such as totems and shouts name their groups ("Gr. 1, 3"). The
    tooltip names the classes and the placed players. The line "Es fehlt: ..." under the groups always lists what
    is missing (green "Alle Buffs da" when nothing is); with nobody placed it counts every sign-up. Forever only,
    nothing is sent or inspected. New files in the TOCs: restart the game completely once after the update.

- feat(calendar): paste an event of the Discord sign-up bot into the calendar (F-223)

    The form of "Termin anlegen ..." under Gilde > Kalender has "Aus Discord ...": paste the JSON of an event of
    the sign-up bot (its dashboard has a "JSON" button at the event), and the sheet jumps to the event's day with
    title, time, description and, when the title names one, the instance filled in. You check the form and click
    "Anlegen" as before. The same JSON pasted under "Einfügen" on the lineup page gives the bot's sign-ups with
    role, class and state. Amisia never connects to the bot and needs no key.

- feat(calendar): edit and delete events of the game calendar from Amisia (F-222)

    Under Gilde > Kalender a chosen event now has "Bearbeiten" and "Löschen" beside "Für Discord", but only when
    the game lets you change or delete that event (your own events, or what your guild rank allows). "Bearbeiten"
    opens the form of "Termin anlegen ..." with the event's type, instance, time, title and description;
    "Speichern" writes what you changed, and everyone who signed up stays signed up. "Löschen" asks first, then
    removes the event for the whole guild. Day and kind of an event cannot be changed, as in the game calendar.
    Neither works in combat or while the game's calendar window is open.

## [v2.99.1](https://github.com/amisia-loot/amisia/releases/tag/v2.99.1) (2026-11-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.99.0...v2.99.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add the save file of 2026-11-16: new items, item sources, quests, quest items, trainers and kills

    59 items (8 changed), 354 item sources (144 changed), 136 observed quests (109 changed), 69 quest items
    (5 changed), 4 quest tags, 1 entrance, 3 trainers and 26 kills join the archives and the gear, dungeon quest,
    profession and map data.

## [v2.99.0](https://github.com/amisia-loot/amisia/releases/tag/v2.99.0) (2026-11-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.98.0...v2.99.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(layer): layer swaps and helping now behave like the widely used layer addon (F-221)

    Every own ask turns "Helfen" on while it runs and for four minutes after a swap that worked; "Helfen: AN 3:41"
    shows the clock, "Helfen: PAUSIERT" says why it waits, and "off" now lasts through /reload until the next login.
    The layer stays known until you change zone (no five-minute limit), is read again from the name plates by
    itself, and a stray creature no longer flips it. "Layer wechseln" asks the whole zone by its map and one class
    per click, turns into "Suche stoppen" while it asks and "Gruppe verlassen" in the helper's group, waits up to
    two minutes for an invite, judges the swap by the creatures around you (a world restart alone is no swap) and
    leaves the group after 4 s. "Im Gildenchat fragen" writes the line the other layer addon's helpers answer, and
    Amisia answers that line too. The Layer bar now stands on its own (setting "Leiste zeigen") with the layer over
    the current state; in an instance the window says there are no layers; new commands `/amisia layer an`, `aus`
    and `status`.

## [v2.98.0](https://github.com/amisia-loot/amisia/releases/tag/v2.98.0) (2026-11-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.97.0...v2.98.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(layer): swap layers with the users of the most widely used layer addon (F-220)

    "Layer wechseln" now also asks the players of your zone the way the most widely used layer addon does, so its
    helpers hear you and invite you, and Amisia accepts only the invite of a player who answered. With "Helfen" on,
    Amisia answers and invites that addon's users within its usual limits. The layer is now told apart by the
    creature's server part, a world restart counts down in the window and the bar ("Neustart in 4:12") and pauses
    helping, and the Layer settings gain "Mit dem anderen Layer-Addon zusammenarbeiten", "Gilde zuletzt fragen",
    "Fragende in der Nähe überspringen" and the bar's one-line and darkness options. `/amisia selbsttest layer`
    shows both parts of the target's GUID and whether the requests go out.

## [v2.97.0](https://github.com/amisia-loot/amisia/releases/tag/v2.97.0) (2026-11-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.96.0...v2.97.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(calls): change your own call after sending it, calls for now on the calendar (F-219)

    Your running call under Gilde > Aufrufe has "Ändern" beside "Beenden": the form opens with its values, and
    "Speichern" sends the change to the guild as the same call, so everyone who signed up stays signed up. A call for
    "jetzt" now also stands on today's day in Gilde > Kalender, with "jetzt" instead of a time; "Zum Aufruf" on your
    own call opens its view.

## [v2.96.0](https://github.com/amisia-loot/amisia/releases/tag/v2.96.0) (2026-11-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.95.0...v2.96.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(calendar): show the guild's calls with a time on the calendar sheet (F-218)

    A call of the guild for later today or tomorrow (Gilde > Aufrufe) now stands on its day in Gilde > Kalender, in
    lilac, the dot green once you signed up. Click it to see art, creator, level and roles; "Zum Aufruf" opens the
    page Aufrufe at that call, where you sign up. Calls for "jetzt" stay off the sheet, and no call goes into the game
    calendar.

## [v2.95.0](https://github.com/amisia-loot/amisia/releases/tag/v2.95.0) (2026-11-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.94.1...v2.95.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(calendar): create guild events from Amisia's calendar, see every game calendar event, copy a date for Discord (F-217)

    Guild > Kalender has "Termin anlegen ...": pick guild event or (with the guild rank's right) guild announcement,
    the type, the raid or dungeon, time, title and description, and "Anlegen" puts it into the game calendar with that
    click, so the whole guild sees it there, with or without Amisia. The month sheet now also shows guild events after
    the next 14 days, guild announcements and your own events and invitations from the game calendar, and you can
    page forward as far as the game takes new events. "Für Discord" gives the chosen date as text with Discord
    timestamps to paste into your server.

## [v2.94.1](https://github.com/amisia-loot/amisia/releases/tag/v2.94.1) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.94.0...v2.94.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(comm): no "player not online" lines when a guild member logs off (F-216)

    When a guild member went offline while Amisia still had hidden messages for them, the chat showed the server's
    "Momentan ist kein Spieler mit dem Namen ... online." once per message. Amisia now drops the waiting messages
    to that player, sends none for two minutes (unless they come back), and keeps the server's line for its own
    messages out of the chat.

## [v2.94.0](https://github.com/amisia-loot/amisia/releases/tag/v2.94.0) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.93.0...v2.94.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(layer): swap layers with every Amisia user in the zone, helping like a layer addon (F-216)

    "Layer wechseln" now also asks the players of your zone outside the guild who use Amisia: each click looks up
    the zone (then one class per further click) and asks them quietly, without chat and without opening the Who
    window; the window counts how many were reached, heard it and stand on another layer. Helping now invites
    requests made through Amisia without a question, sets the swap group to free for all and can pause in combat;
    turning helping off removes your guests. After a swap Amisia leaves the group after 5 seconds, and at once if
    the host did not move you. The bar keeps the place name in instances and its right click lists the known
    layers; new commands: /amisia layer swap [B|neu], gilde, stopp, helfen, kick. Players of other layer addons are
    still reached only through the chat line "inv layer".

## [v2.93.0](https://github.com/amisia-loot/amisia/releases/tag/v2.93.0) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.92.0...v2.93.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(guild): a call may look for a single player; type the level and roles (F-215)

    A guild call now needs only one wanted player (for example "Hilfe" with one damage dealer); before, it needed
    two and was refused, so nobody saw it. On the Aufrufe form the level and the three role fields take a typed
    number besides the arrows. Older Amisia versions do not show a call that looks for one player.

- feat(layer): one button to swap layers, helping on and off, the zone ID (F-214)

    The Layer window has a red button "Layer wechseln": it asks the guild and, once an answer comes, asks that
    member for the invite by itself (a layer you have not seen yet first); with no answer the next click opens the
    channel line. A click on another layer under "Gesehen in dieser Zone" asks for exactly that layer. "Helfen: AN"
    turns all helping of others off until you log out, and a green line counts who asked, was invited and joined.
    Under your layer stands its zone ID; the folded bar shows the stage of a swap and opens a menu on right click.

- feat(guild): the level in a column of its own on Members, more room between the columns (F-104)

    The Members page shows each player's level in its own column "Level" (it sorts by a click on the head),
    beside the item level; the line under the name now reads class and rank. The columns stand a little
    further apart.

## [v2.92.0](https://github.com/amisia-loot/amisia/releases/tag/v2.92.0) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.91.0...v2.92.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): a group note for dungeons, like the raid note (F-213)

    In a group of five the group leader can now send a note to the group from the page Raid > "Raid and group
    note" ("Send to group"), even when the leader is not in your guild. Everyone with Amisia sees it in the
    note window, which is called "Group note" in a group and stays usable in a fight; members who join later
    or reload get it again. Under it the window shows your own note on the dungeon you are in. Entering a
    dungeon opens the window when there is a group note or your own dungeon note. Accepting group notes and
    opening on entering can be switched off in the settings.

- feat(guild): the item level is a column of its own on the Members page (F-210)

    The item level now stands in its own column "iLvl" between the level and the zone instead of small
    beside the name; a click on the head sorts the guild by it, the highest first, and a grey dash marks a
    member whose item level Amisia does not know yet. Name, zone and the profession bars are a little
    narrower for it.

## [v2.91.0](https://github.com/amisia-loot/amisia/releases/tag/v2.91.0) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.90.0...v2.91.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): your own note for each dungeon and raid (F-212)

    The detail of a dungeon or raid has a new tab "Note": write what you want to remember there (tactics,
    the way, what you still need) and a line per boss; it is saved as you type, and shift + click on an
    item puts its link in. A dungeon with a note shows a note mark in the table and the first lines in its
    tooltip. When you enter it, the chat names the note's first line with [Note], and the dungeon bar gets
    "Note": a click shows the whole note, a boss's line stands grey under it in the boss list. The note is
    yours only and never sent; the chat line can be switched off under Settings, Dungeon bar.

## [v2.90.0](https://github.com/amisia-loot/amisia/releases/tag/v2.90.0) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.89.2...v2.90.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(map): the column of light over the map pin stands on the ground better (F-206)

    The column now has the size of a thing in the world: small and thin far away, taller and wider as
    you come near, and its lowest part fades softly into the ground instead of ending in a hard edge in
    the air. The game gives the pin no height over the ground, so a new slider "Lower the column's foot
    (yd)" under Settings, Map and waypoint moves the foot down by so many yards; set it once so the ring
    lies on the ground.

- feat(guild): guild calls to find a group with sign-ups (F-211)

    The Guild tab has a new page "Calls": put up a call for a dungeon, a group quest, help or anything
    else with the roles you need, a level and a time, and every guild member with Amisia sees it on the
    page and once as a chat line with [Sign up]. Members sign up with a role in one click; as the creator
    you see the sign-ups with level, role and item level and invite them one by one or with "Invite all"
    (in sign-up order, as many as the roles need; more than five turn the group into a raid). Whoever is in
    your group counts as in, and a call with every role filled shows as full. A call ends with "End", when
    its creator logs out, or two hours after its time; it survives a /reload. Nothing is sent during a boss
    fight's chat lockdown; your action waits and goes once it is over.

- feat(guild): alts under their main with item levels on Members, and an Amisia button at the guild window (F-210)

    The Members page now lists each player's alts indented under their main, with every character's item
    level beside the name, also while they are offline. Amisia learns this from the website's alt list,
    from what each member's Amisia reports to the guild once per session (its own characters and item
    levels), from inspecting players and from guild notes such as "Twink von X". The tooltip says where it
    comes from and how old the item level is. Points, loot priority and the lineup still use only the
    website's list. The game's guild window gets a red "Amisia" button that opens the Members page.

## [v2.89.2](https://github.com/amisia-loot/amisia/releases/tag/v2.89.2) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.89.1...v2.89.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(ui): the opacity slider in the title bar is visible (F-208)

    The slider lay under the window's frame art, so only its tooltip showed; it now sits over it, with
    the minimize and close buttons.

## [v2.89.1](https://github.com/amisia-loot/amisia/releases/tag/v2.89.1) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.89.0...v2.89.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): the opacity slider also in the main window's title bar (F-208)

    A small "Opacity" slider now sits in the title bar left of the minimize button; it and the one in
    the settings show the same value.

## [v2.89.0](https://github.com/amisia-loot/amisia/releases/tag/v2.89.0) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.88.0...v2.89.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(raid): the online and offline lines follow Amisia's language (F-197)

    When Amisia's language is not the game's, "has come online" and "has gone offline" now show in
    Amisia's language, so the line and its [Invite] link speak one language.

- feat(ui): the game language of other Amisia users in the player tooltip (F-209)

    The player tooltip shows "Game language: German" (or French, Spanish ...) for players whose Amisia
    said hello in the guild or the raid. The game tells neither a player's country nor the language of
    players without Amisia. A switch under Settings > Interface turns the line off.

- fix(map): the column of light shows for a plain map pin (F-206)

    A map pin set with Ctrl + click is not followed by the game, and the game stops following a pin
    when it reaches the edge of the screen; the light needs it followed and so never showed. While the
    light is on, Amisia now follows the map pin itself; a click on the pin on the world map still stops
    following it.

- fix(gear): no blocked action when the quest start window is dragged into a fight (F-181)

    Letting go of the quest start window while a fight had begun made the game block Amisia
    ("AmisiaQuestStart:StopMovingOrSizing()"). The window cannot move in combat; a drag begun before the
    fight now ends when it is over.

- feat(ui): windows open over the main window, and an opacity slider (F-208)

    An Amisia window that opens while the main window is shown now stands in front of it instead of
    behind it, and goes back to its own layer when the main window closes. Settings > Interface has
    the new slider "Main window opacity (%)" (30 to 100) to let the game world show through.

- feat(lineup): see where a dragged name goes (F-207)

    While you drag a name in the lineup planner, a box beside the cursor shows the player and where
    the drop puts them ("Group 3", "Swap with Bob", "Bench", "Not placed"), and the place under the
    cursor gets a gold frame. Where a name cannot go, the box says so.

## [v2.88.0](https://github.com/amisia-loot/amisia/releases/tag/v2.88.0) (2026-11-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.87.0...v2.88.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(map): a column of light over the map pin (F-206)

    While you follow a map pin (Ctrl + click on the world map, or an Amisia target), a golden column of
    light with a glowing ring on the ground stands over the place, with the pin's name and the distance
    above it. It hides while the place is not on screen. Turn it off under Settings > Map and waypoint, "Column of light
    at the map pin". The new textures need one full restart of the game; /reload is not enough.

## [v2.87.0](https://github.com/amisia-loot/amisia/releases/tag/v2.87.0) (2026-11-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.86.0...v2.87.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): bosses and time give way to other dungeon addons (F-205)

    If another loaded addon already shows a dungeon's bosses and run time, the dungeon bar leaves out
    "Bosses" and "Time" and the "Run times" window no longer opens by itself. Quests and route stay, and
    your times are still measured. Turn it off under Settings > Dungeon bar > "Leave bosses and time to
    other addons".

## [v2.86.0](https://github.com/amisia-loot/amisia/releases/tag/v2.86.0) (2026-11-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.85.0...v2.86.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(invites): the name in "has come online" shows in its class colour (F-197)

    When a guild member or a friend comes online, their name in the game's line "<Name> has come online." now
    shows in their class colour. Turn it off under Settings > Raid > Group invites.

- feat(toast): the "+item" and "+gold" text is off by default (F-152)

    The short "+Name" and "+1g 2s 3c" text in the middle of the screen when you loot or turn in a quest no
    longer shows unless you switch it on: Settings, "Item display", "Show items you get". If you had switched
    it on yourself, it stays on.

- fix(map): the target window shows for the map pin and is easier to find (F-203)

    If you used Amisia before 2.85.0, a saved setting kept the target window closed for the game's own map pin
    (Ctrl + click on the world map). That setting is reset once, so the window now appears for every map pin;
    a window you switched off stays off. The minimap menu has a new entry "Target window", and /amisia target
    shows or hides it; without a target, a line tells you how to set one.

- feat(layer): the Layer window folds to a small bar (F-204)

    The new "-" next to the window's x folds the Layer window to a small bar with its symbol, your layer
    ("Layer B") and the zone under it, or how many answers wait. A click on the bar opens the window again in
    the same place, its x closes it. The bar stays through /reload and hides in instances.

- fix(raidnote): officers can write the raid note and its templates outside a raid (F-196)

    Outside a raid the raid note's field took the cursor but threw every keystroke away. Officers can now write
    the note and save templates before the raid, one per boss for example; "Send to raid" stays off until you
    are in your raid. Who may not write the note sees a grey field without a cursor and the reason above it.

## [v2.85.0](https://github.com/amisia-loot/amisia/releases/tag/v2.85.0) (2026-11-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.84.0...v2.85.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(modules): Amisia is now three addons: the core, Amisia: Raid and Amisia: Gear & Dungeons (F-202)

    The AddOn list now shows three entries instead of one: Amisia (the core: window, settings, overview, guild
    sync), Amisia: Raid (recording, awards, rolls, soft reserves, points, lineup, calendar, raid check) and, on
    WoW Forever only, Amisia: Gear & Dungeons (gear, planner, dungeons, quests, map, professions, talents), each
    with its own icon. Untick a module you do not need, or use Settings > General > Modules, which asks to
    reload; /amisia modules lists the core and the modules with version and state. Install all three folders
    together: if a module folder is missing or has another version than the core, Amisia says so once after
    login. A guild member without the raid module shows as "no raid" in the raid check and the version list
    instead of outdated. Your data and settings stay as they are. After updating, restart the game client
    completely (a /reload is not enough for the new folders and icons).

- fix(import): pasting a text without a block of the site no longer gives a Lua error on TBC and Era (F-202)

    On TBC Anniversary and Classic Era, a pasted text that held none of the site's blocks (Points page,
    "Einfügen") ran into the guild wishes, which exist on WoW Forever only. Amisia now says "No block of the
    site recognised." instead. Behind it, Amisia's parts were sorted into a core, a raid part and a gear and
    dungeons part that only call each other after checking the other is there, the first step towards switching
    them on and off one by one.

- feat(map): a target window with a compass for your target and the client's map pin (F-203)

    The small arrow to a target is now a window: a compass that turns with you and points to the target, the
    distance, the time to get there while you walk towards it, the target's coordinates and zone and your own.
    It also shows the client's own map pin (Ctrl + click on the world map). The button at its top right makes it
    compact (only compass and distance), the X clears the target or pin. Settings > Map and waypoint can limit it
    to targets the client cannot show itself, or switch it off.

- feat(settings): the tabs under Settings in A to Z order (F-200)

    The list under Settings in the side bar now goes by name: Dungeons & Raids, Gear, General, Guild,
    Professions, Raid (in German Allgemein, Ausrüstung, Berufe, Dungeons & Raids, Gilde, Raid). The tabs at the
    top of the window keep their order.

- feat(ui): choose Amisia's language, German or English; the client's language by default (F-199)

    Settings > General > Interface > "Language (Sprache)": like the client (as before), Deutsch or English, or
    /amisia language de, en or auto. Every text of Amisia follows the choice after a reload: pages, settings,
    tooltips, chat lines, numbers and dates. Names from the game (items, zones, bosses) stay in the client's
    language.

- fix(sync): no more Lua error "attempt to index local 'p'" after a long fight or dungeon (F-037, F-036)

    When a guild member's announcement had grown too old while nothing could be asked (in a fight or an instance)
    and a newer one was waiting, the next exchange of sources, drops or crafters stopped with a Lua error in
    CollectSync.lua. The old announcement is now dropped first and the newer sender is asked as intended.

- feat(raid): click a raid mark to put it into the raid note (F-198)

    Raid > Raid note has a row of the eight raid marks above the note. A click puts {skull}, {cross} ... at the
    cursor of the field you wrote in last, so you no longer have to type the codes; without the right to send the
    raid note the mark goes into your own note.

## [v2.84.0](https://github.com/amisia-loot/amisia/releases/tag/v2.84.0) (2026-11-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.83.0...v2.84.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(chat): an [Invite] link behind "has come online" (F-197)

    When a guild member or friend comes online, the chat line now ends with a blue [Invite]; a click invites them
    to your group. It is left out for yourself, for someone already in your group and while you may not invite in
    your group (only the leader, in a raid assistants too). Settings > Raid > Group invites switches it off.

- feat(raid): a raid note for cooldowns and assignments, readable in a fight (F-196)

    Raid > Raid note: officers, the raid leader and assistants from the guild write a note (who uses which cooldown,
    who goes where, who interrupts what), keep up to 30 templates (e.g. one per boss) and send it to the raid. Everyone
    with Amisia gets it in a small window that opens by itself, can be moved, sized and locked, and opens or closes in
    a fight too (/amisia note, minimap menu). {skull}, {star}, {rt1} ... become raid marks, raid members show in their
    class colour and your own lines in gold. Late joiners get the note by themselves. Below it you can keep an own
    note that is never sent. Nothing is sent in a fight; no timers or announcements.

- feat(minimap): Alt + drag places the minimap button anywhere on the screen (F-195)

    Dragging the Amisia button still moves it along the minimap's edge. Hold Alt when you start dragging and it
    follows the cursor across the whole screen and stays where you drop it, also after /reload. A plain drag puts it
    back on the edge, and so does "Reset window position" in the settings.

- feat(lineup): the planner's player list can be sorted by class (F-194)

    Raid > Lineup, planner with the player list: the new check "by class" groups the guild or raid members by
    class (classes by name, as in "All classes"), by name within a class, players without a known class last.
    Off, the list is sorted by name as before. Like "online only" it holds until the next /reload.

## [v2.83.0](https://github.com/amisia-loot/amisia/releases/tag/v2.83.0) (2026-11-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.82.0...v2.83.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(layer): changing layers also works with players outside the guild (F-191)

    The Layer window has a new link "Ask in the channel": it opens the chat channel of your zone with the usual
    request line ("inv layer"), and for one minute Amisia accepts the next invite, whoever sends it. With the new
    setting "Also help players outside the guild" (off by default) Amisia asks you whether to invite a player who
    whispers such a request or writes it into a channel; "Invite strangers without asking" does it at once for
    requests in your zone's channel. The limits are the guild's: never in instances, six invites in ten minutes.

- feat(selftest): `/amisia selftest layer` checks what the layer features need from the game (F-192)

    The report shows the zone id of every creature in sight, the layer changes of this session, what Amisia's
    invites, accepts and leaves did, and whether the game lets an addon invite, accept and leave without a key
    press. It ends with a verdict in plain words and the steps to check a real change.

- feat(quests): the quest item settings get their own section "Quest items" (F-193)

    Settings > Dungeons & Raids now has a section "Quest items" with a button that opens "Clear away quest items",
    and the switches for the quest item tooltip line, deleting without asking and the window for items that start a
    quest (they left the Quests section; what you had set stays). The window itself got a "Settings" link at the
    bottom right, and the search finds the section by "clear", "bags" or "delete" too.

## [v2.82.0](https://github.com/amisia-loot/amisia/releases/tag/v2.82.0) (2026-11-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.81.0...v2.82.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(drops): Guild > Tools shows who shares drop data and syncs on demand (F-189)

    The drop data part no longer says "last exchange none yet": it tells when your client last announced itself and
    last received kills. "Who shares (n)" lists, in place of the boss list, the guild members heard since you logged
    in, with their class colour, when they were heard, the kills they announced and how far you match ("same", "has
    more: waiting", "3 kills pulled" ...). "Sync now" (or `/amisia drops sync`) announces your data right away, at
    most once a minute, and after about a minute says how many members answered and how many new kills came. Greyed
    with the reason in instances, in combat, without a guild or with sharing off. The list stays in memory only and
    is never sent; the exchange's protocol is unchanged.

- feat(site): the website's Loot Tables get the guild's boss kills from each data build, without pasting (F-187)

    The kills the site owner's addon recorded or heard in the guild now reach the Loot Tables tab of the website
    with every data build: no more "Drops for the website", copy and paste for them. Pasting still works for other officers, and a kill
    counts once however it arrives; the Import tab says how many of a pasted text the site has already. The public
    file holds drop statistics only, no player, guild or realm names. Nothing changes in the addon.

- feat(tools): "Scan everything missing" runs the open scans one after the other and goes on by itself (F-188)

    Guild > Tools has a new top line: what is still open and the link "Scan everything missing" (or
    `/amisia scan all`). It runs the gear scan, the quest scan and the known NPCs one after the other, and the
    items without an answer at the end; a finished scan is skipped. When an instance stops a scan, it goes on by
    itself a few seconds after you leave; combat and the encounter lockdown only delay the next start. "Stop" in
    any row ends it, and it does not survive a /reload. After a new game build, expert-mode users get one chat
    line at login that there is something new to scan (Settings, Tools, "Report a new game build"). The search
    for new NPCs by number stays its own choice in the NPC row.

## [v2.81.0](https://github.com/amisia-loot/amisia/releases/tag/v2.81.0) (2026-11-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.80.0...v2.81.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(layer): the layer window is easy to find (F-185)

    The window "Layer" now has its own entry in the minimap quick menu (right-click; its tooltip names
    your layer) instead of hiding under "Dungeons & Raids" after "Map", and its own row at the end of the
    Guild tab in the Amisia window, next to its settings. "/amisia layer" still opens it too.

- feat(tools): the Tools page shows one row per scan with its state in plain words and a next step (F-186)

    Gear, quests, NPCs and the collector each get a row with their state ("Running: 10 %, about 2 h 05 min
    left", "Paused", "Done: everything taken over"), a progress bar while a run is going or paused, and only
    the actions that fit: start, resume, stop on the running row only, "Retry open ones (n)" only with open
    ones, the collector's on/off switch. Only one scan runs at a time: the other starts are greyed (the item
    scan now also waits for a running quest or NPC scan). A line "Next step" says when a scan stopped in an
    instance or how many new entries wait for a logout or /reload to be saved. No item ids and no file
    names on the page any more; a finished scan whose data the last release took over says so instead of
    "0 names saved".

## [v2.80.0](https://github.com/amisia-loot/amisia/releases/tag/v2.80.0) (2026-11-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.79.0...v2.80.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(layer): see your world layer and change it with the guild's help (F-185)

    Amisia reads the layer of the zone from the NPCs you target, mouse over or see name plates of, and
    "/amisia layer" (also in the minimap menu after "Map") shows it as "Layer A", "Layer B" ... with the
    layers seen in the zone. "Ask the guild" asks guild members with Amisia who is on another layer of the
    zone; "Ask for an invite" asks one of them to invite you, which brings you to their layer. Amisia
    accepts exactly that invite, says when the layer changed and can leave the two-player group again.
    An optional small chip shows the layer on screen. Amisia clients talk to each other with their own
    messages; Amisia also understands the short chat requests other layer addons use ("inv layer" in
    guild chat or a whisper from a guild member) and can ask the guild chat that way ("Ask in guild
    chat"). Other layer addons keep working beside it.

## [v2.79.0](https://github.com/amisia-loot/amisia/releases/tag/v2.79.0) (2026-11-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.78.0...v2.79.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(core): /amisia performance measures where Amisia spends its time (F-184)

    "/amisia leistung" (English "/amisia performance") starts a measurement, the second call stops it and
    prints a report in the chat: duration, frames, Amisia's milliseconds per second and per frame, memory,
    garbage, load time and the ten costliest places (event handlers, OnUpdate scripts, tooltips, hooks,
    timers, page refreshes). A number measures that many minutes, "login" measures the next login or
    /reload, "bericht" shows the last result again. The newest five results are saved, so they can be read
    after logging out. Nothing changes in how the addon works.

## [v2.78.0](https://github.com/amisia-loot/amisia/releases/tag/v2.78.0) (2026-11-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.77.0...v2.78.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(dungeons): the Sunken Temple is a dungeon (F-183)

    The Temple of Atal'Hakkar now has its own entry on the Dungeons page, at level ~45 after Maraudon:
    its eight bosses in the game's order with portraits, its quests with givers and places, and its
    entrance pin in the Swamp of Sorrows. Inside, the dungeon bar and the run window show its bosses and
    quests like any other dungeon. Its boss loot is not listed yet: the game's item tables do not have it.

## [v2.77.0](https://github.com/amisia-loot/amisia/releases/tag/v2.77.0) (2026-11-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.76.2...v2.77.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(guild): a click on a member's profession shows the recipes that member can craft (F-182)

    On Gilde > Mitglieder a click on a profession box opens Berufe at that profession with only the
    recipes the member shares through Amisia, headed "Schmiedekunst - Rezepte von Name" with the member's
    skill, recipe count and age. Search and filters work on top of it; the chip "Von: Name", another
    profession or "Alle Rezepte" show all recipes again, and "Zurück zu Mitglieder" leads back. Works
    for your own characters too. A profession that only the guild note names, and a right click, still
    open the whisper and invite menu.

## [v2.76.2](https://github.com/amisia-loot/amisia/releases/tag/v2.76.2) (2026-11-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.76.1...v2.76.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): the run window shows the boss portraits, coin icons and a grip to make it smaller (F-180)

    The round portraits in the window "Lauf-Zeiten" stayed black: the dark veil and the desaturation that
    marked a living boss blacked the model out. A living boss is now shown in full colour; a killed one
    is stepped back and crossed out in red, and so is a rare once you have seen it dead. "Gold" shows its
    numbers with the game's gold, silver and copper coins instead of letters. The grip in the lower right
    corner scales the window from 60 to 120 percent; the size is kept.

## [v2.76.1](https://github.com/amisia-loot/amisia/releases/tag/v2.76.1) (2026-11-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.76.0...v2.76.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(dungeons): the round boss portraits show the boss's model instead of staying black (F-154, F-180)

    In the boss lists of the pages Dungeons and Raids the round frame stayed black while the header image
    drew the same boss. The portrait gave its model frame the creature while that frame was still hidden,
    and the client drops that. The frame is now shown first, the creature is given again whenever the
    portrait comes back on screen, and the portrait camera is set again once the model has loaded. The
    window "Lauf-Zeiten" uses the same portraits.

## [v2.76.0](https://github.com/amisia-loot/amisia/releases/tag/v2.76.0) (2026-11-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.75.1...v2.76.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(quests): a small window for items that start a quest (F-181)

    When an item lands in your bags that starts a quest you neither have in the log nor completed (looted,
    traded, mailed or bought), a small window shows its name, its icon with the quest giver's "!" and "Click
    the icon to start the quest."; a click on the icon uses the item and the game's quest window opens. Several
    items queue up ("1 of 2"); closing one keeps it away for the session, accepting the quest or losing the item
    closes the window. Nothing opens or closes in combat or a boss fight: new items wait until it ends. After a
    login or /reload the items already in your bags show once (at most three). Switch it off under Settings,
    Quests, "Window for items that start a quest".

- feat(dungeons): the run window shows time, mob XP, gold, bosses and rares (F-180)

    The "Run times" window is now a compact overview: the dungeon's name as its title, three values side by
    side (the running time, the experience your kills gave in this run and the money you looted, with the
    client's coins), the best time line, the dungeon's bosses as round portraits (grey while alive, in colour
    once killed; the mouse shows the split and the difference to the best run) and, where Amisia knows them,
    the dungeon's rares, grey until you see them dead. Quest rewards, vendor sales, repairs, mail and trades
    never count; the values survive a /reload, go into the saved run at its end and start at zero with a new
    run. Many bosses wrap into rows; the result and "All times" stay at the bottom.

- feat(map): dungeon quest givers on the world map (F-179)

    Zone maps of the world map now show a small quest giver "!" with the quest log's dungeon or raid mark at
    every known giver of a dungeon or raid quest you can take now or within two levels (not yet grey for you,
    not started inside the dungeon or by an item). Its tooltip lists each quest as "[D35] <title>" in the
    quest log's colour with its dungeon; a click opens that dungeon's quests in Amisia (a raid's access part),
    shift-click sets the target. The pin sits slightly off the giver's point so another quest mark stays
    readable, nothing shows on continent maps, and the new setting "Dungeon quest givers on the map" (on)
    switches it off.

- feat(dungeons): the party's quest state of a dungeon (F-178)

    In a party (not a raid) Amisia clients tell each other which quests of a dungeon they have in the log,
    can turn in, have done or still lack, on entering the dungeon, after a change and when someone opens
    the dungeon's quests outside. The page Dungeons shows a mark per member on every quest row (grey with
    "?" for a member without Amisia: never "lacks it"), the row's tooltip lists them by state and whom you
    can share the quest with, a quiet "Teilen" shares it where the client allows, and the dungeon bar says
    "· 2 to share". Nothing is sent in combat or during a boss encounter, nothing is saved, and the new
    setting "Share my dungeon quest state with the party" (on) stops the own state going out.

- feat(dungeons): dungeon quests from the own quest scan (F-177)

    Alcaz Prison, Blackmaw Hold and the Shaper's Terrace had no quests and Krol'dok only two. The data
    build now places every scanned dungeon or raid quest that no source places into the one dungeon its
    title or objective names (by the dungeon's name or one of its bosses): 55 quests in 14 dungeons, among
    them 8 in Alcaz Prison, 8 in Blackmaw Hold, 5 on the Shaper's Terrace and 5 more in Krol'dok. Their
    quest giver and place are not known yet; the quest path says so, and the tooltip marks them as taken
    from the quest scan. The faction comes from the town the text names, else both factions see the quest.

## [v2.75.1](https://github.com/amisia-loot/amisia/releases/tag/v2.75.1) (2026-11-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.75.0...v2.75.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(scan): phase B of the NPC scan no longer prints a status line for every number (F-172)

    The status line was owed once per 2000 id numbers, and the ranges of phase B lie far apart, so
    after a jump the scan printed one line per id until it had caught up. It now counts the ids it
    has asked: one line every 2000 ids in phase B, every 250 in phase A.

- data(gear): first quest rewards and NPC names from the scans by number (F-172, F-175)

    The data now holds the German names of 2391 NPCs from the NPC scan and the rewards of the first
    1077 quests of the new quest scan: 14 pieces of gear that had no known source name a quest as
    their source and show up in the gear planner's suggestions without the switch for source-less items.

## [v2.75.0](https://github.com/amisia-loot/amisia/releases/tag/v2.75.0) (2026-11-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.74.0...v2.75.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(scan): long quest texts are no longer cut inside a letter (F-172)

  The quest scan cut a long objective text after a fixed number of bytes, which could split an umlaut
  and leave a broken character in the saved file. Texts are now cut between characters.

- feat(ui): the author's Twitch and Discord in the footer (F-176)

  Two small symbols at the right end of the main window's footer. A click shows the link in a small
  window, already marked, to copy with Ctrl+C (the game cannot open a browser).

- feat(gear): the planner can show gear without a known source (F-175)

  Amisia knows the stats of about 1,700 items from the item scan but not where they come from, among them loot
  of the new Forever dungeons such as the dagger Schattenlichtathame (item 274998); the planner only suggested
  items with a known source. Now a slot's suggestions end with a quiet line "+ N more without a known source"
  when such items pass the list's filters; a click shows them sorted in by gain, marked "Source unknown" with a
  grey "?" instead of the source symbol, and the line hides them again. The choice is remembered (also under
  Options and in the settings, off by default); the wish star works on them. Test and placeholder items are left
  out. Once a kill or a quest names an item's source, it becomes a normal suggestion.

- feat(scan): quest rewards by quest id (F-172)

  The data check (`/amisia selftest data`) now also asks every reward function of the quest log for a quest by
  its id, in both spellings, and reports every value, every line of the quest tooltip and its line data, with a
  verdict for rewards and for XP. Where rewards work, the quest scan also keeps each quest's reward and choice
  items, money and XP (a quest scan of 2.74.0 runs once more), and the next data build makes the quest the
  source of the items no quest named yet. The XP fills in quests whose XP this character has not seen.

- feat(dungeons): the Scarlet Monastery is four dungeons, one per wing (F-174)

  The Graveyard (level 30-38), the Library (33-41), the Armory (36-44) and the Cathedral (38-46) each have a card
  of their own with only their own bosses in the game's order, their loot and their quests; the Armory and the
  Cathedral show The Scarlet Key. A quest goes to the wing its data names, else to every wing whose boss it asks
  for (In the Name of the Light: Library, Armory, Cathedral), else to the Graveyard. Inside, the game does not tell
  which door you came through: the dungeon bar shows the Scarlet Monastery with the bosses of all four wings until
  the first kill, then the wing; run times count per wing, and the next wing's clock starts with its first fight.
  Times saved under the old dungeon move to the wing of their last kill. The two halves of Blackrock Spire follow
  the same rule: each counts only its own bosses (Lower ends with Overlord Wyrmthalak), and loot of the Upper
  bosses no longer shows under Lower.

- fix(scan): the NPC scan keeps titles, ranks and kinds (F-172)

  The first run of the data check in the game showed how this client writes an NPC's tooltip: a title
  without angle brackets, then the level line with the rank ("Elite", "Rare") and the kind of creature.
  The NPC scan now saves all of it, so rares can be told from the rank, and asks again what an older scan
  saved. The check itself now counts a model's display id and no longer reports a function as missing
  that exists under its other name.

## [v2.74.0](https://github.com/amisia-loot/amisia/releases/tag/v2.74.0) (2026-11-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.73.1...v2.74.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(quests): clear away quest items you no longer need: sure, likely, unclear (F-173)

  `/amisia questitems` (or "Clear away" on the Quests page, with the number of sure ones) lists the quest items in
  your bags in three groups with the reason in words: surely unneeded (the item starts a quest you completed, or
  Amisia saw it belong to a quest you completed, and no other open quest uses it), probably unneeded (the data says
  so, every linked quest is completed or not for your faction or class) and unclear. Only sure items can be deleted,
  one stack per click after a question (or without one with a setting), never in combat or with the bank, mail or a
  trade open; if the game does not let addons delete items, Amisia says so once and you drag them out yourself. A
  right click keeps an item for good, and a quest item's tooltip says which quest it belongs to and whether you still
  need it.

- feat(data): ask the game for quests and NPCs by id: a data probe, a quest scan and an NPC scan (F-172)

  `/amisia selftest data` checks what this client answers when Amisia asks for an NPC's name, a quest or a model
  by its id, and shows a report to copy with a verdict per technique. `/amisia scan quests` then asks the game
  for every quest of the client (6626: title in your language, level, type) and `/amisia scan npcs` for the
  names of the NPCs our data knows and, after a question with the expected duration, for Forever's new NPCs;
  both are throttled, can be paused and resumed, never run in combat or in instances, and end quietly when the
  client does not answer. The Tools page has buttons and progress lines for both. After the next data build the
  dungeon and quest pages show German titles, quest levels and boss names where only English ones were known.

- data(map): flight points from the game's own data, with the place in the tooltip (F-171)

  The flight points on the world map (shown with "Flight masters on the map") now come from the game's own list
  of flight points: their position, their faction and their name. New are Rog'mar in the Riverglades (Horde) and
  Summit of Eternity and Tainted Foothills on Mount Hyjal (both factions); Light's Hope Chapel moved to where the
  game puts it; the druids-only flights of Nighthaven are gone. The tooltip shows the place under the flight
  master's name ("Crossroads, The Barrens"); where no flight master is known, the place is the name.

- data(dungeons): the game's own boss order, levels and loading screens for the new Forever dungeons (F-170)

  The data is now built from the newest and most complete copy of every client table (client build 1.60.1.70888).
  The Drowned City, Krol'dok Stronghold, Alcaz Prison, Blackmaw Hold and Shaper's Terrace show their bosses in the
  game's own order with the game's encounters (the Drowned City: Captain Dreadrise before the Deathless Guardians;
  Alcaz Prison gains Overseer Wrex, Shaper's Terrace King Op, both still without a portrait), their own loading
  screen at the top of the page and the level the game tunes them to. Items and their stats are unchanged.

- feat(dungeons): a portrait for every boss, every boss in the game's order, the Drowned City (F-170)

  The overview of Dungeons and Raids now lists every boss of the game's order, also those without loot for you
  ("4 items · nothing for you" or "no known loot"), and 231 of 232 bosses have their model as a portrait instead
  of the skull: the Scarlet Monastery, both halves of Blackrock Spire (each with its own bosses only), group
  fights such as the Ring of Law or the Lost Dwarves, renamed bosses and the client's own spellings. The Drowned
  City has its instance, its six bosses with their encounters, its loot and ten quests; Krol'dok Stronghold,
  Alcaz Prison, Blackmaw Hold and Shaper's Terrace have their bosses in order (from AllTheThings until the game's
  tables have them). The dungeon bar and the run times now work in those dungeons too.

- feat(ui): gear score, item level and professions in the player tooltip (F-169)

  Hovering a player now shows "Gear score 374 · item level 33" under the game's lines: the item level is the
  average of the equipped gear (your own is the game's number), the gear score is Amisia's own sum of item level
  times the slot's weight, coloured by the gear's average quality. For other players Amisia quietly inspects the
  player under the mouse (in range, out of combat, never while the inspect window is open, at most once a second)
  and remembers the result for ten minutes. Above it, a row of profession icons for your characters and guild
  members whose professions Amisia knows. Three new switches under Settings, Interface.

- feat(dungeons): a small dungeon bar with bosses, quests, time and route (F-168)

  Inside a dungeon a small movable bar shows by itself and goes when you leave: the dungeon's name, "Bosses 2/5"
  (a click lists them with a tick on the killed ones and the next in gold; a click on one opens it on the Dungeons
  page), "Quests 3" with the ready ones counted in green (the list shows the journal's marks; a click opens the
  quest's path), "Time 12:40" while the run's clock runs (a click shows or hides the run times window) and
  "Route 3/7" while you follow a route (a right click goes to the next stop). The x hides it until the next
  dungeon, `/amisia bar` shows or hides it, and the settings "Dungeon bar" turn it or its parts off or on in raids.

- feat(map): your own routes on the world map, shared with your group (F-167)

  A small bar at the lower left of the world map turns on route mode: "Stop" sets numbered stops with a
  click, "Draw" draws lines while you hold the mouse button, with undo, clear, a name, save and load (for
  all your characters). "Follow route" makes each stop your target in turn, moving on as you arrive
  (`/amisia route next` where the game gives no position). "Share" sends the route to your party or raid:
  players with Amisia get a chat line and see it only after `/amisia route accept`. "Share point" posts
  the zone and coordinates in group chat. Two new settings under Map and waypoint.

- feat(dungeons): run times with splits, best time and history (F-166)

  A small "Run times" window opens with the first fight in a dungeon (and raid): the running time, each
  boss's split with the difference to your best run in green or red, the next boss's target, and at the end
  "New best time!" or the difference, with one chat line. Runs that are reset or left unfinished stay in the
  history but never count as a best. The Dungeons and Raids pages have a new "Times" tab with the best run,
  the best time per boss and the latest runs; `/amisia times` opens the window, `/amisia times stop` stops
  the clock.

- feat(lineup): set raid roles from name lists (F-165)

  The Lineup page has a new view, "Roles" (a link in its head row): lists of main tanks (in order, "From the planner" fills it
  with the night's tanks), assistants and master looters (the first one in the raid gets it) with the loot
  threshold. "Set roles now" promotes, marks and sets master loot for the listed raiders, as raid leader
  and out of combat; it never demotes or clears. An optional switch does the same for each player who
  joins. If the game does not let addons set a role, the chat says so once and that list is skipped.

- feat(lineup): invite the guild by rank, own whisper keywords, accept invites (F-163)

  The Lineup page's "Invite" view (officers) has a rank picker and "Invite guild": after a question with
  the number of players it invites every online guild member of that rank or higher who is not in the
  group, one every 0.5 seconds as with "Invite all", also on a night without a lineup; the list shows
  them with their status. The whisper invite takes your own keywords ("inv, invite" by default). A new
  setting for everyone, "Accept invites from guild and friends", joins a group of a guild member or
  friend without a click.

- feat(raid): pull and break timer (F-164)

  `/amisia pull [seconds]` counts down to the pull for the group with the game's own countdown (when the
  client has it) and a raid warning; `/amisia break [minutes]` announces a break with its end, one
  minute before and when it is over. As leader or assistant; alone only for you. The status line shows
  the running timer, and its menu starts or cancels both.

## [v2.73.1](https://github.com/amisia-loot/amisia/releases/tag/v2.73.1) (2026-11-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.73.0...v2.73.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(lineup): the author's character sees the officer pages without a rank (F-162)

  The pages Lineup and Raid check open for the addon author's character even without an officer rank
  or a guild. Nothing changes for anyone else, and what other players' clients accept still depends
  on the sender's guild rank.

## [v2.73.0](https://github.com/amisia-loot/amisia/releases/tag/v2.73.0) (2026-11-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.72.0...v2.73.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(lineup): build a raid lineup without a sign-up list (F-161)

  The Lineup page (officers) now works from scratch: the planner opens on an empty night and
  "Players" lists the raid or the guild with an online filter, a class filter and a search; click a
  name, then a place. "Templates" keeps a lineup under a name and loads it on another night. Under
  "More" you can take the groups of the current raid, clear the groups, or export the night as text
  that another officer pastes to get the same groups.

## [v2.72.0](https://github.com/amisia-loot/amisia/releases/tag/v2.72.0) (2026-11-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.71.0...v2.72.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): where a reagent comes from (F-160)

  Click a reagent on the Professions page (in a recipe, the crafting list or the route's shopping list)
  and a menu "Where does ... come from?" lists its vendors with place and price (nearest first), the
  recipes that make it, the zones where you gather it (herbs, ore, leather, fish), the mobs that drop
  it, quest rewards and world drops. Click a line to set the waypoint, open the zone's world map or
  open the recipe.

- feat(professions): your alts' reagents and how often you can craft (F-159)

  Reagents now show what your other characters of the same realm and faction hold: "4+6 / 10" in
  orange when it is enough with them, and their names and counts in the tooltip. A known recipe shows
  "(3)" behind its name when your bags hold enough for three, and the reagents' head says how many
  you can craft with and without the bank.

## [v2.71.0](https://github.com/amisia-loot/amisia/releases/tag/v2.71.0) (2026-11-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.70.0...v2.71.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): move and style the item display (F-158)

  The "+Item" display has its own settings section "Item display": move it with the mouse ("Move the
  display", then "Done"), choose the font, its outline and shadow, show or hide the icon, align it left,
  centered or right, set how long a line stays, whether it rises, sinks or stays still, whether new lines
  come below or above, how many show at once and how transparent it is. Your earlier settings are kept.

- fix(ui): the logo in the window's head without the black disc (F-147)

  The Amisia logo at the top left of the main window no longer sits on a black disc: only a thin gold
  ring surrounds it, with the head's background behind it.

## [v2.70.0](https://github.com/amisia-loot/amisia/releases/tag/v2.70.0) (2026-11-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.69.0...v2.70.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): the source symbol in the gear planner opens the boss or the recipe (F-157)

  A click on the dungeon or raid symbol of a suggestion opens that dungeon or raid at the boss that
  drops the item, with the item's row marked. A click on a profession symbol opens the recipe on the
  Professions page. The symbol's tooltip says where a click goes.

## [v2.69.0](https://github.com/amisia-loot/amisia/releases/tag/v2.69.0) (2026-11-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.68.0...v2.69.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): the officer view only for the guild's officers (F-156)

  Only players with an officer rank in the guild (and the author's character) get the officer view.
  Everyone else has the raider view: the switch in the menu, the setting and /amisia view officer are
  gone for them. Officers can still switch to the raider view and back.

## [v2.68.0](https://github.com/amisia-loot/amisia/releases/tag/v2.68.0) (2026-11-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.67.0...v2.68.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): bosses with portraits, their loot with icons (F-154)

  The overview of a dungeon or raid now has two columns: on the left the bosses, each with a round
  portrait of its model in a gold ring, its number, name and how many items and upgrades it drops; on
  the right the chosen boss with its loot, each item with its icon in its quality's frame, slot, gain,
  drop chance and a star for the wishlist. A click on a boss shows its loot.

- feat(ui): the main window in the game's own window frame (F-147)

  The main window has the standard frame of the game's windows again: its border, the title bar with
  "Amisia", the red close button and the game's minimize button next to it. Inside, the hub stays as
  it is: the picture head, the tabs, the side bar and the footer.

- feat(professions): camp objects and Merchant's Favor recipes in the same boxed detail as every recipe (F-151)

  The views Lager and Händlergunst now show the chosen entry like a profession's recipes: the boxes
  Details, Reagenzien with have/need from bags and bank, and the guild's crafters, with the star and
  "+ Liste". A camp object lists its places, what it replaces and its description above its recipe.
  The profession data is rebuilt from the newest AllTheThings Forever data (more vendors and prices).

- feat(professions): read profession trainers for the real learn ranks (F-155)

  When you talk to a profession trainer (or a rogue trainer for poisons), Amisia quietly reads what it
  teaches: the skill each recipe needs, its price and the trainer. The recipe's Details then show the
  real learn rank "(vom Lehrer)" and the trainer with a waypoint; estimated learn ranks carry a "?"
  and the head counts them. `/amisia lehrer` tells how many trainers were read. Nothing is learned,
  bought or sent; the readings go into the profession data with the next data build.

## [v2.67.0](https://github.com/amisia-loot/amisia/releases/tag/v2.67.0) (2026-11-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.66.0...v2.67.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(map): flight masters, zeppelins and ships are off on the world map by default (F-105)

  Amisia no longer puts flight master, zeppelin and ship icons on the world map; the dungeon and raid
  entrances stay. Switch them on again under Settings, Map and waypoint.

- fix(ui): the "+Item" display shows only loot and quest rewards (F-152)

  Items and money now show only when you loot them from mobs or chests or get them for a quest.
  Purchases, sales, the mail and trades no longer show.

## [v2.66.0](https://github.com/amisia-loot/amisia/releases/tag/v2.66.0) (2026-11-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.65.0...v2.66.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(prof): recipe view with WoW icons, favorites and a crafting list (F-151, F-153)

  A profession's recipes now look like the game's: tabs All recipes, Favorites, Merchant's Favor, Crafting
  list and Route; a head with the profession's icon, your skill and how many recipes you know; each recipe
  with the crafted item's icon, a bar in its difficulty colour and dots for "I know it" and "the guild knows
  it". The detail shows the colour steps, where to learn it, the reagents with what you have, and the guild
  members who can craft it. Star a recipe to keep it under Favorites, or add a count to the crafting list,
  which sums up all reagents and where to buy them. The filters moved into the funnel next to the search.

- feat(ui): Amisia's own gold icons for the tabs and the side bar (F-147)

  The tabs and the pages in the side bar now carry gold line icons drawn for Amisia (a shield for
  Gear, swords for Dungeons & Raids, a hammer for Professions, dice for Raid and so on) instead of the
  game's grey marks. The item slots of the gear planner have a thin rounded frame in the item's
  quality colour instead of the thick square one, and their icons rounded corners.

## [v2.65.0](https://github.com/amisia-loot/amisia/releases/tag/v2.65.0) (2026-11-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.64.0...v2.65.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): no extra gear window: the gear goals live in the gear planner (F-149)

  The Gear Goals window is gone; everything it had is on the Gear Planner page. The new Goals tab
  shows "N/17 goals" with its bar, the filters and your slots by section; a click shows that slot's
  suggestions, which now start with "Your pick" (remove it, or take over a better item). Under the
  model switch between targets and worn gear and see your score; its tooltip shows the best at your
  level and the biggest stat changes. "Options" holds the weapon plan, sources and play style, and the
  search box also takes an item link or ID. The Gear tab's side bar lists no windows any more; the
  gear table still opens from the Gear page. The goals window's size setting is gone.

- feat(ui): the "+Item" display shows money too, in the items' quality colours, with its own font size (F-152)

  Item names now always take their quality colour (in 2.64.0 they stayed white on Forever). Money you
  get shows as "+1g 2s 3c" with the coins in gold, silver and copper. Settings, Interface: "Show money
  you get" and "Display font size" (10 to 32).

- feat(gear): the gear planner closer to its model: wider panel, richer rows, source menu (F-149)

  The planner's left panel takes about 42 % of the page and grows with the window, the model with it;
  slots are bigger and the weapons' enchant squares sit above them. Rows are taller and read like
  "Level 25 · Razorfen Kraul - Roogug", "Level 32 · Tailoring 150" or "Quest: Free at Last" (with a
  yellow "!" after the name); crafted items show their profession's icon and an empty slot shows
  "new" instead of a percentage. "Sources" next to the search turns the gear page's source switches
  on and off, and "Level" stands before the level boxes again.

- feat(prof): professions overview first, four cards a row and the nearest trainers (F-151)

  The Professions tab now opens on the overview the first time in a session, even when a profession
  was open before. Its cards are narrower, four to a row. At the bottom, "Nearest trainers" lists for
  each profession the closest trainer of your faction with the zone and a map button that sets the
  waypoint.

## [v2.64.0](https://github.com/amisia-loot/amisia/releases/tag/v2.64.0) (2026-11-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.63.0...v2.64.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): show the items you get as "+Item" near the middle of the screen (F-152)

  When you loot something or get an item as a quest reward, Amisia briefly shows "+Name" with the
  item's icon in its quality colour; it rises and fades out. Switch it under Settings, Interface
  ("Show items you get"), choose the lowest quality shown, and try it with "Try the display".

- feat(prof): professions overview with cards, professions in the side bar (F-151)

  The Professions page opens on an overview: your professions with rank and known recipes, every
  profession with its recipe count, and cards for the camp objects and the Merchant's Favor. Click a
  card to open that profession's recipes. The side bar lists Overview, each profession with its icon,
  Camp and Merchant's Favor (with your favor) to switch between them.

- feat(gear): talents with classes, plans and actions in the side bar (F-150)

  The Talents tab lists the nine classes with their crests in the side bar, then the two plans
  (Plan 1: Primary, Plan 2: Secondary) and the actions Load own, Clear plan, Import build and Export
  build. The page shows "Level · Available · Spent · Remaining" across the top and the three trees,
  each in a thin gold-brown frame on its part of the class's own art; the trees grow with the window.
  Export marks the code for Ctrl+C, import empties the code box for a pasted code or build link.

- feat(gear): gear planner with your model, suggestions per slot and sets in the side bar (F-149)

  The Gear tab opens with the new Gear Planner. On the left your character stands on a dark panel
  between eight slots on each side and the weapons below, with your name, level and spec picker on
  top; each slot shows its target in its quality's frame (green once worn) and a small square with
  the enchantment of your worn item, or a "+" that lists the enchantments that fit. On the right pick
  Suggested or Wishlist, search all items, and set the level range; each row shows the item, its
  level and source, the gain, the source's symbol and a star for the wish list. Click a row to make
  it your pick for the slot (click again to lift it); Reset removes all your picks after asking. The
  side bar lists raid, dungeon, PvP, crafted and world sets and reputation; a click shows them.

## [v2.63.0](https://github.com/amisia-loot/amisia/releases/tag/v2.63.0) (2026-11-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.62.1...v2.63.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(world): dungeons and raids as a table grouped by level range (F-148)

  The start of the Dungeons and Raids pages is now a table instead of tiles: each instance with its
  picture, name, level in the quest log's colours, the territory's crest, zone, keys, open quests and
  a map button for the waypoint to the entrance. Click a column head to sort, a level range to fold
  it. The side bar lists the level ranges (raids: their sizes) with their counts; a click jumps there.

- feat(ui): the main window is a hub with tabs along the top (F-147)

  The window has a new dark frame with a thin gold edge. Its head shows the Amisia logo and name over a
  strip of the game's loading screen, with the search box and buttons for feedback, minimize and close.
  Under it sit the tabs Gear, Dungeons & Raids, Professions, Talents, Raid, Guild and the gear for the
  settings; the side bar shows only the open tab's pages, each with its symbol. Quests and the map moved
  to Dungeons & Raids, the mage scrolls to Professions. The footer shows the recording state (click it
  for the menu), your view and the version.

- feat(world): dungeon and raid journal with search, your run, instance maps, wishes and keys (F-146)

  The Dungeons and Raids pages get a search box, the choices All / Fitting / Quests and "Where am I".
  Cards show the bosses you killed in your current run, your open quests and the keys you have or
  lack, and the instance you stand in is marked. Inside an instance the page opens it directly. The
  detail has tabs: overview with your run (right-click a boss to mark it), the game's map of the
  instance with its floors, quests, your wish list for this instance, and the keys with the quests
  that lead to them.

- feat(ui): the main window can be dragged wider and minimized to a small bar (F-145)

  The grip at the bottom right corner now changes the width as well as the height, up to 1440 pixels.
  Lists and rows use the extra room, and the dungeon and raid cards show up to six per row. A new red
  button next to the close button folds the window into a small bar; a click on the bar brings the
  window back at the same place.

- feat(ui): the side bar gets a head with the logo, headings and a symbol on every row (F-145)

  The main window's side bar now starts with the Amisia logo, the version and the current view.
  Each group is a gold heading with all its pages listed under it, so nothing needs to be unfolded
  any more. Every page and side window has a small game symbol in front of its name.

## [v2.62.1](https://github.com/amisia-loot/amisia/releases/tag/v2.62.1) (2026-11-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.62.0...v2.62.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(raid): loot rules and other loot addons' roll lines read item links with the named colour form (F-074, F-092)

  Item links that carry their quality as a named colour (such as "|cnIQ4:") are now read correctly: a loot
  rule no longer picks up the colour's number as a second item, and roll rounds started by another loot
  addon are recognised again.

- fix(raid): raid sync, loot rules, lineup and soft-reserve fixes from a code audit (F-025, F-019, F-074, F-078, F-083, F-084, F-098, F-015, F-030)

  An officer whose view was set to raider no longer loses award notes, first winners and "by hand" marks:
  they are kept, the officer part is asked for again on switching back, and a new keeper gathers them
  before sending, so they are no longer wiped for the whole raid. A late officer part of an older state no
  longer blocks a newer one. Soft-reserve marks now also show in the loot window of Classic Era and TBC
  Anniversary. Two sign-ups of the same character make one lineup row, a night older than the eight kept
  ones is refused with a message instead of vanishing, and a failed invite no longer uses up a try. A loot
  rule that would make the set too big to send to the officers is refused when it is added. Raid-Check and
  the award dialog no longer compare hidden boss-fight values, and the statistics no longer break on a raid
  saved without a start time.

- fix(gear): gear, quest and journal fixes from a code audit (F-039, F-038, F-048, F-049, F-047, F-122, F-003, F-045)

  A set in the gear goals counts its bonus once instead of twice. A repeatable quest turned in early stays
  open, the talent planner's class list sorts reliably, and an item the server answers too slowly is asked
  again a minute later instead of having no stats all session. The enchant line also matches on clients
  whose template has brackets or hyphens, and the level table opens even with an odd saved column. A quest
  reward that is no upgrade no longer says the slot is empty, the Raids page redraws after a spec change
  and when item data arrives, the overview cards show short dates, the map's "no place" view names the
  guild's crafters again after combat, and two-click moves in the lineup act on the chosen player.

- fix(guild): exchange, trust, chat and calendar fixes from a code audit (F-036, F-037, F-025, F-019, F-087, F-088)

  A drop or source pull cut off by combat and restarted within a minute is still pulled, and the first data
  sent after a /reload is no longer dropped as a repeat. A "!" command from a guildmate with your first
  name is no longer taken for your own line, and former guildmates are no longer trusted after you leave the
  guild. Gear without stats (shirts, tabards) is no longer stored again on every bag update. A busy game
  calendar no longer makes the raid calendar read it more and more often, and the sign-up window keeps the
  date it was opened at.

## [v2.62.0](https://github.com/amisia-loot/amisia/releases/tag/v2.62.0) (2026-11-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.61.0...v2.62.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): boss rows fold into one line with their loot icons (F-144)

  On the detail pages of dungeons (part Bosses) and raids every boss is a row with the quest log's plus or
  minus. A click folds or unfolds it: folded, its item rows are hidden and up to six small item icons in
  their quality's colour stand at the row's right end, with "+N" for the rest; hovering an icon shows the
  item's tooltip and clicking it works like clicking its row. Bosses with an upgrade for you start unfolded,
  the others folded, and an "Expand all"/"Collapse all" link sits in the bosses' header line. The fold is
  kept per dungeon until the next /reload.

- feat(ui): start pages with cards and a detail page for dungeons and raids (F-143)

  The pages Dungeons and Raids now open on a start page with every dungeon or raid as a card, three side by
  side: its image with the name in gold, the level and how well it fits you, and the upgrades, the gain per
  run and the value; the recommended one carries a green "Recommended" tag, ones out of reach are greyed.
  A click on a card opens its detail page with a "< All dungeons" link back, the image right under the head
  row and the boss or quest list reaching down to the bottom. The search, the map's entrances and the
  quest pins open the detail page directly; raid cards also show the size and your raid ID.

- feat(ui): a page head with the page's name, one line and a gold rule (F-142)

  Every page now starts with its name in large gold letters, one grey line on what the page is for, and a
  thin gold line that fades out to both sides. The page's help "i" and its settings gear moved from the
  window's head into this page head. The window is 38 pixels taller for it, so no page lost any room.

- feat(ui): one side bar with groups instead of tabs under and beside the window (F-141)

  The main window has one way to its pages: the side bar on the left, laid out like the auction house's
  category list. The groups Raid, Character, World, Guild and Amisia are bars with a plus or minus, and one
  is unfolded at a time with its pages under it; Calendar and Duels moved into Guild. The side windows (gear
  table, gear goals, talent calculator, and for officers the roll window and the soft-reserve import) are
  rows right under their page, and a click opens or closes them. The tabs under the window and the tabs on
  its right edge are gone. The window's height can be dragged at the grip in the bottom right corner (598
  to 898), long lists grow with it, and the height is kept.

## [v2.61.0](https://github.com/amisia-loot/amisia/releases/tag/v2.61.0) (2026-11-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.60.0...v2.61.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): a tidier interface with one red button per view (F-140)

  The window head has no red buttons any more: the raid status sits in the middle with a small arrow that
  opens a menu to pause or resume the recording and to switch the view, and the right end holds a gear for
  the page's settings and the game's "i" for the page's help. The grey explanations at the bottom of many
  pages moved into that "i", and their lists now reach the bottom. Views and choices are quiet gold words
  (the chosen one white and underlined), on/off filters have a small check box, values to pick in the
  settings are dropdowns, and every action but a view's main one is a quiet link. Overview cards open with a
  click anywhere on them. Row buttons such as "Map", "Waypoint", "Wish" and "Invite" show only while the
  mouse is on their row. The side windows follow the same line: the gear table, the goals window, sign-up,
  raid calendar, soft-reserve import, setup, the officers' roll window ("Award" always shows on the winner)
  and the award dialog.

## [v2.60.0](https://github.com/amisia-loot/amisia/releases/tag/v2.60.0) (2026-11-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.59.0...v2.60.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): a run planner in the dungeon journal (F-139)

  The journal now answers the questions before a run. The dungeon's image shows what the run brings: the
  open quests' XP on your XP bar (the tooltip names your level after the run) and the upgrades. "Your run",
  the first card of the list (or "Plan the run" in the planner), lists the stops before the run by zone with
  a route button that walks them, the bosses in the game's order with the quests whose objective or start
  item hangs on them, and where to hand in afterwards. Every quest gets a worth ("Must", "Worth it",
  "Skip", "Later") with a bar, the quest view shows a level window up to the level the quest turns grey,
  reward tiles name the item they replace and the best choice, and the done steps at the start of a quest
  path fold to one line.

## [v2.59.0](https://github.com/amisia-loot/amisia/releases/tag/v2.59.0) (2026-11-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.58.0...v2.59.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): a quest journal for each dungeon (F-138)

  A click on a dungeon quest now opens the dungeon's quest journal: all its quests on the left as cards
  with the game's quest mark, level, path progress and the upgrade gain, the chosen quest on the right
  with its next step, the rewards as tiles with icon and gain, the XP and the quest path. Click another
  quest on the left to switch without going back; done steps of the path fold to one line.

## [v2.58.0](https://github.com/amisia-loot/amisia/releases/tag/v2.58.0) (2026-11-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.57.0...v2.58.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): a route to the top rank with a shopping list (F-137)

  The professions page has a switch "Rezepte | Route". The route shows the cheapest way from your rank to
  the top of a crafting profession, cooking, first aid or poisons: which recipe to craft how often, when to
  visit the trainer, what it costs at vendor prices and, with "auch Händler", which recipes to buy. Materials
  no vendor sells are weighed by an estimate from their sell price, so the route prefers orange and yellow
  recipes and never asks for hundreds of crafts that hardly give a point; recipes with a cooldown, of a
  specialisation or from a quest stay out, and a recipe is never planned before you can learn it. The
  shopping list counts what you have in bags and bank and what your alts on the same realm and faction
  hold, and sets the waypoint to a vendor. The current step moves on as you skill up; nothing is sent.
- fix(map): no more "blocked action" errors after Amisia opened a game window (F-045, F-106, F-090)

  The "Karte" buttons now let the game open the world map itself, on the right zone. Amisia no longer
  closes the who list after "Klassen suchen" and no longer opens the game calendar from the sign-up window
  ("Warum?" names the reason and the calendar button at the minimap). Each of these could leave the game's
  window manager tainted until /reload, and opening or closing windows later, even in combat, raised
  "blocked action" errors (SetPassThroughButtons, SetPropagateMouseClicks).

## [v2.57.0](https://github.com/amisia-loot/amisia/releases/tag/v2.57.0) (2026-11-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.56.0...v2.57.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(professions): clearer recipe filters that explain an empty list (F-051, F-035)

  "Bekannt" and "Quelle" are real dropdowns now ("Bekannt: Alle", "Quelle: Händlergunst"), "Gilde (N)"
  shows how many recipes the guild shares and is greyed while nobody does, and the count reads "N von M
  Rezepten". An empty list says which filter would bring recipes back and offers "Filter zurücksetzen".
- feat(map): all zones, dungeon quest steps and items without a place on the map page (F-045, F-135)

  The page opens on "Alle Zonen", grouped by zone, nearest first. The new chip "Quests" lists the next
  step of each dungeon quest path, also as a "!" on the world map. "Items ohne Ort" opens a list with the
  reason and who can craft them; the target is a card with distance, direction and a turning arrow; rows
  have a "Karte" button; names Amisia saw in the game are shown in German.
- fix(chat): chat commands and guild names with the realm ending (F-019, F-023, F-032)

  Chat commands like !sr, !bench, !dkp, !bid, !need, !greed and !pass now find the player when the client
  writes the sender as "Name-Realm": the own realm's ending is dropped, the answer still goes to the sender.
  Your own echoed line is no longer taken for a command, and the classic guild roster stores names without
  the own realm, so those members are recognised in the group.
- fix(chat): announcements and whispers on TBC Anniversary and Classic Era (F-126)

  Where only the old chat function exists, Amisia now sends its raid announcements, roll countdowns and
  whispers instead of dropping them silently.
- fix(rolls): roll window for rounds of other loot addons in a five-man group (F-092)

  In a five-man group the group leader is now recognised as the loot lead, so roll rounds announced in
  party chat open the roll window again.
- fix(settings): raiders reach "Wer braucht das?" and "Loot-Prio" (F-103)

  The head button "Einstellungen" now offers both sections on the Vergaben page, and "Loot-Prio" on the gear
  page, so raiders, who don't see the officers' Rolls page, can reach them.
- fix(gear): item tooltips no longer replaced while the item is still loading (F-039)

  An item the client knows but had not loaded yet showed Amisia's scan tooltip ("der Server beschreibt
  dieses Item nicht") and lost Amisia's own lines. Now only items missing from the client's item table get
  the scan tooltip; a loading item keeps the normal tooltip and is shown again once its data arrives.
- fix(duels): "Klassen suchen" no longer closes a who list the player opened (F-106)

  If the player opened the who list or sent an own /who while Amisia's question waited for its answer,
  Amisia closed the list when the answer came. Now it only closes the list its own answer opened.
- perf: smoother gear swaps, members page and duels

  Swapping a gear set refreshes the gear page, the Gear Goals window and the slot card once instead of once
  per slot (about 15 ms instead of 170 ms in the test client). A new character's first login no longer
  builds the stat weights (about 1 MB). World map pins wait two seconds after a bag change before redrawing.
  The members page reuses its rows for search, filters and sorting (about 2 ms instead of 26 ms with 800
  members), and learning a duellist's class or tree no longer re-reads every duel (0.4 ms instead of 26 ms).
- feat(ui): Raid tab in the order of a raid night, "Raids" becomes "Raid-Archiv" (F-094, F-013, F-017)

  The Raid tab lists its pages as a raid night runs: Übersicht, Aufstellung, Soft-Reserves and Raid-Check
  before, Rolls, Vergaben and Raid-Log during, Punkte, Statistik, Raid-Archiv and Export after. The officers'
  page of recorded raids is now called "Raid-Archiv", so "Raids" is only the raid journal in Ausrüstung, and
  Export moved next to it. "Löschen (n)" and "Angekreuzte (n)" show how many raids are ticked and are grey
  without any, "Alle wählen" turns into "Keine wählen", a footer explains the grey date and the orange +N,
  and an empty export box says what each button fills in.
- feat(ui): search finds pages by keywords and lists commands (F-095)

  Pages and settings sections are found by German and English keywords ("dkp" finds Punkte, "wegpunkt"
  the map, "bis" the gear page). A new group "Befehle" lists the /amisia commands from three characters; a
  click writes the command into the chat line. The search box's tooltip says what it finds from how many
  characters, one typed character shows "Noch 1 Zeichen", and results keep their scroll place while data
  changes during a raid.
- feat(ui): quick menu follows the tabs, portrait opens the overview (F-004, F-003)

  The minimap's right-click menu lists the window's tabs; a click shows that tab's pages (Kalender,
  Aufstellung, Berufe, Quests, Talente, Dungeons and the rest) in the same menu, with "Zurück". A click on
  the Amisia portrait opens Übersicht from any tab, and overview cards all say "Öffnen"; the raiders' last
  raid card opens the Raid-Log.
- feat(ui): clearer buttons and tooltips across the pages (F-022, F-015, F-048, F-039, F-049)

  Every set-a-waypoint button says "Wegpunkt", the guild bank's remove button "Entfernen", and buttons that
  open a window carry its name ("Ausrüstungsziele", "Talentrechner", "Raid-Kalender", "Aus Kalender"). The
  Raid-Log drops its duplicate "Discord-Text" button and explains its views; Vergaben explains MS, OS, SR and
  "ohne" (was "-"); the gear page's view chips, "Pausieren" and the side tabs have tooltips; an empty quest
  list no longer mentions checkboxes and offers "Filter zurücksetzen".

## [v2.56.0](https://github.com/amisia-loot/amisia/releases/tag/v2.56.0) (2026-11-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.55.0...v2.56.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): show where a quest's start item lies inside the dungeon (F-136, D-65)

  Steps that start with an item lying somewhere in a dungeon now list the spots where it can be found,
  what it looks like and a map button to the dungeon's entrance. The first is Crest of Lordaeron in Ruins
  of Lordaeron, which now also names who takes it back (Oran Snakewrithe in Undercity for the Horde, Lady Dena
  Kennedy for the Alliance).

## [v2.55.0](https://github.com/amisia-loot/amisia/releases/tag/v2.55.0) (2026-11-06)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.54.2...v2.55.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): draw Amisia's world map pins on its own layer (D-64)

  The pins no longer hook into the world map's own pin system, which let Amisia taint the map's and the
  objective tracker's updates ("tainted by 'Amisia'", a blocked SetPropagateMouseClicks in combat).
  Pins, tooltips, clicks and menus work as before. The TOC changed: restart WoW once.

- feat(dungeons): show the whole quest path of a dungeon quest (F-135, D-63)

  A click on a dungeon quest opens its path: every pre-quest numbered in order, where and how to get it
  (quest giver with map button, an item and where it drops, an object, or inside the dungeon), where to
  hand it in once known, requirements and the objective once you have seen it, and the next step with
  "Nächsten Schritt auf der Karte". Quests that start inside a dungeon show the dungeon mark.

- data(quests): rebuild all data from the current AllTheThings Forever data (F-135)

  Dungeon quests grow from 122 in 12 dungeons to 411 in 24, among them Blackrock Depths and Spire,
  Uldaman, Dire Maul, Scholomance, Stratholme and Zul'Farrak, with longer pre-quest chains, start items
  and where they drop, and turn-in places you saw yourself. The gear data gains about 260 items and 140
  sources, the world map about 140 places (more quest givers and rare mobs).

## [v2.54.2](https://github.com/amisia-loot/amisia/releases/tag/v2.54.2) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.54.1...v2.54.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): keep the game's waypoint and world map alone inside instances and in combat (D-62)

  Setting or clearing the game's waypoint or opening the world map from Amisia in a dungeon made the
  objective tracker fail with "tainted by 'Amisia'". Inside instances, in combat and during boss fights
  Amisia now only changes its own target and clears the game's waypoint once you are out.

## [v2.54.1](https://github.com/amisia-loot/amisia/releases/tag/v2.54.1) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.54.0...v2.54.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): show quest givers as a plain yellow "!" (F-134)

  Quest giver pins and a quest target on the world map are now just the yellow "!" without the diamond,
  the green frame and the ring; a dungeon entrance target shows the dungeon mark without a frame.

## [v2.54.0](https://github.com/amisia-loot/amisia/releases/tag/v2.54.0) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.53.0...v2.54.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(dungeons): mark dungeon quests like the game and open the map where you need to go (F-134)

  The quests of a dungeon show the game's quest marks: a yellow "!" to take, a grey one for later, a
  "?" while in your log (yellow once complete), a tick when done. A click opens the world map with the
  waypoint: at the quest giver, or at the dungeon entrance once the quest is in your log.

## [v2.53.0](https://github.com/amisia-loot/amisia/releases/tag/v2.53.0) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.52.0...v2.53.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(members): read professions from guild notes (F-133)

  The members page shows the professions a public or officer note names, such as "Alchi 300 / Kräuter",
  for guild members without Amisia, and adds those the recipe exchange does not know; the tooltip says
  they come from the note, and the profession filter finds them.

## [v2.52.0](https://github.com/amisia-loot/amisia/releases/tag/v2.52.0) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.51.0...v2.52.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(feedback): send bug reports and wishes to the author in game (F-130)

  The new page "Feedback" in the tab Amisia sends a bug or a wish of up to 500 characters to the author,
  with version, game, class and level; it waits while he is offline and shows "arrived" once he has it.

## [v2.51.0](https://github.com/amisia-loot/amisia/releases/tag/v2.51.0) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.50.1...v2.51.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): plan only with sources you can really get (F-132, D-59)

  Targets, the gear table and the level sets count quests, dungeon and raid bosses, crafting, vendors,
  PvP ranks and named rare mobs. Random world drops need the "World drops" switch (now off) and never
  bring epics; the auction house only counts for items that also have a fixed source.
- feat(gear): show name, icon and tooltip for items only the server describes (F-132)

  Items missing from the client's item table get the name and icon Amisia's scan saw and an own tooltip
  with slot, item level, stats and sources.

## [v2.50.1](https://github.com/amisia-loot/amisia/releases/tag/v2.50.1) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.50.0...v2.50.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(duels): delete all recorded duels (F-131)

  `/amisia duelle leeren` or the button in the duel settings asks first, then history, leaderboard and
  tournaments start over. Known classes and specs stay.
- data(scan): add 53 newly scanned items to the archive and the gear data

## [v2.50.0](https://github.com/amisia-loot/amisia/releases/tag/v2.50.0) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.49.2...v2.50.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(goals): add level sets to the catalog (F-129)

  The gear goals window's catalog lists six sets, levels 1-19 up to 60, each with the best item per slot
  for your spec at the top of the range. Try a whole set on the model or pick single pieces.

## [v2.49.2](https://github.com/amisia-loot/amisia/releases/tag/v2.49.2) (2026-11-05)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.49.1...v2.49.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(goals): stop the character model flickering (F-110)

  Every item answer from the server dressed the model anew; now it only redresses when an item on the
  doll changes. Gains over 999 % show as ">999 %" instead of a cut-off number.
- fix(release): never print the CurseForge token in an error (D-58)

## [v2.49.1](https://github.com/amisia-loot/amisia/releases/tag/v2.49.1) (2026-11-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.49.0...v2.49.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(talents): update talents, professions and enchants for client build 1.60.1.70790

  Rogue, warrior and shaman trees changed the most, e.g. Improved Tactical Mastery now has 3 ranks.

## [v2.49.0](https://github.com/amisia-loot/amisia/releases/tag/v2.49.0) (2026-11-04)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.48.2...v2.49.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(release): upload the zip to CurseForge too, token only on the N100 (D-58)
- chore(release): add CurseForge project ID 1783476 to the TOC (D-58)
- refactor(data): drop third-party data: profession ranks from client tables, docks and flight masters by hand, own map pins (D-04)

## [v2.48.2](https://github.com/amisia-loot/amisia/releases/tag/v2.48.2) (2026-11-03)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.48.1...v2.48.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add data for client build 1.60.1.70755 (built automatically, check green)

## [v2.48.1](https://github.com/amisia-loot/amisia/releases/tag/v2.48.1) (2026-11-03)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.48.0...v2.48.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- chore(data): read the new _forever_ folder in tools, _classic_beta_ only as fallback
- data(data): add data for client build 1.60.1.70707 (built automatically, check green)

## [v2.48.0](https://github.com/amisia-loot/amisia/releases/tag/v2.48.0) (2026-10-31)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.47.1...v2.48.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(talents): spec for importing talent builds from talent calculator site links (F-127, draft)
- feat(talents): import build links from talent calculator sites (F-127)
- docs(gear): spec for enchant suggestions per slot (F-128, draft)
- feat(gear): add enchant suggestions per slot in the gear goals window and slot card (F-128)
- docs(release): mark F-127, F-128 as built in 2.48.0

## [v2.47.1](https://github.com/amisia-loot/amisia/releases/tag/v2.47.1) (2026-10-30)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.47.0...v2.47.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(release): add separate TOCs for TBC and Era without Forever parts, TBC Anniversary loaded Gear/* despite the camelot tag (D-57)

## [v2.47.0](https://github.com/amisia-loot/amisia/releases/tag/v2.47.0) (2026-10-25)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.46.1...v2.47.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(raid): spec F-126, raid part on TBC Anniversary and Classic Era (draft)
- docs(raid): approve spec F-126, export, trade helper and raid-check buffs off on TBC/Era, guild stays
- fix(settings): put the red reset X directly right of its field
- feat(raid): add the raid part on TBC Anniversary and Classic Era (F-126, D-57)
- docs(release): mark F-126 as built in 2.47.0

## [v2.46.1](https://github.com/amisia-loot/amisia/releases/tag/v2.46.1) (2026-10-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.46.0...v2.46.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(ui): name the tabs below the main window, PanelTemplates_SelectTab failed on unnamed tabs

## [v2.46.0](https://github.com/amisia-loot/amisia/releases/tag/v2.46.0) (2026-10-24)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.45.0...v2.46.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(gear): spec for play-style filter and right-click on the character slot (F-124, F-125, draft)
- feat(gear): add play-style filter (F-124) and right-click on the character slot (F-125)
- data(data): add data from client build 1.60.1.70532 with reputation table, new scans in the archive
- docs(release): mark F-124, F-125 as built in 2.46.0

## [v2.45.0](https://github.com/amisia-loot/amisia/releases/tag/v2.45.0) (2026-10-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.44.0...v2.45.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(talents): add two plans per class (primary/secondary, F-121), TOC with category VuloUI
- docs(gear): spec for a Raids page in the Gear tab (F-122, draft)
- feat(gear): add a Raids page in the Gear tab with all raids on every tier, size, opening day, value, own raid ID, image, bosses with loot, waypoint (F-122)
- docs(gear): spec for gear goals, catalog with set categories and item search (F-123, draft)
- feat(catalog): add gear goals catalog with set categories and search over all items (F-123)
- docs(release): mark F-121..F-123 as built in 2.45.0

## [v2.44.0](https://github.com/amisia-loot/amisia/releases/tag/v2.44.0) (2026-10-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.43.0...v2.44.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(gear): add the "why?" check naming the goals' explanation line and /amisia bis warum, open points for the game (F-115)
- feat(goals): add gear goals window with doll (character model, 17 slots, goals/equipped), list by armor/jewelry/weapons, "big window" button, /amisia bis gross, ui.goalScale, "character model" self-test (F-110)
- feat(goals): add "N/17 goals" progress bar, "armor N of 9" sections and filters All / To get / In bag / Without enchant (F-113)
- feat(goals): add slot bar with "your pick", ranking of the ten best, dungeon drops near the tier, "item link or ID" field, per-spec own pick in bis.chars[].pick (F-112, D-54)
- feat(goals): add rating head under the doll with current, delta and bar to best on tier, six biggest changes, ns.BisSummary (F-111, D-11)
- fix(goals): fix review findings: second ring keeps the displaced best item, rating pairs rings/trinkets by item, "outdated" compares against own pick, weapon try-on with hand, ui.* settings and own pick do not recompute Gear.Best
- docs(goals): rename the own-pick rule to D-55 (D-54 is the exact upgrade, F-115)
- docs(release): mark F-110..F-113 as built in 2.44.0

## [v2.43.0](https://github.com/amisia-loot/amisia/releases/tag/v2.43.0) (2026-10-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.42.0...v2.43.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(release): adjust release notes, F-115 comes with 2.43 (2.42.0 was only duels) (F-115)
- docs(release): mark F-115 as built in 2.43.0

## [v2.42.0](https://github.com/amisia-loot/amisia/releases/tag/v2.42.0) (2026-10-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.41.0...v2.42.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(gear): spec for the exact upgrade per spec: character sheet values, before/after model, total percent, spec in tooltip (F-115, draft)
- feat(duels): add class icon and spec (inspect), card on duel requests, record in player tooltip, streaks/nemesis/favorite opponent, time range, classes by spec (F-114, F-116..F-120)

## [v2.41.0](https://github.com/amisia-loot/amisia/releases/tag/v2.41.0) (2026-10-17)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.40.0...v2.41.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(ui): drop the blue hover glow on the page list, search finds settings sections (also by tab), recipes and dungeons
- data(data): add data for client build 1.60.1.70450 (built automatically, check green)
- fix(site): security: roles only from account data nobody can edit themselves (migration, not yet applied), escape ledger values in HTML attributes, drop blob parts sent to GUILD
- docs(softres): spec for sharing soft-reserves, preview in the import window, class check (F-107..F-109, draft)
- docs(softres): approve spec for sharing/preview/classes, F-107..F-109 planned
- feat(softres): add class check against the raid, CSV column Raider Class, suggestions by class (F-109)
- feat(softres): add preview in the import window with item icons and findings, "in raid without reserve" box, hard reserves on top, announcement when applying in a raid (F-108)
- feat(softres): share soft-reserves with the raid, SV/SQ/SR, officers with their own list only, newest wins, offer for officers (F-107, D-53)
- docs(goals): spec for gear goals window: doll, rating head, slot bar with own pick, progress/filter (F-110..F-113, draft)
- docs(goals): approve spec for gear goals, F-110..F-113 planned
- fix(softres): fix review findings: empty apply replaces nothing, delete/re-import arrive despite gap, officer keeps own list, old offer expires, invalid lists not announced, reply only for the current list, English announcement without German, button only on offer
- docs(release): mark F-107..F-109 as built in 2.41.0

## [v2.40.0](https://github.com/amisia-loot/amisia/releases/tag/v2.40.0) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.39.6...v2.40.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(duels): spec for duels: history, ranking, classes from the system message, class lookup by click (F-106, draft)
- feat(duels): add PvP tab with history, ranking and classes, class lookup by click, tournament mode (F-106, D-52)
- docs(release): mark F-106 as built in 2.40.0

## [v2.39.6](https://github.com/amisia-loot/amisia/releases/tag/v2.39.6) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.39.5...v2.39.6) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): polish ship and zeppelin symbols: smooth edge, soft shadow, zeppelin without spikes and box shadow
- docs(release): note F-105 in 2.39.6 (polished symbols) (F-105)

## [v2.39.5](https://github.com/amisia-loot/amisia/releases/tag/v2.39.5) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.39.4...v2.39.5) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): remove the detached light pieces right of and below the boot, with rim, from the flight master symbol
- feat(data): export client tables automatically: a Windows task exports after each patch, the N100 builds and checks on auto/data-<build>, publish only on request (D-51)
- fix(map): smooth the flight master symbol with soft edges instead of jags
- fix(map): redraw the flight master symbol as one closed shape with even dark rim, soft shadow, no blotches

## [v2.39.4](https://github.com/amisia-loot/amisia/releases/tag/v2.39.4) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.39.3...v2.39.4) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): add data for client build 1.60.1.70425: talent trees (priest, paladin, warrior, hunter and others), professions, raid check, BiS

## [v2.39.3](https://github.com/amisia-loot/amisia/releases/tag/v2.39.3) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.39.2...v2.39.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): remove the white stripe right of the boot from the flight master symbol

## [v2.39.2](https://github.com/amisia-loot/amisia/releases/tag/v2.39.2) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.39.1...v2.39.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(release): note F-105 in 2.39.1 (correct symbols) (F-105)
- fix(map): leave out own flight masters and entrances only where game pins are on the map (Forever has C_TaxiMap and providers but shows none), release says when WoW must restart

## [v2.39.1](https://github.com/amisia-loot/amisia/releases/tag/v2.39.1) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.39.0...v2.39.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(map): use proper symbols for map places: winged boot for flight masters, ship in faction colour, zeppelin from above (Media/Icons/place_*.tga), no frame

## [v2.39.0](https://github.com/amisia-loot/amisia/releases/tag/v2.39.0) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.38.0...v2.39.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(map): spec for places on the world map: entrances, flight masters, zeppelins, ships (F-105, draft)
- docs(map): approve spec for places on the map (proposals 1-5), sources: third-party data, client table Map, AllTheThings, F-105 planned
- data(data): rebuild data (build.py data): newer third-party data version, scan archive with SavedVariables of 2026-10-16
- feat(map): add places on the world map: entrances, flight masters, zeppelins and ships, entrances remembered on entering (F-105)
- fix(map): make no remembered entry after a group finder teleport (IsInLFGDungeon)
- docs(map): mark F-105 as built in 2.39.0, third-party data also for map places (F-105, D-04)

## [v2.38.0](https://github.com/amisia-loot/amisia/releases/tag/v2.38.0) (2026-10-16)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.37.2...v2.38.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(guild): spec for a Members page in the Guild tab (draft)
- docs(guild): approve Members spec (all views, guild members only, alts as own row), F-104 planned
- feat(guild): add Members page in the Guild tab: name, level, rank, location, last online, professions with skill, filters class/profession/online (F-104)
- fix(guild): use two wide fields for main professions (full names) and three for secondary, show only the largest unit in "last seen", both in tooltip
- fix(guild): fix review findings: Cr.Own always returns the same empty list (professions cache), "just offline" under one hour, level as number so rank matches, saved class/profession without hits falls back to all, rank name as text
- docs(release): mark F-104 as built in 2.38.0

## [v2.37.2](https://github.com/amisia-loot/amisia/releases/tag/v2.37.2) (2026-10-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.37.1...v2.37.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(ui): remove the black background under the Amisia icon in the window portrait and minimap button (icon with transparent background)
- feat(ui): use the new Amisia icon (A with ribbon, from the user) everywhere: window portraits, addon list and compartment, minimap button, make_icons.py builds it from tools/art/Amisia.png, drop Cinzel font
- data(gear): use third-party data 5.6.0 as gear data source: build_gear reads the new format (dungeon registry, recipe lists) isolated, only items with Forever ID or known to the client, download into ~/addons/_cache, GearData 5520 -> 6036 items

## [v2.37.1](https://github.com/amisia-loot/amisia/releases/tag/v2.37.1) (2026-10-15)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.37.0...v2.37.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(ui): use the Amisia icon (Amisia.tga) for the minimap button and addon compartment instead of a separate minimap icon, remove Minimap.tga

## [v2.37.0](https://github.com/amisia-loot/amisia/releases/tag/v2.37.0) (2026-10-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.36.0...v2.37.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(settings): collapse and expand settings in the page list: click the open group to fold its sections, click Settings to fold all groups (like the auction house)

## [v2.36.0](https://github.com/amisia-loot/amisia/releases/tag/v2.36.0) (2026-10-14)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.35.1...v2.36.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- perf(raid): cache the score for raids (122 -> 3 ms, 6 ms after a change), recompute the keeper's points and prio state only after changes (5 s tick 126 -> 2.6 ms), cache old raids' export fingerprint up to 60 s while unchanged (230 -> 0.2 ms)
- perf(raid): read the group list once per frame instead of per name (roll row 70 -> 2.3 ms, raiders with Amisia 33 -> 0.9 ms), count plus-one once per frame (40 names 11 -> 0.5 ms), hello without rebuilding the version list (3.6 -> 0.2 ms), forget silent senders after 10 minutes
- perf(gear): compute BiS only on rating change (bag change 54 -> 5 ms, weapon skill 62 -> 0 ms), no warm-up in combat, Gear.Best with set index (51 -> 31 ms), skill lines fire only on real change, ore hover builds no gear data (18.5 ms/5.4 MB -> 0.1 ms), drop index only on send (20 -> 0.1 ms), LinkSuffix in one pattern and known bag links skipped, DropsMigrate without new tables (39 ms/2.3 MB -> 30 ms/64 KB), bound the crafter tooltip cache
- perf(ui): cache statistics (88 -> 0.7 ms per update, rebuild 86 -> 27 ms), gear window recomputes on open only after changes (166 -> 3 ms), raid check reads once after a group wave (30 x 5 ms -> 1), window draws data changes once in the next frame
- fix(perf): fix review findings: refresh statistics after one minute instead of one hour (raids over the 4-week limit), prepare BiS goals in combat again as before

## [v2.35.1](https://github.com/amisia-loot/amisia/releases/tag/v2.35.1) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.35.0...v2.35.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(settings): fix 2.35 review findings: complete candidate list with secret names, reset section only for visible settings, single-word soft-reserve name without realm, export reminder at most every 10 minutes, settings checklist

## [v2.35.0](https://github.com/amisia-loot/amisia/releases/tag/v2.35.0) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.34.0...v2.35.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- perf(raid): version list without group list per entry (23 -> 0.5 ms), cache old raids' export state for 5 s (32 -> 0.2 ms), lineup builds the player list once per frame

## [v2.34.0](https://github.com/amisia-loot/amisia/releases/tag/v2.34.0) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.33.0...v2.34.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): remind about unexported raids at the end of recording and when keeping (record.exportWarn)

## [v2.33.0](https://github.com/amisia-loot/amisia/releases/tag/v2.33.0) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.32.0...v2.33.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(dungeons): spec for Dungeons page and settings by tabs (approved, with reset)
- feat(settings): split settings by tabs: sections in the page list, "Settings" button per page with "Back to", reset per section and for all (D-49)
- feat(dungeons): move the dungeon planner from the Gear page to its own page in the Gear tab (F-102, part A)

## [v2.32.0](https://github.com/amisia-loot/amisia/releases/tag/v2.32.0) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.31.0...v2.32.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(settings): version the saved data: AmisiaDB.schema and ordered migrations (D-48), guard for window state
- docs(settings): spec for settings in logical sections (approved)
- refactor(settings): group settings in logical sections: who needs this?, bench, Discord text, guild wishes; plus-one into roll rounds, gear into gear and wishes; migration step 2

## [v2.31.0](https://github.com/amisia-loot/amisia/releases/tag/v2.31.0) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.30.1...v2.31.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(release): add checks for the 2.30.1 fixes to FEATURES
- feat(settings): add /amisia einstellungen <section> to open the named section, otherwise the search for it
- feat(settings): add help text for every setting (62 new, German and English), test keeps it that way

## [v2.30.1](https://github.com/amisia-loot/amisia/releases/tag/v2.30.1) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.30.0...v2.30.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(settings): spec for Dungeons page and settings by tabs with gear icon (draft)
- fix(loot): start rounds on alt-click in the loot window only in the officer view, award dialog checks secret candidates
- fix(awards): read the award type from the roll also for the short chat name (MS instead of -)
- fix(raid): find the calendar event without ID again by time and title when re-reading the lineup
- fix(raid): do not silently delete unexported raids when cleaning up in the officer view
- fix(collect): save an item once per session in the item collector instead of on every bag update
- fix(softres): keep a hyphenated surname in the soft-reserve code, only drop the realm
- fix(ui): treat Ä, Ö, Ü like ä, ö, ü in search and settings search
- fix(gear): use the same threshold as the tooltip for the upgrade dot in the gear table
- test(raid): add tests for the fixes from the 13.10. review

## [v2.30.0](https://github.com/amisia-loot/amisia/releases/tag/v2.30.0) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.29.0...v2.30.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(comms): add game text templates as patterns for system messages in Core/Chat.lua (ns.TemplatePattern, ns.TemplateName)
- feat(raid): add lineup: invite all, sort groups, "inv" by whisper and assist helper for officers (F-084)
- docs(raid): mark F-084 as built (2.30.0), F-100 checkable alone, decision to build parts C and D (F-084, F-100)
- fix(raid): sort automatically even when the open invite view sees the join first
- fix(raid): assist helper only for the exact guild list name, never by first name alone
- fix(raid): invite on whisper only for a guild member under the exact name, invited in the guild list spelling
- fix(raid): repeat the same group sort step only after 3 seconds
- fix(raid): report "group is full" only within 3 seconds of Amisia's last invite
- fix(raid): invite only for tonight, other nights show "Only for tonight"
- fix(raid): invite on whisper checks limits after the guild check, never converts to a raid, not in five-player instances

## [v2.29.0](https://github.com/amisia-loot/amisia/releases/tag/v2.29.0) (2026-10-13)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.28.0...v2.29.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(raid): approve the raid-check spec with the proposals
- feat(raid): add raid-check data: tools/build_raidcheck.py (flasks, elixirs, food, class buffs from client tables)
- refactor(raid): share readers for raid check and group check (Raid/RaidCheckRead.lua)
- feat(raid): add raid check and raid IDs: XQ/XA, IV/IQ, own report, AmisiaDB.raidcheck
- docs(raid): add in-game group probe results (invites work from timers, auras readable out of combat)
- feat(raid): add Raid-Check page (buffs & consumables, gear, raid IDs) and ID mark in the lineup
- docs(raid): mark D-46, F-098 and F-099 as built (2.29.0): raid check and raid IDs (D-46, F-098, F-099)
- fix(raid): send IV under the guild list spelling, 12 characters per sender also on apply
- fix(raid): do not count utility elixirs (water breathing, detect, water walking, languages) as supplied
- fix(raid): ready check only from the guild, one redraw per burst, name index
- feat(ui): style the page list like the auction house category list (2.29.0)

## [v2.28.0](https://github.com/amisia-loot/amisia/releases/tag/v2.28.0) (2026-10-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.27.4...v2.28.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(raid): spec for raid lineup: user wants parts C and D now, plus invite on whisper and auto assist
- feat(raid): add group check /amisia selbsttest gruppe (F-097)
- docs(raid): spec for raid check (buffs and consumables, gear) and raid IDs, not approved yet

## [v2.27.4](https://github.com/amisia-loot/amisia/releases/tag/v2.27.4) (2026-10-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.27.3...v2.27.4) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(softres): read the slot link of the loot window's SR mark through ns.Plain, a secret link gets no mark
- fix(ui): start another view or raid at the top of its list on the soft-reserve and awards pages
- fix(loot): pass the loot window's slot links through ns.Plain before ns.ItemID in roll frame and award dialog
- feat(ui): add small actions: show in calendar, remove points, clear loot prio with one click
- fix(softres): move the code's note, class and softres plus-one with a name fix of the loaded list
- fix(loot): ask before /amisia prio löschen deletes the whole priority list
- chore(locale): note that 'Löschen##Knopf' was already translated
- fix(comms): remember only a whole revision of a keeper's snapshot (a malformed one broke the next request)

## [v2.27.3](https://github.com/amisia-loot/amisia/releases/tag/v2.27.3) (2026-10-12)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.27.2...v2.27.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(scan): ask an ID that is twice in the retry or list queue once, so the scan and its ticker end
- fix(scan): skip secret chat text, unit names and GUIDs in the collector instead of reading them into source notes
- fix(awards): skip secret names and GUIDs of the loot window and roster in core, awards and rolls, never use them as keys or compare them
- fix(ui): fix audit leftovers: overview card slot starts without the previous line limit, material ID must be a whole positive number, loot method read through ns.Plain
- refactor(raid): remove dead code: unused collector readers, crafter/map/talent/profession accessors, handover helper hook, bank log money kinds, gear kind names, group roll choice list
- refactor(raid): remove 35 export lines nothing reads, keep the locals
- refactor(ui): remove unused theme tokens SCROLLBAR_W, PAGE_H and RAIDCAL.INSET_GAP, keep their numbers in comments
- fix(calendar): make today's gold frame on the calendar page 2 px thick as the token says, not 1 px
- refactor(comms): remove dead events QUESTXP_CHANGED, BANK_NEEDS_CHANGED and HANDOVER, they had no listener
- fix(comms): translate the reason "Daten zu groß." like every other reason of CommSendBlob
- fix(raid): open the standings view with /amisia punkte, not the last used view

## [v2.27.2](https://github.com/amisia-loot/amisia/releases/tag/v2.27.2) (2026-10-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.27.1...v2.27.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- chore(site): add an interim Pages workflow that stages the site from the root so the Pages source can switch to GitHub Actions
- refactor(release): move the addon to Amisia/, tests to tests/, the site to Amisia-Website/ (move only)
- chore(release): follow the move in paths (tools, tests, docs, luacheck, the site's zip link, Pages workflow stages Amisia-Website/)
- chore(release): remove tools/sync_addon.ps1, the PC only receives the release folder through Syncthing
- chore(release): remove Amisia/.stignore, the addon folder is no longer a Syncthing folder
- chore(site): remove .nojekyll, Pages deploys through the pages workflow
- chore(data): remove tools/build_bossnames.py, data/bossnames.js only serves the frozen read-only TBC archive
- chore(release): drop the .gitignore lines of tools/cache and the old Syncthing marker
- data(scan): join the newest scan and collector notes from the SavedVariables

## [v2.27.1](https://github.com/amisia-loot/amisia/releases/tag/v2.27.1) (2026-10-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.27.0...v2.27.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(calendar): show group heads as flat one-line bars in the small font, keep the day's inset clear of 'Today', put a date's time and title on one line each in the cells

## [v2.27.0](https://github.com/amisia-loot/amisia/releases/tag/v2.27.0) (2026-10-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.26.0...v2.27.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(ui): spec for tabs at the bottom of the main window, search field top left, month calendar as a tab (approved 2026-10-11)
- feat(ui): put tabs at the bottom of the main window instead of section bars, search field top left, calendar page as a month sheet (2.27.0, not released)
- fix(ui): set tabPadding and minTabWidth on the window so the tab template measures the same size when shown
- fix(calendar): show attendees per event instead of per night, no background reading while the window is closed (2.27.0, not released)
- fix(ui): clear the search on a tab click, fall back to the overview without overwriting the remembered page (2.27.0, not released)

## [v2.26.0](https://github.com/amisia-loot/amisia/releases/tag/v2.26.0) (2026-10-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.25.2...v2.26.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(softres): note the soft-reserve site CSV fix in FEATURES
- docs(softres): spec for soft-reserve site and another addon compatibility: in-game checks, build A2 + B1 + B4 with the proposed answers
- feat(softres): read the soft-reserve site code, rounds from another addon open the roll window, English announcement (2.26.0, not released)
- fix(softres): fix review findings for the soft-reserve code and rounds: no freeze from a pasted code, bounded unpacking, no cut English line (2.26.0, not released)

## [v2.25.2](https://github.com/amisia-loot/amisia/releases/tag/v2.25.2) (2026-10-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.25.1...v2.25.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(softres): read the soft-reserve site's CSV of today (name in 'Raider Name', it gave 0 reservations), spec for soft-reserve site and another addon compatibility (not approved yet)
- fix(softres): read the soft-reserve site's CSV of today (name in 'Raider Name', it gave 0 reservations), spec for soft-reserve site and another addon compatibility (not approved yet)
- chore(softres): revert the soft-reserve site CSV commit

## [v2.25.1](https://github.com/amisia-loot/amisia/releases/tag/v2.25.1) (2026-10-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.25.0...v2.25.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(calendar): add calendar write probe results from the game (all writes work from timers), F-089 checked (F-089)
- fix(professions): sort the recipe list by learn rank, then yellow, then name
- fix(calendar): put the raid calendar above the main window in the style of the professions window, read state correct again
- test(professions): follow the recipe order by learn rank in tests, English 'signed off' for abgemeldet everywhere

## [v2.25.0](https://github.com/amisia-loot/amisia/releases/tag/v2.25.0) (2026-10-11)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.24.0...v2.25.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(calendar): spec for H3, part I (raid calendar window visible to the guild), polish, user decisions 2026-10-11
- fix(raid): make the raid sign-up window more compact, card shows "Change" when a sign-up exists
- feat(calendar): add raid calendar window for the whole guild showing who comes to the dates (part I, D-43)
- feat(calendar): add calendar write probe /amisia selbsttest kalender schreiben (checks 23 to 25)
- feat(calendar): make the raid sign-up also write into the game calendar (part H3)
- fix(calendar): never write the calendar entry and write probe for the wrong event or next to a check
- fix(calendar): keep the officer's state in the game calendar, no entry on past days

## [v2.24.0](https://github.com/amisia-loot/amisia/releases/tag/v2.24.0) (2026-10-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.23.1...v2.24.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(calendar): add in-game results of calendar checks 17-20 to the spec
- feat(calendar): read the calendar (F-086) and sign up in Amisia (F-087) in the raid lineup (D-42)
- fix(raid): fix the check after the sign-up build (G/H), add /amisia abmelden
- fix(raid): make the sign-up note hint say what is true: the guild can read it (AN goes to the guild channel)

## [v2.23.1](https://github.com/amisia-loot/amisia/releases/tag/v2.23.1) (2026-10-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.23.0...v2.23.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(calendar): use any guild event in the calendar probe when none is of the raid type (that type needs a raid instance Forever may not offer yet), spec note

## [v2.23.0](https://github.com/amisia-loot/amisia/releases/tag/v2.23.0) (2026-10-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.22.0...v2.23.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(raid): spec for raid lineup part G (calendar) and H (sign-up in Amisia), not approved yet
- docs(raid): approve raid lineup spec G/H
- feat(calendar): add calendar check /amisia selbsttest kalender doing checks 17 to 20 itself (F-085)

## [v2.22.0](https://github.com/amisia-loot/amisia/releases/tag/v2.22.0) (2026-10-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.21.0...v2.22.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(raid): add raid lineup "Aufstellung" (parts A, B and E): paste the sign-up list, match against the guild, plan the groups, bench through ns.BenchAdd
- data(scan): join the user's gear scan of build 70338 (melee computed stats proven again: Rage of the Storm 35.61 DPS at 3.3 s)

## [v2.21.0](https://github.com/amisia-loot/amisia/releases/tag/v2.21.0) (2026-10-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.20.0...v2.21.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(raid): approve the raid lineup spec (sign-up paste, planner, invite, sort, bench) by the user
- data(data): take the MageScrollData header from client tables 1.60.1.70338 (content unchanged)
- feat(settings): add setup assistant "Amisia einrichten": six steps over the existing settings, one-time offer for officers
- data(data): add data from build 1.60.1.70338 (warrior talents reworked, 29 talents changed, weapons re-timed), the pick test takes computed stats without damage while old scans fail the melee check

## [v2.20.0](https://github.com/amisia-loot/amisia/releases/tag/v2.20.0) (2026-10-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.19.0...v2.20.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(talents): add big talent window "Talentrechner": one builder for page and window, page trees clear of the borders

## [v2.19.0](https://github.com/amisia-loot/amisia/releases/tag/v2.19.0) (2026-10-10)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.18.0...v2.19.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(talents): use the classic three-tree look: centred head, square framed icons, rank plate, gold lines

## [v2.18.0](https://github.com/amisia-loot/amisia/releases/tag/v2.18.0) (2026-10-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.17.2...v2.18.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(raid): note in-game check 9 (trade time constants) done
- feat(raid): add trade helper with awarded items in own bags, "still to hand over", insert by click (F-076, F-080, D-39)
- fix(raid): fix trade helper review: two items per click in their own slots, a refused pick-up not counted, one of a stack, same-item copies after the trade
- fix(raid): treat an unreadable handover tooltip as not 'run out' (only a read tooltip without the trade line is)

## [v2.17.2](https://github.com/amisia-loot/amisia/releases/tag/v2.17.2) (2026-10-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.17.1...v2.17.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(ui): put roll window content 18 px from the frame's edges (12 still touched the border), 340 wide

## [v2.17.1](https://github.com/amisia-loot/amisia/releases/tag/v2.17.1) (2026-10-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.17.0...v2.17.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(ui): put roll window content 12 px from the frame's edges (T.WINDOW_PAD, 8 lay under the border in the game), window 330 wide, test round lasts the roll time setting

## [v2.17.0](https://github.com/amisia-loot/amisia/releases/tag/v2.17.0) (2026-10-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.16.0...v2.17.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(awards): propose exactly one matching candidate also in the award dialog and roll window (ns.LootCandidate, shared with the loot rules)
- feat(loot): add roll window for raiders: round of the loot lead with main spec, off spec, pass, bid or need/greed, winner at the end (WS/WE/WA)
- fix(loot): fix roll window review: answers count with realm suffix, foreign rolls and round ends with the same first name do not count, held round expires after 5 s, bid stands
- fix(awards): write nothing for an unclear candidate name in the award dialog (the game's master loot menu gives it and the hook records it), so no second award

## [v2.16.0](https://github.com/amisia-loot/amisia/releases/tag/v2.16.0) (2026-10-09)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.15.0...v2.16.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(loot): approve the loot night spec: trade helper for exceptions only (D-27 note), loot rules automatic by default, no second account (D-27)
- feat(loot): add loot rules: master looter hands out small loot by rules, automatic or one click, shared between officers (MR/MQ)
- fix(loot): fix loot rules review: unclear names never get loot, chat line names only what arrived, announcement leaves out what a rule hands out

## [v2.15.0](https://github.com/amisia-loot/amisia/releases/tag/v2.15.0) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.14.0...v2.15.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(awards): add award history in the tooltip (who got an item: newest three, "+N more", bank/disenchant, alt with main, deleted and undone awards left out) and what a roller got in the roll window row tooltip (last 4 weeks, MS/OS/SR, latest item), one lazy index dropped on DATA_CHANGED/ALTS/RECORDING or a new raid list (D-36, F-073)
- docs(loot): spec for a faster loot night (loot rules, roll window for raiders, trade helper), waiting for the user's ok

## [v2.14.0](https://github.com/amisia-loot/amisia/releases/tag/v2.14.0) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.13.3...v2.14.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(settings): add view switch in the head and /amisia ansicht, add a search on the settings page (label, tip, choices, section name, a new search starts at the top)

## [v2.13.3](https://github.com/amisia-loot/amisia/releases/tag/v2.13.3) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.13.2...v2.13.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(ui): pull side tab icons 4 px into the tab, sharp dice (INV_Misc_Dice_01), put back the clicked settings row when the client takes the new scroll range, make the stub's textures read their points

## [v2.13.2](https://github.com/amisia-loot/amisia/releases/tag/v2.13.2) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.13.1...v2.13.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(settings): label the data sizes in /amisia speicher as measured when built, garbage included, F-071 checked in game (F-071)
- fix(settings): keep the changed settings row in place on screen when sections come or go above it (view, expert mode), the stub's GetPoint reads the points set

## [v2.13.1](https://github.com/amisia-loot/amisia/releases/tag/v2.13.1) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.13.0...v2.13.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- refactor(scan): add build_scan.run_sv that runs the text of any SavedVariables file in the sandbox and returns its globals, load_sv uses it for AmisiaDB
- docs(docs): add docs/FEATURES.md with 70 features, build.py testlist, tested F-xxx and errors, release prints the test list and warns about game errors
- docs(docs): add specs before larger features (docs/specs README and TEMPLATE), D-35, contract test that every spec has the template headings (D-35)
- feat(scan): extend /amisia speicher: memory before and after a full collection, built data, saved scan (F-071), F-054 checked in game (Amisia.lua 2.3 MB -> 15 KB), F-043 back to built (F-071, F-054, F-043)

## [v2.13.0](https://github.com/amisia-loot/amisia/releases/tag/v2.13.0) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.12.0...v2.13.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- chore(data): turn off the icon lookup from a data site by default in build_scan (opt-in flag to ask), update D-03 (D-03)
- chore(data): remove fill_quality.py, Forever takes quality from the scan and ItemSparse, one less scripted data-site fetch
- refactor(scan): hand items and collector notes in id order from build_scan.collect so builds no longer depend on SavedVariables order
- feat(scan): add scan archive on the N100 and trim in game: tools/build_scan_archive.py keeps every scanned item line, note and suffix in tools/scan_archive.json and writes the marker Data/ScanDone.lua, Collect/ScanTrim.lua trims 8 s after login, setting tools.scanAutotrim, /amisia scan aufräumen (D-34)
- chore(tools): add load_cost.py showing what every TOC file holds after loading, with --files, --locale and --sv
- perf(gear): keep GearWeights.lua as text until the first score (lazy GEAR_WEIGHTS), Gear.Available asks ns.HasData, addon load in the stub 6.36 -> 5.96 MB
- perf(scan): move what is left of scan.items and scan.sources into new tables in ScanTrim so memory comes back in the same session
- perf(data): strip needless blanks from lazy data texts (lua_data.compact), every lazy file rebuilt with the same tables, texts at login 1.72 -> 1.41 MB
- docs(scan): note in the README what the trimmed SavedVariables weigh (6 KB instead of 2.4 MB)

## [v2.12.0](https://github.com/amisia-loot/amisia/releases/tag/v2.12.0) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.11.0...v2.12.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- refactor(ui): add the page scaffold W.Page (bands, head, column heads, list, detail, empty state, bottom row, footer) with sizes from ns.Theme.LAYOUT, grid layout rule checks it
- refactor(ui): move Rolls to W.Page: head with running round and roll window, column head, list to the footer (18 rows), empty state, alt-click hint in the footer
- docs(release): name MageScrollData.lua (AllTheThings data) in the licence file, licence test also detects "Generated by", build_gear.py without a data site URL
- refactor(ui): move Export to W.Page: buttons and state in the head, purpose as hint line, text to the footer
- docs(docs): add docs/ARCHITECTURE.md and docs/DECISIONS.md, tools/tests/test_contracts.py keeps both against the code, CLAUDE.md points to them
- refactor(ui): move Raids to W.Page: count, select all and delete in the head, column heads, empty state, details to page end
- refactor(ui): move Scrolls to W.Page: view, count and rank in the head, list and detail inset from the scaffold (18 rows), footer, neutral data line, page now in the snapshots
- refactor(ui): move Professions to W.Page: profession, search and rank in the head, filters with count in the second band, list and detail inset, empty state, footer
- refactor(ui): move Quests to W.Page: zone and search in the head, chips and count as bands, column heads and cells from the scaffold, 14 rows, empty state with title
- refactor(ui): move Map to W.Page: zone, switches and world map in the head, count as row, target with delete as band, column heads, 13 rows, hidden ones as bottom row, empty state with title
- refactor(ui): move Statistics to W.Page: view and range in the head, class/role/count as band, sortable column heads, empty state, hint in the footer, details and hall of fame above the footer
- refactor(ui): move Points to W.Page: views in the head, system row, column heads and cells, correction/import as bottom row, booking state in the footer, empty state at content start
- refactor(ui): move Soft-Reserves to W.Page: list with import/delete in the head, check as row, views with remind/post as band, column heads, 16 rows, empty state without list, hint in the footer
- refactor(ui): move Raid Log to W.Page: raid and buttons in the head, count, views as band; history, bench, rolls and Discord as views of the scaffold, bench empty state, Discord text to the footer
- refactor(ui): move Awards to W.Page: officer and raider halves as views with their own head, count and sync as row, column heads and cells, empty states in all three lists, hints in the footer, footer frame named footFrame, head also in views
- refactor(ui): move Guild Bank to W.Page: views in the head, stock/needs/log/text as views of the scaffold, log with column heads (18 rows), pledges head as column head, chat text to the footer, list-row buttons ROW_BUTTON_H high
- refactor(ui): move Tools to W.Page: scan buttons in the head, state and hint as two-line rows, drop data as view with section band ("header" band), share/site as band, list to the footer, site hint in the footer
- refactor(ui): move About and Commands to W.Page: version and self-test in the head, description and newer version as rows, ask raid/guild as band, column heads in head font (was grey), empty state above the list
- refactor(ui): move Overview to W.Page: cards from the page start, empty state with title and sentence instead of a grey line
- refactor(ui): move Settings to W.Page (the sections fill the page, no head)
- refactor(ui): move Talents to W.Page: class, level and talented points in the head, trees below the head band, load/reset/code as bottom row (code fills the rest), text spacing from the edge
- refactor(ui): move Gear to W.Page: spec, views and table in the head, count with reset as row, sources with weapon plan as band; goals, here, dungeons, wishlist, guild and simulation as views, column heads 18 high instead of 14, dungeon planner with 5 dungeons
- test(ui): make the grid layout rule require W.Page on every page, README and rule list describe the scaffold
- fix(ui): fix "1 Raid" instead of "1 Raids" in the count text (the German key was plural)
- fix(ui): use straight quotes for the BiS pick source (curly ones may have no glyph in the game font), font guard covers „“”

## [v2.11.0](https://github.com/amisia-loot/amisia/releases/tag/v2.11.0) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.10.1...v2.11.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- docs(points): design for DKP and EPGP as alternative to rolling
- feat(points): add DKP and EPGP to the addon (models, standings, bids, need by PR, award costs)
- feat(points): share points in the raid: KV/KQ/KS from the keeper, KC for the cost of an award
- feat(points): add Points page: ranking, history, correction with reason, paste the website block
- feat(site): add Points tab, import of points from the addon, block for the addon
- perf(points): let the keeper compute the shared state once, throttle confirmation of hidden bids, manual bids up to six digits
- feat(points): merge DKP/EPGP, the page list lowers its rows when more pages are shown (19 for a mage officer in the expert view)
- fix(points): find the bid of an earlier item's round, won bids reduce the free balance, roll raids get no points afterwards
- fix(site): import points per raid key and time, backup keeps points, viewers get only their own balances

## [v2.10.1](https://github.com/amisia-loot/amisia/releases/tag/v2.10.1) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.10.0...v2.10.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): rebuild data from AllTheThings e9311f6 and the latest scan and collector records

## [v2.10.0](https://github.com/amisia-loot/amisia/releases/tag/v2.10.0) (2026-10-08)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.9.6...v2.10.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(loot): add loot council: per item an officers' note and priority list (#AMISIA-LC from the site, in-game edit dialog, LC export lines) shown in roll window, award dialog, tooltip, roll frames and optionally the loot announcement, shared by the keeper (LV/LQ/LC, verified officers only)
- feat(site): add Loot Council tab (prio and note per item, kept per game in state.lootPrio), #AMISIA-LC block in Copy for the addon, addon LC lines taken over on the Import tab, backups keep it
- feat(loot): add group loot roll log: Need/Greed/Disenchant/Pass, numbers and winner per item, in the raid or a dungeon run
- feat(professions): add guild crafters: share known recipes in the guild (PV/PQ/PW, PK blob), "Made by" on the professions page, a "Guild" filter, ask-by-whisper button and a "Can craft" tooltip line
- feat(raid): add Statistics page: items won (MS/OS/SR), items per raid, attendance since first seen, bosses seen, streak and items per week per player over all characters, ranges 4 weeks/phase/all, class and role filters, sortable columns, hall of fame, raiders see their own row, page list rows 20 high so 18 pages fit
- feat(site): add Stats tab with loot and attendance per player (alts counted for their main, bench rule of the Attendance tab), ranges, class and role filters, sortable columns, items per week, hall of fame
- data(data): update att_data: library books folder, quest givers of a header (aqd/hqd), quest maps, newer map constants
- feat(bank): add guild bank needs with pledges and the guild bank log
- chore(locale): add Item/Items only once (the stats page and the raid area both added them)
- test(site): make the site prio test use today's date for the copy block, not a fixed day
- feat(professions): add Mage scrolls: Comprehension page for mages (/amisia schriftrollen) from client tables and AllTheThings
- fix(professions): let a crafter sender speak only of itself and its known alts, lists keep only indexed spells, caps per sender and for the store
- fix(bank): allow pledges only for needed materials, capped per name, a cleared list reaches who missed it, no revision from the future
- fix(loot): make the order field of the loot prio dialog hold a whole list, the test stub enforces SetMaxLetters
- fix(bank): skip bank log rows older than bank.logDays instead of counting them as new on every open
- fix(loot): refuse loot prio times more than a day ahead (paste, site import), LC list goes at the lowest priority, site prio names count bytes, a damaged prio renders
- fix(loot): keep one row per player in the group roll log whatever spelling a roll line uses
- chore(settings): make the guild bank log functions optional in the self-test, drop the unused ns.LootAnnounceAgain

## [v2.9.6](https://github.com/amisia-loot/amisia/releases/tag/v2.9.6) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.9.5...v2.9.6) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(collect): treat a vendor price of 0 as unknown so a real price replaces it (prices recorded while the merchant API was missing stayed 0 forever)

## [v2.9.5](https://github.com/amisia-loot/amisia/releases/tag/v2.9.5) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.9.4...v2.9.5) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(talents): use 36 px icons, frame 2 px outside the icon so its dark rim no longer covers it, less icon crop

## [v2.9.4](https://github.com/amisia-loot/amisia/releases/tag/v2.9.4) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.9.3...v2.9.4) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(map): keep the main window open under the world map and bring it back on top when the map closes

## [v2.9.3](https://github.com/amisia-loot/amisia/releases/tag/v2.9.3) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.9.2...v2.9.3) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(talents): use 34 px icons again, action bar's thin rounded frame tinted by state

## [v2.9.2](https://github.com/amisia-loot/amisia/releases/tag/v2.9.2) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.9.1...v2.9.2) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- fix(quests): take quest giver waypoints and pins only from own observations: dungeon guide uses CollectQuestOwnStart, profession places from the guild without waypoint, tests first
- fix(talents): draw nodes as the client does: 30 px icon with the action bar's rounded mask, state frame at 1.25x, room between neighbouring frames
- perf(comms): speed up source exchange: 192 KB per session, half share per asker, 120 parts per 10 minutes, one blob per 30 s, 90 requests per hour, announcements valid one hour, flow test with new expectations and two senders per hour, numbers in the spec
- fix(collect): read merchants in the collector via C_MerchantFrame.GetItemInfo (Forever 1.60.1.70245 dropped GetMerchantItemInfo), old function as fallback, self-test: GetMerchantItemInfo optional, C_MerchantFrame.GetItemInfo required
- fix(professions): request spell data for the storage description (C_Spell.RequestLoadSpellData), fill in on SPELL_DATA_LOAD_RESULT, "Description loading ..." until then, self-test reports "not loaded yet" as VALUE not MISSING, add SPELL_DATA_LOAD_RESULT to the event list

## [v2.9.1](https://github.com/amisia-loot/amisia/releases/tag/v2.9.1) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.9.0...v2.9.1) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- data(data): rebuild data from the user's own client export (talents identical, profession reagents from SpellReagents), build_talents accepts the export's Index column

## [v2.9.0](https://github.com/amisia-loot/amisia/releases/tag/v2.9.0) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.8.0...v2.9.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- feat(locale): add locales: ns.L with German keys and English for every other client locale (Locales/Locale.lua, enUS parts), ns.Num/FmtDay/FmtDate, N_ marker, English slash words (def.en, collisions are errors), run.py --locale enUS, tools/l10n.py scan/check, layout rules in deDE and enUS, build.py check runs both
- chore(locale): add WIP l10n: partial English routing gathered from the area worktrees (SelfTest.lua mid-edit, not yet green)
- feat(locale): translate core, window, settings, overview, export, bank, tools, about and the self-test into English
- feat(locale): translate the raid area into English (awards, rolls, soft-reserves, raid log, bench, sync, announcements and chat in the sender's language)
- feat(locale): translate gear, BiS, dungeons, map, quests, professions, talents and the collector into English
- fix(locale): make the GuildWishes delete button use the button key, add README section on languages and CLAUDE.md note

## [v2.8.0](https://github.com/amisia-loot/amisia/releases/tag/v2.8.0) (2026-10-07)

[Full Changelog](https://github.com/amisia-loot/amisia/compare/v2.7.1...v2.8.0) [Previous Releases](https://github.com/amisia-loot/amisia/releases)

- test(ui): add UI snapshots and layout rules: the stub keeps the frame tree, GetStringWidth estimates per character and font, uidump.lua hands the tree over as JSON, ui_scene.lua is the world the shots show, tools/ui_layout.py solves anchors, checks bounds, overlap, text fit, minimum widths, atlases and the page list, draws PNGs and compares layout boxes
- refactor(ui): add UI/Theme.lua with the design tokens in one table (sizes, gaps, heights, padding, insets, fonts, colours, atlas allow-list), layout helpers W.Row, W.Column, W.Grid and W.FitChip, every page and window lays out exactly as before
- fix(ui): fix layout problems the rules found: overlapping Warum?/Simulation buttons, "Aus" and weapon plan picker widths, talent rank text sticking out of the page, Merchant's Favor hint cut off, roll window "Vergeben" and MS chip, award dialog chips, gear window source chips sized with W.FitChip, snapshot text on its baseline
- feat(release): add build.py check running the layout rules of every page and window, snapshots draws them into PNGs with index.html (--out, --compare, --scale, --mono), tests for each rule, README and CLAUDE.md on ui_layout.py and the theme
- perf(data): load GearData, MapData, QuestData, ProfessionData and TalentData lazily as one long string through ns.LazyData (tools/lua_data.py lazy()), ns.Data builds on first use, ns.HasData and ns.DataSize answer without building, addon load in the stub 98 ms/8.3 MB -> 59 ms/5.7 MB, nothing built at login
- fix(ui): end a list cell wider than its column in an ellipsis in snapshots where the client cuts it

## [v2.7.1](https://github.com/amisia-loot/amisia/releases/tag/v2.7.1) (2026-10-07)

[Previous Releases](https://github.com/amisia-loot/amisia/releases)

- refactor(release): move the addon into folders Core/, Raid/, Gear/, Collect/, Data/, UI/ and UI/Pages/ (git mv, TOC order unchanged), build scripts, tests, syntax.cjs and the LICENSES head on the new paths
- refactor(release): keep the version only in the TOC, Core reads ## Version through C_AddOns.GetAddOnMetadata (fallback GetAddOnMetadata), the test stub answers from the TOC
- chore(release): add .luacheckrc (lua51, client globals) and fix its findings without behaviour change: rename helpers shadowed by locals, remove unused locals, captures and dead Drops report()
- feat(release): add tools/build.py as one entry point: data (builds in order), check (syntax, addon and tool tests, UTF-8, TOC against the folder, luacheck) and release (clean tree, TOC version, check, zip, CHANGELOG.md, commit, push, release_addon.sh, undone on failure), tests with a temporary repository, README and CLAUDE.md
- chore(release): add GitHub Actions check.yml running tools/build.py check on push and pull request, deploys nothing, Pages unchanged
