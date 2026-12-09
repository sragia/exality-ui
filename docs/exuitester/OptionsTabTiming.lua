-- Copy to EXUITester\Tests\Options\ and add to EXUITester.toc. Open /exui > Unit Frames first, then run (out of combat).
EXUITester:Register({ id='options-tab-timing', category='Options', name='Options tab timing', description='Clicks each visible options tab and logs click time, next-frame time and memory', run=function(T)
  local wanted = { 'General', 'Player', 'Target', 'Target of Target', 'Focus', 'Pet', 'Boss', 'Arena', 'Party', 'Raid', 'General' }
  local buttons = {}
  local f = EnumerateFrames()
  while f do
    local text = rawget(f, 'text')
    if f:IsObjectType('Button') and f:IsVisible() and type(text) == 'table' and text.GetText and rawget(f, 'SetActive') then
      buttons[text:GetText() or ''] = f
    end
    f = EnumerateFrames(f)
  end
  local player = buttons['Player']
  if not player then T:Log('Player tab not visible: open /exui > Unit Frames first') return end
  buttons = {}
  for _, child in ipairs({ player:GetParent():GetChildren() }) do
    local text = rawget(child, 'text')
    if type(text) == 'table' and text.GetText then buttons[text:GetText() or ''] = child end
  end
  local i = 0
  local function step()
    i = i + 1
    local label = wanted[i]
    if not label then T:Log('done') return end
    local btn = buttons[label]
    if not btn then T:Log(label, 'tab not found') return step() end
    collectgarbage('collect')
    local mem = collectgarbage('count')
    local start = debugprofilestop()
    T:Safe(function() btn:Click('LeftButton') end)
    local clickMs = debugprofilestop() - start
    C_Timer.After(0, function()
      T:Log(label, ('click %.1f ms, next frame %.1f ms, +%.0f KB'):format(clickMs, debugprofilestop() - start, collectgarbage('count') - mem))
      C_Timer.After(0.5, step)
    end)
  end
  step()
end })
