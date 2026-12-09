local setup = require('setup')

local function texts(m) return table.concat(m.ui.texts, '\n') end

test('switches sets on buff and back on fade, with debug log', function(m, t)
    setup.bandolier(m, { Debug = setup.ALL_DEBUG })
    m.start('pause=no')
    m.run(1000)
    t.eq(#m.cmds, 0, 'Melee already active')
    m.world.buffs = { 'Spirit of Wolf' }
    m.run(1000)
    t.eq(m.cmds[1], '/bandolier activate Burn')
    t.eq(m.world.activeSet, 'Burn')
    m.world.buffs = {}
    m.run(1000)
    t.eq(m.cmds[2], '/bandolier activate Melee')
    t.eq(m.world.activeSet, 'Melee')
    t.eq(#m.cmds, 2, 'one command per change')
    m.command('/bogoswap quit')
    m.step(2)
    t.snapshot('set_cycle', m.output())
end)

test('does not need MQ2Exchange and ignores the item settings', function(m, t)
    setup.bandolier(m, { SwapEquipmentSlot = 'mainhand', MatchItemName = 'Rusty Sword' })
    m.world.plugins = {}
    m.world.activeSet = nil
    m.start('pause=no')
    m.run(1000)
    t.notContains(m.output(), 'MQ2Exchange')
    t.eq(m.cmds[1], '/bandolier activate Melee')
end)

test('needs only the effect and both sets', function(m, t)
    setup.writeConfig(m, { SwapMethod = 'bandolier', TriggerEffectName = 'Spirit of Wolf' })
    m.start('pause=no')
    m.run(500)
    local dt, value = m.tlos.BogoSwap('')
    t.eq(select(2, dt.def.Members.Status('', value)),
        'Not configured yet: set MatchBandolierSet, NoMatchBandolierSet')
end)

test('a missing set warns once; the same set twice is idle', function(m, t)
    setup.bandolier(m, { NoMatchBandolierSet = 'Gone' })
    m.start('pause=no')
    m.run(3000)
    t.eq(#m.cmds, 0)
    t.eq(setup.count(m.output(), "want bandolier set 'Gone' but you have no set by that name"), 1)
    m.command('/bogoswap set NoMatchBandolierSet burn')
    t.contains(m.output(), 'MatchBandolierSet and NoMatchBandolierSet are the same set.')
    m.run(500)
    t.contains(m.output(), 'same set; nothing to swap')
end)

test('an activation that does not take effect is retried', function(m, t)
    setup.bandolier(m, { Debug = { swap = true } })
    m.world.simulate = false
    m.world.buffs = { 'Spirit of Wolf' }
    m.start('pause=no')
    m.run(2000)
    t.eq(#m.cmds, 1, 'waits before retrying')
    m.run(1500)
    t.eq(#m.cmds, 2, 'retried')
    t.contains(m.output(), 'retry of #')
end)

test('guards still apply', function(m, t)
    setup.bandolier(m, { OnlyInCombat = true })
    m.world.buffs = { 'Spirit of Wolf' }
    m.world.cursor = 'Bread'
    m.start('pause=no')
    m.run(1000)
    t.eq(#m.cmds, 0, 'cursor')
    m.world.cursor = nil
    m.run(1000)
    t.eq(#m.cmds, 0, 'out of combat')
    m.world.combatState = 'COMBAT'
    m.run(1000)
    t.eq(m.world.activeSet, 'Burn')
end)

test('a remembered offhand is left alone', function(m, t)
    setup.bandolier(m, { State = { StashedOffhandItem = 'Round Shield' } })
    m.world.bags = { 'Round Shield' }
    m.start('pause=no')
    m.run(1000)
    t.eq(#m.cmds, 0)
    t.eq(setup.readConfig(m).State.StashedOffhandItem, 'Round Shield')
end)

test('set SwapMethod accepts tokens and labels, rejects others', function(m, t)
    m.start()
    m.command('/bogoswap set SwapMethod Bandolier Sets')
    t.eq(setup.readConfig(m).SwapMethod, 'bandolier')
    m.command('/bogoswap set swapmethod "Direct Exchange"')
    t.eq(setup.readConfig(m).SwapMethod, 'exchange')
    m.command('/bogoswap set SwapMethod bandolier')
    t.eq(setup.readConfig(m).SwapMethod, 'bandolier')
    m.command('/bogoswap set SwapMethod teleport')
    t.contains(m.output(), 'Use: /bogoswap set SwapMethod exchange|bandolier')
    m.command('/bogoswap set SwapMethod')
    t.eq(setup.readConfig(m).SwapMethod, 'bandolier', 'blank is rejected')
end)

test('a bad SwapMethod in the file falls back to exchange', function(m, t)
    setup.writeConfig(m, { SwapMethod = 'magic' })
    m.start()
    t.eq(setup.readConfig(m).SwapMethod, 'exchange')
    t.contains(m.output(), 'SwapMethod "magic" in the config file is not exchange or bandolier')
end)

test('setting an unknown set saves it with a warning', function(m, t)
    setup.bandolier(m)
    m.start()
    m.command('/bogoswap set MatchBandolierSet Nuke')
    t.eq(setup.readConfig(m).MatchBandolierSet, 'Nuke')
    t.contains(m.output(), "MatchBandolierSet 'Nuke' is not one of your bandolier sets")
end)

test('sets lists the sets and marks active and configured ones', function(m, t)
    setup.bandolier(m)
    m.start()
    m.command('/bogoswap sets')
    local out = m.output()
    t.contains(out, '1. Melee (active, NoMatchBandolierSet)')
    t.contains(out, '2. Burn (MatchBandolierSet)')
    t.contains(out, '3. Ranged')
    m.world.bandolier = {}
    m.command('/bogoswap sets')
    t.contains(m.output(), 'You have no bandolier sets.')
end)

test('set list stops at the first empty name and at 20', function(m, t)
    local game = require('bogoswap.core.game')
    m.world.bandolier = { 'A', 'B' }
    t.eq(#game.bandolierSets(), 2)
    t.eq(m.bandolierReads, 3, 'reads until the empty one')
    local many = {}
    for i = 1, 25 do many[i] = 'Set' .. i end
    m.world.bandolier = many
    t.eq(#game.bandolierSets(), 20)
end)

test('show and the TLO report bandolier mode', function(m, t)
    setup.bandolier(m)
    m.world.buffs = { 'Spirit of Wolf' }
    m.start()
    m.run(500)
    m.command('/bogoswap show')
    local out = m.output()
    t.contains(out, 'SwapMethod = bandolier (Bandolier Sets)')
    t.contains(out, 'MatchBandolierSet = "Burn"')
    t.notContains(out, 'SwapEquipmentSlot')
    t.contains(out, 'active set: Melee; wanted: Burn')
    local dt, value = m.tlos.BogoSwap('')
    local function get(name) return select(2, dt.def.Members[name]('', value)) end
    t.eq(get('SwapMethod'), 'bandolier')
    t.eq(get('MatchBandolierSet'), 'Burn')
    t.eq(get('WantedSet'), 'Burn')
    t.eq(get('WantedItem'), 'NULL')
    m.command('/bogoswap resume')
    m.run(500)
    t.contains(get('LastAction'), "active set is 'Melee', want 'Burn'")
    t.eq(get('State'), 'ok', 'verified on the next pass')
end)

test('panel shows set pickers in bandolier mode and item rows in exchange mode', function(m, t)
    setup.bandolier(m)
    m.start()
    m.run(500)
    m.frame()
    t.eq(table.concat(m.ui.order, ','), '##method,##pick_MatchBandolierSet,##pick_NoMatchBandolierSet')
    t.eq(m.ui.previews['##method'], 'Bandolier Sets')
    local shown = texts(m)
    t.contains(shown, 'Swap Method')
    t.contains(shown, 'Trigger Found Set')
    t.contains(shown, 'Trigger Missing Set')
    t.notContains(shown, 'Equipment Slot')
    t.contains(shown, 'Active set: Melee')
    t.contains(shown, 'Wanted: Melee')
    m.ui.openCombo = '##method'
    m.ui.clicks['Direct Exchange##method_exchange'] = true
    m.frame()
    t.eq(setup.readConfig(m).SwapMethod, 'exchange')
    t.eq(setup.readConfig(m).MatchBandolierSet, 'Burn', 'other method keeps its values')
    m.ui.openCombo = nil
    m.frame()
    t.eq(table.concat(m.ui.order, ','), '##method,##slot,##pick_MatchItemName,##pick_NoMatchItemName')
    t.eq(m.ui.previews['##method'], 'Direct Exchange')
end)

test('set picker lists sets when opened and chooses one', function(m, t)
    setup.bandolier(m, { MatchBandolierSet = '' })
    m.start()
    m.run(500)
    m.frame()
    local before = m.bandolierReads
    m.frame()
    t.eq(m.bandolierReads, before, 'closed picker reads nothing')
    m.ui.openCombo = '##pick_MatchBandolierSet'
    m.frame()
    t.eq(table.concat(m.ui.selectables, ','),
        '(none)##pick_MatchBandolierSet_none,Melee (active)##pick_MatchBandolierSet_Melee,'
        .. 'Burn##pick_MatchBandolierSet_Burn,Ranged##pick_MatchBandolierSet_Ranged')
    m.ui.clicks['Ranged##pick_MatchBandolierSet_Ranged'] = true
    m.frame()
    t.eq(setup.readConfig(m).MatchBandolierSet, 'Ranged')
    m.ui.openCombo = nil
    m.world.bandolier = { 'Melee' }
    m.run(500)
    m.frame()
    t.eq(m.ui.previews['##pick_MatchBandolierSet'], 'Ranged (not found)')
    m.world.bandolier = {}
    m.ui.openCombo = '##pick_NoMatchBandolierSet'
    m.frame()
    t.contains(texts(m), 'You have no bandolier sets.')
end)

test('panel status uses the set labels', function(m, t)
    local panel = require('bogoswap.ui.panel')
    t.eq(panel.friendly('MatchBandolierSet and NoMatchBandolierSet are the same set'),
        'Trigger Found Set and Trigger Missing Set are the same set')
end)
