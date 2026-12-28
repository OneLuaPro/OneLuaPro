-- An invisible window of wxLua. A thread of Lanes sends it a message through
-- wxLanesBridge while the event loop runs.

local compare = require "roundtrip.compare"
local check = compare.check

local TEXT = "Größe Ω 😀"
local TIMEOUT = 10000           -- ms

return {
   covers = { "wxLua", "wxLanesBridge" },

   run = function(test)
      local wx = test.load "wx"
      local bridge = test.load("wxLanesBridge").init(wx.wxEVT_THREAD)
      local lanes = test.load("lanes").configure()

      local frame = wx.wxFrame(wx.NULL, wx.wxID_ANY, TEXT)
      local control = wx.wxTextCtrl(frame, wx.wxID_ANY, TEXT)
      compare.same("title of the window", frame:GetTitle(), TEXT)
      compare.same("text in the window", control:GetValue(), TEXT)

      -- draw something and look at the color of a pixel
      local bitmap = wx.wxBitmap(20, 10)
      local canvas = wx.wxMemoryDC()
      canvas:SelectObject(bitmap)
      canvas:SetBackground(wx.wxBrush(wx.wxColour(10, 200, 30),
                                      wx.wxBRUSHSTYLE_SOLID))
      canvas:Clear()
      canvas:SelectObject(wx.wxNullBitmap)
      local image = bitmap:ConvertToImage()
      compare.same("color of a pixel",
                   { image:GetRed(3, 3), image:GetGreen(3, 3),
                     image:GetBlue(3, 3) }, { 10, 200, 30 })

      local received
      frame:Connect(wx.wxEVT_THREAD, function(event)
         received = { event:GetString(), event:GetInt(),
                      event:GetExtraLong() }
         frame:Destroy()
      end)
      local timer = wx.wxTimer(frame)
      frame:Connect(wx.wxEVT_TIMER, function() frame:Destroy() end)
      timer:Start(TIMEOUT, true)
      local pointer = bridge.getPointer(frame)
      local thread = lanes.gen("*", function(target, text)
         return require("wxLanesBridge").postEvent(
            target, { s = text, i = 42, l = 1000000 })
      end)(pointer, TEXT)
      wx.wxGetApp():MainLoop()

      -- raises an error if there was one in the thread
      compare.same("result of the thread", thread[1], true)
      check(received, "no message from the thread")
      compare.same("message from the thread", received, { TEXT, 42, 1000000 })
      compare.same("message to the closed window",
                   bridge.postEvent(pointer, { s = TEXT }), false)
      return wx.wxVERSION_STRING .. ", message from a thread"
   end,
}
