-- Copy to EXUITester\Tests\Secrets\ and add to EXUITester.toc.
-- Run in open world, then in M+/raid in combat with an enemy targeted.
EXUITester:Register({
    id = 'secrets-health-threat-role', category = 'Secrets', name = 'Health % / threat / role secrecy',
    description = 'Secrecy of health %, threat, roles; perhp:decimal formatter check',
    run = function(T)
        local target = UnitExists('target') and 'target' or 'player'
        local pct = UnitHealthPercent(target, true, CurveConstants.ScaleTo100)
        T:Log('target', target, 'pct secret', issecretvalue(pct), 'pct', pct, 'Enum.SecretTag', Enum.SecretTag ~= nil)
        T:Safe(function()
            local f = C_StringUtil.CreateNumericRuleFormatter()
            f:SetBreakpoints({
                { threshold = 100, format = '%.5g', step = 0.01 }, { threshold = 10, format = '%.4g', step = 0.01 },
                { threshold = 1, format = '%.3g', step = 0.01 }, { threshold = 0.1, format = '%.2g', step = 0.01 },
                { threshold = 0, format = '%.1g', step = 0.01 },
            })
            T:Log('formatter(pct)', f:FormatNumber(pct))
            for _, v in ipairs({ 100, 99.995, 99.5, 50, 12.345, 9.996, 5.25, 1, 0.996, 0.5, 0.55, 0.05, 0.004, 0 }) do
                local expected = string.format('%.2f', v):gsub('0+$', ''):gsub('%.$', '')
                T:Log(v, 'formatter', f:FormatNumber(v), 'expected', expected)
            end
        end)
        T:Safe(function()
            local s = string.format('%.2f', pct)
            T:Log('format result secret', issecretvalue(s))
            T:Log('gsub ok', (s:gsub('0+$', '')))
        end)
        if UnitExists('target') and C_Secrets and C_Secrets.ShouldUnitThreatStateBeSecret then
            T:Log('ShouldUnitThreatStateBeSecret', C_Secrets.ShouldUnitThreatStateBeSecret('player', 'target'))
        end
        local units = { 'player' }
        if IsInRaid() then for i = 1, GetNumGroupMembers() do units[#units + 1] = 'raid' .. i end
        else for i = 1, GetNumSubgroupMembers() do units[#units + 1] = 'party' .. i end end
        for _, unit in ipairs(units) do
            local role, isMe = UnitGroupRolesAssigned(unit), UnitIsUnit(unit, 'player')
            local th = UnitExists('target') and UnitThreatSituation(unit, 'target')
            T:Log(unit, 'role', issecretvalue(role), role, 'isUnit', issecretvalue(isMe), 'threat', issecretvalue(th), th)
        end
    end,
})
