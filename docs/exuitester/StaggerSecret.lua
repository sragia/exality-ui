-- Copy to EXUITester\Tests\ResourceDisplays\ and add to EXUITester.toc. Run before pulling in a dungeon as Brewmaster.
EXUITester:Register({ id='stagger-secret', category='ResourceDisplays', name='Stagger secret', description='Logs stagger secrecy and the ExalityUI stagger frame', run=function(T)
  local function dump()
    local a = UnitStagger('player')
    T:Log('stagger', a, 'secret', issecretvalue(a), 'maxHP', UnitHealthMax('player'), 'secretMax', issecretvalue(UnitHealthMax('player')), 'SecretTag', Enum.SecretTag ~= nil)
    local f = EnumerateFrames()
    while f do
      local c = rawget(f, 'staggerCurves')
      if c then
        T:Safe(function()
          T:Log('frame alpha', f:GetAlpha(), 'bar', f.StatusBar:GetValue(), 'color', f.StatusBar:GetStatusBarColor())
          T:Log('pct', c.percent:Evaluate(a), 'alpha', c.alpha:Evaluate(a), 'text', f.Text:GetText())
        end)
      end
      f = EnumerateFrames(f)
    end
  end
  T:Safe(dump)
  T:On('UNIT_ABSORB_AMOUNT_CHANGED', 'stagger-secret', function() T:Safe(dump) end)
  T:Once('PLAYER_REGEN_ENABLED', function() T:Off('UNIT_ABSORB_AMOUNT_CHANGED', 'stagger-secret') end)
end })
