-- Reads the list of USB devices. No device is opened.

local compare = require "roundtrip.compare"

return {
   covers = { "moonusb" },

   run = function(test)
      local usb = test.load "moonusb"
      local bytes = usb.pack("ushort", 0x1234, 0xABCD)
      compare.same("packed numbers", usb.unpack("ushort", bytes),
                   { 0x1234, 0xABCD })
      local context = usb.init()
      local devices = context:get_device_list()
      for _, device in ipairs(devices) do
         local descriptor = device:get_device_descriptor()
         compare.same("type of a vendor id",
                      math.type(descriptor.vendor_id), "integer")
      end
      context:exit()
      return ("%s, %d devices"):format(usb._LIBUSB_VERSION, #devices)
   end,
}
