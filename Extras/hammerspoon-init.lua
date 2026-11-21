
-- MSI ventiliatoriu rezimu pranesimai (Fn+F7)
local function fanAlert(text)
  hs.alert.closeAll()
  hs.alert.show("Ventiliatoriai: " .. text, 1.5)
end
hs.hotkey.bind({}, "F16", function() fanAlert("Auto") end)
hs.hotkey.bind({}, "F17", function() fanAlert("Silent") end)
hs.hotkey.bind({}, "F18", function() fanAlert("Basic") end)
hs.hotkey.bind({}, "F19", function() fanAlert("Cooler Boost") end)
